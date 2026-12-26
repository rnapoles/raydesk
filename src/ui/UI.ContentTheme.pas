unit UI.ContentTheme;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Graphics, UI.Palette, UI.Theme;

type
  { Recolours entry HTML for the active theme at display time. Entries keep the
    light colours written by the formatters, including those already stored. }
  TContentTheme = class
  public
    class function Web(AColor: TColor): string;
    class function Apply(const AHtml: string): string;
  end;

implementation

class function TContentTheme.Web(AColor: TColor): string;
begin
  AColor := ColorToRGB(AColor);
  Result := '#' + IntToHex(AColor and $FF, 2) + IntToHex((AColor shr 8) and $FF, 2) +
    IntToHex((AColor shr 16) and $FF, 2);
end;

class function TContentTheme.Apply(const AHtml: string): string;
var
  Colors: TPalette;

  procedure Recolor(const AFrom: string; ATo: TColor);
  begin
    Result := StringReplace(Result, 'color="' + AFrom + '"',
      'color="' + Web(ATo) + '"', [rfReplaceAll]);
  end;

begin
  Colors := TTheme.Colors;
  Result := AHtml;
  Recolor('#15803d', Colors.TextString);
  Recolor('#1d4ed8', Colors.TextNumber);
  Recolor('#c2410c', Colors.TextConstant);
  Recolor('#7c3aed', Colors.TextKey);
  Recolor('#0f766e', Colors.TextNote);
  Recolor('#dc2626', Colors.Danger);
  Recolor('#9ca3af', Colors.Muted);
  { Shade table cells instead of drawing bevelled borders. The viewer does not
    pass the body text colour into cells, so each one states it. }
  Result := StringReplace(Result,
    '<table border="1" cellspacing="0" cellpadding="5" width="100%">',
    '<table border="0" cellspacing="2" cellpadding="6" width="100%">', [rfReplaceAll]);
  Result := StringReplace(Result, '<td>', '<td bgcolor="' + Web(Colors.Raised) +
    '"><font color="' + Web(Colors.Ink) + '">', [rfReplaceAll]);
  Result := StringReplace(Result, '</td>', '</font></td>', [rfReplaceAll]);
end;

end.
