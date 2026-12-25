unit Formatting.TableFormatter;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, fpjson, jsonparser, Domain.Entry, Formatting.EntryFormatter,
  Formatting.Html, Formatting.ValueRenderer;

type
  TTableFormatter = class(TInterfacedObject, IEntryFormatter)
  public
    function Supports(const AType: string): Boolean;
    procedure Apply(const AType: string; AContent: TJSONObject; AEntry: TEntry);
  end;

implementation

function TTableFormatter.Supports(const AType: string): Boolean;
begin
  Result := (AType = 'table') or (AType = 'eloquent_model');
end;

procedure TTableFormatter.Apply(const AType: string; AContent: TJSONObject;
  AEntry: TEntry);
begin
  if AType = 'table' then
  begin
    AEntry.Kind := AContent.Get('label', 'Table');
    AEntry.BodyHtml := TValueRenderer.Render(AContent.Find('values'));
  end
  else
  begin
    AEntry.Kind := 'Model';
    AEntry.Summary := AContent.Get('class_name', '');
    AEntry.BodyHtml := '<h3>' + THtml.Escape(AEntry.Summary) + '</h3>' +
      TValueRenderer.Render(AContent.Find('attributes'));
    if AContent.Find('relations') <> nil then
      AEntry.BodyHtml := AEntry.BodyHtml + '<h3>Relations</h3>' +
        TValueRenderer.Render(AContent.Find('relations'));
  end;
end;

end.
