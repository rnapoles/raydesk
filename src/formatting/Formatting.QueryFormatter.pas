unit Formatting.QueryFormatter;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, fpjson, jsonparser, Domain.Entry, Formatting.EntryFormatter,
  Formatting.Html, Formatting.ValueRenderer;

type
  TQueryFormatter = class(TInterfacedObject, IEntryFormatter)
  public
    function Supports(const AType: string): Boolean;
    procedure Apply(const AType: string; AContent: TJSONObject; AEntry: TEntry);
  end;

implementation

function TQueryFormatter.Supports(const AType: string): Boolean;
begin
  Result := AType = 'executed_query';
end;

procedure TQueryFormatter.Apply(const AType: string; AContent: TJSONObject;
  AEntry: TEntry);
var
  Rows: string;
begin
  AEntry.Kind := 'Query';
  AEntry.Summary := AContent.Get('sql', '');
  Rows := '';
  if AContent.Find('connection_name') <> nil then
    Rows := Rows + THtml.Row('Connection', TValueRenderer.Render(AContent.Find('connection_name')));
  if AContent.Find('time') <> nil then
    Rows := Rows + THtml.Row('Time (ms)', TValueRenderer.Render(AContent.Find('time')));
  if AContent.Find('bindings') <> nil then
    Rows := Rows + THtml.Row('Bindings', TValueRenderer.Render(AContent.Find('bindings')));
  AEntry.BodyHtml := THtml.Color('#1d4ed8', THtml.Pre(AEntry.Summary)) +
    THtml.Table(Rows);
end;

end.
