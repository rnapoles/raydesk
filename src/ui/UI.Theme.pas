unit UI.Theme;

{$mode objfpc}{$H+}

interface

uses
  Graphics;

type
  { The palette. TColor is $00BBGGRR. }
  TTheme = class
  public const
    Background = TColor($00FBF8F7);
    Surface = TColor($00FFFFFF);
    Border = TColor($00EBE6E4);
    Ink = TColor($00372A1F);
    Muted = TColor($0090807A);
    Accent = TColor($00E5464F);
    Selected = TColor($00FFF0EE);
    Field = TColor($00FBF8F7);
    Hover = TColor($00F8F4F3);
    Disabled = TColor($00C4BBB6);
    AccentHover = TColor($00CA3843);
    Danger = TColor($002626DC);
    DangerBorder = TColor($00CACAFC);
    DangerHover = TColor($00F2F2FE);
    ColorNames: array[0..5] of string = ('green', 'orange', 'red', 'purple', 'blue', 'gray');
    class function ByName(const AName: string): TColor;
  end;

implementation

class function TTheme.ByName(const AName: string): TColor;
begin
  case AName of
    'green': Result := TColor($005EC522);
    'orange': Result := TColor($001673F9);
    'red': Result := TColor($004444EF);
    'purple': Result := TColor($00F755A8);
    'blue': Result := TColor($00F6823B);
    'gray': Result := TColor($00AFA39C);
  else
    Result := Border;
  end;
end;

end.
