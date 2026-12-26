unit Cli.EntryPrinter;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, fpjson, Domain.Entry, Domain.EntryStyle, Domain.EntryStore,
  Domain.StoreListener, Cli.Options, Cli.Console, Cli.PendingCounts;

type
  { Writes entries as they arrive and answers pauses according to --pause. }
  TEntryPrinter = class(TInterfacedObject, IStoreListener)
  private
    FOptions: TCliOptions;
    FStore: TEntryStore;
    FCounts: TPendingCounts;
    function Render(AEntry: TEntry): string;
    procedure AnswerPause(AEntry: TEntry);
  public
    constructor Create(AOptions: TCliOptions; AStore: TEntryStore);
    destructor Destroy; override;
    { Prints held counters that have settled, or all of them when forced. }
    procedure FlushCounts(AForce: Boolean);
    procedure EntryAdded(AEntry: TEntry);
    procedure StyleChanged(const AUuid: string; AStyle: TEntryStyle);
  end;

implementation

constructor TEntryPrinter.Create(AOptions: TCliOptions; AStore: TEntryStore);
begin
  inherited Create;
  FOptions := AOptions;
  FStore := AStore;
  FCounts := TPendingCounts.Create;
end;

destructor TEntryPrinter.Destroy;
begin
  FCounts.Free;
  inherited Destroy;
end;

function TEntryPrinter.Render(AEntry: TEntry): string;
begin
  if FOptions.Json then
    Exit(TConsole.Json(AEntry) + LineEnding);
  Result := TConsole.Header(AEntry, TConsole.SupportsColor and not FOptions.NoColor) +
    LineEnding;
  if not FOptions.Quiet then
    Result := Result +
      Format('  %s:%d', [TConsole.Safe(AEntry.SourceFile), AEntry.SourceLine]) +
      LineEnding + '  ' + StringReplace(TConsole.Safe(AEntry.SearchText), #10,
      #10'  ', [rfReplaceAll]) + LineEnding;
end;

procedure TEntryPrinter.EntryAdded(AEntry: TEntry);
begin
  if AEntry.OriginKey <> '' then
  begin
    FCounts.Put(AEntry.OriginKey, Render(AEntry));
    Exit;
  end;
  Write(Render(AEntry));
  Flush(Output);
  if AEntry.LockName <> '' then
  begin
    { Show the totals reached so far before asking about the pause. }
    FlushCounts(True);
    AnswerPause(AEntry);
  end;
end;

procedure TEntryPrinter.FlushCounts(AForce: Boolean);
var
  Text: string;
begin
  if not FCounts.TryTake(AForce, Text) then
    Exit;
  Write(Text);
  Flush(Output);
end;

{ Reading blocks only this thread: the server keeps answering lock polls. }
procedure TEntryPrinter.AnswerPause(AEntry: TEntry);
var
  Answer: string;
  Stop: Boolean;
begin
  Stop := FOptions.Pause = pmStop;
  if FOptions.Pause = pmAsk then
  begin
    Write(StdErr, 'Paused. Press Enter to continue, or type s to stop: ');
    Answer := '';
    if not EOF(Input) then
      ReadLn(Answer);
    Stop := LowerCase(Trim(Answer)) = 's';
  end;
  FStore.ReleaseLock(AEntry, Stop);
end;

{ Labels and colors arrive after the entry, so they are reported separately. }
procedure TEntryPrinter.StyleChanged(const AUuid: string; AStyle: TEntryStyle);
var
  Item: TJSONObject;
begin
  if FOptions.Json then
  begin
    Item := TJSONObject.Create(['event', 'style', 'uuid', AUuid, 'label',
      AStyle.Caption, 'color', AStyle.Color, 'size', AStyle.Size]);
    try
      WriteLn(Item.AsJSON);
    finally
      Item.Free;
    end;
  end
  else
    WriteLn('  > ', TConsole.Safe(Trim(AStyle.Caption + ' ' + AStyle.Color + ' ' +
      AStyle.Size)));
  Flush(Output);
end;

end.
