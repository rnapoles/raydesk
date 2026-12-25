unit Formatting.TimingFormatter;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, fpjson, jsonparser, Domain.Entry, Formatting.EntryFormatter,
  Formatting.Html, Formatting.ValueRenderer;

type
  TTimingFormatter = class(TInterfacedObject, IEntryFormatter)
  public
    function Supports(const AType: string): Boolean;
    procedure Apply(const AType: string; AContent: TJSONObject; AEntry: TEntry);
  end;

implementation

function TTimingFormatter.Supports(const AType: string): Boolean;
begin
  Result := (AType = 'measure') or (AType = 'carbon') or
    (AType = 'separator') or (AType = 'create_lock');
end;

procedure TTimingFormatter.Apply(const AType: string; AContent: TJSONObject;
  AEntry: TEntry);
begin
  if AType = 'measure' then
  begin
    AEntry.Kind := 'Measure';
    AEntry.Summary := AContent.Get('name', '');
    if AContent.Find('total_time') <> nil then
      AEntry.Summary := AEntry.Summary + ': ' + TValueRenderer.Number(AContent.Find('total_time')) + ' ms';
    AEntry.BodyHtml := TValueRenderer.Render(AContent);
  end
  else if AType = 'carbon' then
  begin
    AEntry.Kind := 'Date';
    AEntry.BodyHtml := TValueRenderer.Render(AContent);
  end
  else if AType = 'separator' then
  begin
    AEntry.Kind := 'Separator';
    AEntry.BodyHtml := '<hr>';
    AEntry.Summary := '----------------------------------------';
  end
  else
  begin
    AEntry.Kind := 'Paused';
    AEntry.LockName := AContent.Get('name', '');
    AEntry.Summary := 'Execution paused';
    AEntry.BodyHtml := '<h3>Execution paused</h3><p>Choose Continue or Stop script below.</p>';
  end;
end;

end.
