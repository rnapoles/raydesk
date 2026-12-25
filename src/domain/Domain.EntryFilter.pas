unit Domain.EntryFilter;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, LazUTF8, Domain.Entry;

type
  TEntryFilter = class
  public
    Text: string;
    Color: string;
    Screen: string;
    ShowArchive: Boolean;
    function Matches(AEntry: TEntry): Boolean;
  end;

implementation

function TEntryFilter.Matches(AEntry: TEntry): Boolean;
var
  Haystack: string;
begin
  if AEntry.Archived <> ShowArchive then
    Exit(False);
  if (not ShowArchive) and (AEntry.Screen <> Screen) then
    Exit(False);
  if (Color <> '') and (AEntry.Style.Color <> Color) then
    Exit(False);
  if Text = '' then
    Exit(True);
  Haystack := AEntry.Kind + ' ' + AEntry.Style.Caption + ' ' + AEntry.Project +
    ' ' + AEntry.SourceFile + ' ' + AEntry.SearchText;
  Result := Pos(UTF8LowerCase(Text), UTF8LowerCase(Haystack)) > 0;
end;

end.
