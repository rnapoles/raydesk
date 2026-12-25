unit UI.DetailPage;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Domain.Entry, Formatting.Html;

type
  { Wraps an entry body in the viewer stylesheet. }
  TDetailPage = class
  public
    class function Build(AEntry: TEntry; AFiltered: Boolean): string;
  end;

implementation

const
  Css = 'body{font-family:sans-serif;color:#1f2a37;background:#ffffff}';

class function TDetailPage.Build(AEntry: TEntry; AFiltered: Boolean): string;
var
  Body, Meta, Size: string;
begin
  if AEntry = nil then
  begin
    if AFiltered then
      Body := 'No entries match the current filter.'
    else
      Body := 'Waiting for data. Call ray() from your PHP code.';
    Body := '<p>' + THtml.Color('#7a8090', Body) + '</p>';
  end
  else
  begin
    Meta := '';
    if AEntry.SourceFile <> '' then
      Meta := Format('%s:%d', [AEntry.SourceFile, AEntry.SourceLine]);
    if AEntry.Host <> '' then
      Meta := Meta + '  |  ' + AEntry.Host;
    if AEntry.Project <> '' then
      Meta := Meta + '  |  ' + AEntry.Project;
    Body := AEntry.BodyHtml;
    Size := '';
    case AEntry.Style.Size of
      'sm': Size := '2';
      'lg': Size := '5';
    end;
    if Size <> '' then
      Body := '<font size="' + Size + '">' + Body + '</font>';
    Body := '<p>' + THtml.Color('#7a8090', THtml.Escape(Meta)) + '</p>' + Body;
  end;
  Result := '<html><head><meta charset="utf-8"><style>' + Css +
    '</style></head><body>' + Body + '</body></html>';
end;

end.
