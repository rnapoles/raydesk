unit Formatting.GenericFormatter;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, fpjson, jsonparser, Domain.Entry, Formatting.EntryFormatter,
  Formatting.Html, Formatting.ValueRenderer;

type
  TGenericFormatter = class(TInterfacedObject, IEntryFormatter)
  public
    function Supports(const AType: string): Boolean;
    procedure Apply(const AType: string; AContent: TJSONObject; AEntry: TEntry);
  end;

implementation

function TGenericFormatter.Supports(const AType: string): Boolean;
begin
  Result := AType <> '';
end;

procedure TGenericFormatter.Apply(const AType: string; AContent: TJSONObject;
  AEntry: TEntry);
begin
  if AType = 'event' then
  begin
    AEntry.Kind := 'Event';
    AEntry.Summary := AContent.Get('name', '');
  end
  else
    AEntry.Kind := AType;
  AEntry.BodyHtml := TValueRenderer.Render(AContent);
end;

end.
