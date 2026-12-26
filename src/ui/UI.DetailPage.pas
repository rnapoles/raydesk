unit UI.DetailPage;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Domain.Entry, Formatting.Html, UI.Theme, UI.ContentTheme;

type
  { Wraps an entry body in a page using the active theme. }
  TDetailPage = class
  private
    class function Themed(AEntry: TEntry): string;
  public
    class function Build(AEntry: TEntry; AFiltered: Boolean): string;
  end;

implementation

{ Mail is designed for white paper, so its message keeps a light sheet. }
class function TDetailPage.Themed(AEntry: TEntry): string;
var
  Split: SizeInt;
begin
  Split := Pos('<hr>', AEntry.BodyHtml);
  if (AEntry.Kind <> 'Mail') or (Split = 0) then
    Exit(TContentTheme.Apply(AEntry.BodyHtml));
  Result := TContentTheme.Apply(Copy(AEntry.BodyHtml, 1, Split - 1)) +
    '<p></p><table width="100%" cellpadding="14" bgcolor="#ffffff"><tr><td bgcolor="#ffffff">' +
    '<font color="#171c2c">' + Copy(AEntry.BodyHtml, Split + 4, MaxInt) +
    '</font></td></tr></table>';
end;

class function TDetailPage.Build(AEntry: TEntry; AFiltered: Boolean): string;
var
  Body, Meta, Size, Muted, Ink, Surface: string;
begin
  Muted := TContentTheme.Web(TTheme.Colors.Muted);
  Ink := TContentTheme.Web(TTheme.Colors.Ink);
  Surface := TContentTheme.Web(TTheme.Colors.Surface);
  if AEntry = nil then
  begin
    if AFiltered then
      Body := 'No entries match the current filter.'
    else
      Body := 'Waiting for data. Call ray() from your PHP code.';
    Body := '<p>' + THtml.Color(Muted, Body) + '</p>';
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
    Body := Themed(AEntry);
    Size := '';
    case AEntry.Style.Size of
      'sm': Size := '2';
      'lg': Size := '5';
    end;
    if Size <> '' then
      Body := '<font size="' + Size + '">' + Body + '</font>';
    Body := '<p>' + THtml.Color(Muted, THtml.Escape(Meta)) + '</p>' + Body;
  end;
  Result := '<html><head><meta charset="utf-8"><style>body{font-family:sans-serif}' +
    '</style></head><body bgcolor="' + Surface + '" text="' + Ink + '" link="' +
    TContentTheme.Web(TTheme.Colors.Accent) + '">' + Body + '</body></html>';
end;

end.
