unit Formatting.MailFormatter;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, fpjson, jsonparser, Domain.Entry, Formatting.EntryFormatter,
  Formatting.Html, Formatting.ValueRenderer;

type
  TMailFormatter = class(TInterfacedObject, IEntryFormatter)
  public
    function Supports(const AType: string): Boolean;
    procedure Apply(const AType: string; AContent: TJSONObject; AEntry: TEntry);
  end;

implementation

function TMailFormatter.Supports(const AType: string): Boolean;
begin
  Result := AType = 'mailable';
end;

procedure TMailFormatter.Apply(const AType: string; AContent: TJSONObject;
  AEntry: TEntry);
const
  Fields: array[0..5] of string = ('subject', 'from', 'to', 'cc', 'bcc', 'mailable_class');
var
  Name, Rows: string;
begin
  AEntry.Kind := 'Mail';
  AEntry.Summary := AContent.Get('subject', '');
  Rows := '';
  for Name in Fields do
    if AContent.Find(Name) <> nil then
      Rows := Rows + THtml.Row(Name, TValueRenderer.Render(AContent.Find(Name)));
  AEntry.BodyHtml := THtml.Table(Rows) + '<hr>' + THtml.Sanitize(AContent.Get('html', ''));
end;

end.
