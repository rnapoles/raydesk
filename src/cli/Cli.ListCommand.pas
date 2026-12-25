unit Cli.ListCommand;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Contnrs, Domain.Entry, Domain.EntryHistory, Cli.HistoryCommand,
  Cli.Console;

type
  { "list" shows one line per entry; "show" adds the content. }
  TListCommand = class(THistoryCommand)
  private
    FDetailed: Boolean;
    procedure Print(AEntry: TEntry);
  protected
    function Run(const AHistory: IEntryHistory): Integer; override;
  public
    property Detailed: Boolean write FDetailed;
  end;

implementation

procedure TListCommand.Print(AEntry: TEntry);
begin
  if FOptions.Json then
    WriteLn(TConsole.Json(AEntry))
  else
  begin
    Write(TConsole.Header(AEntry, TConsole.SupportsColor and not FOptions.NoColor));
    if FDetailed then
    begin
      WriteLn;
      WriteLn(Format('%s:%d', [TConsole.Safe(AEntry.SourceFile), AEntry.SourceLine]));
      WriteLn(TConsole.Safe(AEntry.SearchText));
    end
    else
      WriteLn('  ', TConsole.Safe(AEntry.Summary));
  end;
end;

function TListCommand.Run(const AHistory: IEntryHistory): Integer;
var
  Found: TFPObjectList;
  I: Integer;
begin
  if FOptions.Query.Limit = 0 then
    FOptions.Query.Limit := 50;
  Found := AHistory.Find(FOptions.Query);
  try
    { Oldest first, so the newest ends up next to the prompt. }
    for I := Found.Count - 1 downto 0 do
      Print(TEntry(Found[I]));
    if not FOptions.Json then
      WriteLn(StdErr, Format('%d of %d matching entries', [Found.Count,
        AHistory.Count(FOptions.Query)]));
    Result := Ord(FDetailed and (Found.Count = 0));
  finally
    Found.Free;
  end;
end;

end.
