unit Processing.CountHandler;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, fpjson, Domain.Entry, Domain.EntryStore, Processing.EntryFactory,
  Processing.PayloadContext, Processing.PayloadHandler;

type
  { ray()->count() sends a custom payload per call. Calls from the same origin
    share one entry, which always shows the latest total. }
  TCountHandler = class(TInterfacedObject, IPayloadHandler)
  private
    FStore: TEntryStore;
    FFactory: TEntryFactory;
    function IsCount(const AContext: TPayloadContext): Boolean;
  public
    constructor Create(AStore: TEntryStore; AFactory: TEntryFactory);
    function Handle(const AContext: TPayloadContext): Boolean;
  end;

implementation

constructor TCountHandler.Create(AStore: TEntryStore; AFactory: TEntryFactory);
begin
  inherited Create;
  FStore := AStore;
  FFactory := AFactory;
end;

function TCountHandler.IsCount(const AContext: TPayloadContext): Boolean;
var
  Text: TJSONData;
begin
  Text := AContext.Content.Find('content');
  Result := (AContext.PayloadType = 'custom') and
    (AContext.Content.Get('label', '') = 'Count') and
    (Text <> nil) and (Text.JSONType = jtString) and
    (Pos('Called ', Text.AsString) = 1);
end;

function TCountHandler.Handle(const AContext: TPayloadContext): Boolean;
var
  Entry: TEntry;
begin
  Result := IsCount(AContext);
  if not Result then
    Exit;
  Entry := FFactory.CreateEntry(AContext);
  Entry.OriginKey := Format('%s|%s|%d', [Entry.Host, Entry.SourceFile,
    Entry.SourceLine]);
  FStore.AddOrReplace(Entry);
end;

end.
