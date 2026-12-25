unit Formatting.ValueRenderer;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, fpjson, Formatting.Html, Formatting.DumpRenderer;

type
  { Renders any JSON value (scalars, arrays, objects, PHP dumps) as HTML. }
  TValueRenderer = class
  private
    class function RenderString(const AValue: string): string;
  public
    class function Render(AValue: TJSONData; ADepth: Integer = 0): string;
    class function Number(AValue: TJSONData): string;
  end;

implementation

{ Locale-independent, without the exponent notation of the default conversion. }
function NumberText(AValue: TJSONData): string;
var
  Settings: TFormatSettings;
begin
  if TJSONNumber(AValue).NumberType <> ntFloat then
    Exit(AValue.AsString);
  Settings := DefaultFormatSettings;
  Settings.DecimalSeparator := '.';
  Result := FormatFloat('0.######', AValue.AsFloat, Settings);
end;

class function TValueRenderer.RenderString(const AValue: string): string;
begin
  if Pos('sf-dump', AValue) > 0 then
    Result := TDumpRenderer.Render(AValue)
  else
    Result := StringReplace(THtml.Escape(AValue), #10, '<br>', [rfReplaceAll]);
end;

class function TValueRenderer.Number(AValue: TJSONData): string;
begin
  if (AValue <> nil) and (AValue.JSONType = jtNumber) then
    Result := NumberText(AValue)
  else
    Result := '';
end;

class function TValueRenderer.Render(AValue: TJSONData; ADepth: Integer): string;
var
  I: Integer;
  Rows, Name: string;
begin
  if (AValue = nil) or (AValue.JSONType = jtNull) then
    Exit(THtml.Color('#c2410c', 'null'));
  case AValue.JSONType of
    jtBoolean:
      Result := THtml.Color('#c2410c', BoolToStr(AValue.AsBoolean, 'true', 'false'));
    jtNumber:
      Result := THtml.Color('#1d4ed8', NumberText(AValue));
    jtString:
      Result := RenderString(AValue.AsString);
  else
    if ADepth > 20 then
      Exit('&hellip;');
    Rows := '';
    for I := 0 to AValue.Count - 1 do
    begin
      if AValue.JSONType = jtObject then
        Name := TJSONObject(AValue).Names[I]
      else
        Name := IntToStr(I);
      Rows := Rows + THtml.Row(Name, Render(AValue.Items[I], ADepth + 1));
    end;
    Result := THtml.Table(Rows);
  end;
end;

end.
