unit Processing.ContentHandler;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, fpjson, Domain.Entry, Domain.EntryStore,
  Formatting.FormatterRegistry, Processing.PayloadContext,
  Processing.PayloadHandler;

type
  { Fallback handler: every remaining payload becomes a visible entry. }
  TContentHandler = class(TInterfacedObject, IPayloadHandler)
  private
    FStore: TEntryStore;
    FFormatters: TFormatterRegistry;
  public
    constructor Create(AStore: TEntryStore; AFormatters: TFormatterRegistry);
    function Handle(const AContext: TPayloadContext): Boolean;
  end;

implementation

constructor TContentHandler.Create(AStore: TEntryStore;
  AFormatters: TFormatterRegistry);
begin
  inherited Create;
  FStore := AStore;
  FFormatters := AFormatters;
end;

function TContentHandler.Handle(const AContext: TPayloadContext): Boolean;
var
  Entry: TEntry;
  Line: TJSONData;
begin
  Entry := TEntry.Create;
  try
    Entry.Uuid := AContext.Uuid;
    Entry.Project := AContext.Project;
    Entry.ReceivedAt := Now;
    Entry.SourceFile := AContext.Origin.Get('file', '');
    Line := AContext.Origin.Find('line_number');
    if (Line <> nil) and (Line.JSONType in [jtNumber, jtString]) then
      Entry.SourceLine := StrToIntDef(Line.AsString, 0);
    Entry.Host := AContext.Origin.Get('hostname', '');
    FFormatters.Apply(AContext.PayloadType, AContext.Content, Entry);
  except
    Entry.Free;
    raise;
  end;
  FStore.Add(Entry);
  Result := True;
end;

end.
