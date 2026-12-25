unit Formatting.TextFormatter;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, fpjson, jsonparser, Domain.Entry, Formatting.EntryFormatter,
  Formatting.Html, Formatting.ValueRenderer,
  Formatting.JsonText;

type
  TTextFormatter = class(TInterfacedObject, IEntryFormatter)
  public
    function Supports(const AType: string): Boolean;
    procedure Apply(const AType: string; AContent: TJSONObject; AEntry: TEntry);
  end;

implementation

function TTextFormatter.Supports(const AType: string): Boolean;
begin
  Result := (AType = 'log') or (AType = 'custom') or
    (AType = 'application_log') or (AType = 'json_string') or (AType = 'notify');
end;

procedure TTextFormatter.Apply(const AType: string; AContent: TJSONObject;
  AEntry: TEntry);
var
  I: Integer;
  Values: TJSONData;
  Data, Parsed: TJSONData;
begin
  if AType = 'log' then
  begin
    AEntry.Kind := 'Log';
    Values := AContent.Find('values');
    if Values is TJSONArray then
      for I := 0 to Values.Count - 1 do
        AEntry.BodyHtml := AEntry.BodyHtml + '<p>' +
          TValueRenderer.Render(Values.Items[I]) + '</p>';
  end
  else if AType = 'custom' then
  begin
    AEntry.Kind := AContent.Get('label', '');
    if AEntry.Kind = '' then
      AEntry.Kind := 'Custom';
    Data := AContent.Find('content');
    { String content of custom payloads is already HTML, except for dumps. }
    if (Data <> nil) and (Data.JSONType = jtString) and (Pos('sf-dump', Data.AsString) = 0) then
      AEntry.BodyHtml := THtml.Sanitize(Data.AsString)
    else
      AEntry.BodyHtml := TValueRenderer.Render(Data);
  end
  else if AType = 'json_string' then
  begin
    AEntry.Kind := 'JSON';
    Parsed := nil;
    try
      try
        Parsed := GetJSON(TJsonText.DecodeEscapes(AContent.Get('value', 'null')));
        AEntry.BodyHtml := TValueRenderer.Render(Parsed);
      except
        on Exception do
          AEntry.BodyHtml := THtml.Pre(AContent.Get('value', ''));
      end;
    finally
      Parsed.Free;
    end;
  end
  else
  begin
    AEntry.Kind := 'Log';
    if AType = 'notify' then
      AEntry.Kind := 'Notification';
    AEntry.BodyHtml := TValueRenderer.Render(AContent.Find('value'));
    if AContent.Find('context') <> nil then
      AEntry.BodyHtml := AEntry.BodyHtml + '<h3>Context</h3>' +
        TValueRenderer.Render(AContent.Find('context'));
  end;
end;

end.
