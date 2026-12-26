unit Processing.EntryFactory;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, fpjson, Domain.Entry, Formatting.FormatterRegistry,
  Processing.PayloadContext;

type
  { Builds a formatted entry from a payload, for every handler that shows one. }
  TEntryFactory = class
  private
    FFormatters: TFormatterRegistry;
  public
    constructor Create(AFormatters: TFormatterRegistry);
    { The caller owns the result until it hands it to the store. }
    function CreateEntry(const AContext: TPayloadContext): TEntry;
  end;

implementation

constructor TEntryFactory.Create(AFormatters: TFormatterRegistry);
begin
  inherited Create;
  FFormatters := AFormatters;
end;

function TEntryFactory.CreateEntry(const AContext: TPayloadContext): TEntry;
var
  Line: TJSONData;
begin
  Result := TEntry.Create;
  try
    Result.Uuid := AContext.Uuid;
    Result.Project := AContext.Project;
    Result.ReceivedAt := Now;
    Result.SourceFile := AContext.Origin.Get('file', '');
    Line := AContext.Origin.Find('line_number');
    if (Line <> nil) and (Line.JSONType in [jtNumber, jtString]) then
      Result.SourceLine := StrToIntDef(Line.AsString, 0);
    Result.Host := AContext.Origin.Get('hostname', '');
    FFormatters.Apply(AContext.PayloadType, AContext.Content, Result);
  except
    Result.Free;
    raise;
  end;
end;

end.
