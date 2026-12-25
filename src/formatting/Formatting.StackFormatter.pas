unit Formatting.StackFormatter;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, fpjson, jsonparser, Domain.Entry, Formatting.EntryFormatter,
  Formatting.Html, Formatting.ValueRenderer;

type
  TStackFormatter = class(TInterfacedObject, IEntryFormatter)
  public
    function Supports(const AType: string): Boolean;
    procedure Apply(const AType: string; AContent: TJSONObject; AEntry: TEntry);
  end;

implementation

function TStackFormatter.Supports(const AType: string): Boolean;
begin
  Result := (AType = 'trace') or (AType = 'caller') or (AType = 'exception');
end;

procedure TStackFormatter.Apply(const AType: string; AContent: TJSONObject;
  AEntry: TEntry);

  function SnippetCode(ASnippet: TJSONData; ACurrentLine: Integer): string;
  var
    I, Line: Integer;
    Item: TJSONObject;
    Text: string;
  begin
    Result := '';
    for I := 0 to ASnippet.Count - 1 do
      if ASnippet.Items[I] is TJSONObject then
      begin
        Item := TJSONObject(ASnippet.Items[I]);
        Line := Item.Get('line_number', 0);
        Text := THtml.Escape(Format('%5d  %s', [Line,
          THtml.DecodeEntities(Item.Get('text', ''))]));
        if Line = ACurrentLine then
          Text := THtml.Color('#dc2626', '<b>' + Text + '</b>');
        Result := Result + Text + #10;
      end;
  end;

  function Frame(AFrame: TJSONObject): string;
  var
    Line: Integer;
    Caller, Header: string;
    Snippet: TJSONData;
    Vendor: Boolean;
  begin
    Line := AFrame.Get('line_number', 0);
    Vendor := AFrame.Get('vendor_frame', False);
    Caller := AFrame.Get('method', '');
    if AFrame.Get('class', '') <> '' then
      Caller := AFrame.Get('class', '') + ' :: ' + Caller;
    Header := Format('<b>%s</b><br>%s:%d', [THtml.Escape(Caller),
      THtml.Escape(AFrame.Get('file_name', '')), Line]);
    if Vendor then
      Header := THtml.Color('#9ca3af', Header);
    Result := '<p>' + Header + '</p>';
    Snippet := AFrame.Find('snippet');
    if (Snippet is TJSONArray) and not Vendor then
      Result := Result + THtml.Code(SnippetCode(Snippet, Line));
  end;

var
  I: Integer;
  Frames: TJSONData;
begin
  if AType = 'caller' then
  begin
    AEntry.Kind := 'Caller';
    if AContent.Find('frame') is TJSONObject then
      AEntry.BodyHtml := Frame(TJSONObject(AContent.Find('frame')));
    Exit;
  end;
  AEntry.Kind := 'Trace';
  if AType = 'exception' then
  begin
    AEntry.Kind := 'Exception';
    AEntry.Summary := AContent.Get('class', '') + ': ' + AContent.Get('message', '');
    AEntry.BodyHtml := '<h3>' + THtml.Color('#dc2626',
      THtml.Escape(AContent.Get('class', ''))) + '</h3><p>' + THtml.Escape(AContent.Get('message', '')) + '</p>';
  end;
  Frames := AContent.Find('frames');
  if Frames is TJSONArray then
    for I := 0 to Frames.Count - 1 do
      if Frames.Items[I] is TJSONObject then
        AEntry.BodyHtml := AEntry.BodyHtml + Frame(TJSONObject(Frames.Items[I]));
end;

end.
