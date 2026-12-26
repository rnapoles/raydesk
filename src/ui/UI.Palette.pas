unit UI.Palette;

{$mode objfpc}{$H+}

interface

uses
  Graphics;

type
  { Every colour of one appearance. TColor is $00BBGGRR. }
  TPalette = record
    Window, Surface, Raised, Hover, Selected, Border, ControlBorder: TColor;
    Ink, Muted, Disabled: TColor;
    Accent, AccentHover, OnAccent, Danger, DangerHover, Success: TColor;
    TextString, TextNumber, TextConstant, TextKey, TextNote: TColor;
    Green, Orange, Red, Purple, Blue, Gray: TColor;
  end;

implementation

end.
