unit UI.SwitchPainter;

{$mode objfpc}{$H+}

interface

uses
  Math, Graphics, IntfGraphics, GraphType, LCLProc, UI.Palette, UI.Palettes;

type
  { Draws the theme switch pixel by pixel, so its overlapping curves stay smooth
    and nothing spills outside the knob or the track. }
  TSwitchPainter = class
  private
    class function Disc(X, Y, ACenterX, ACenterY, ARadius: Single): Single;
    class function Capsule(X, Y, ALeft, ARight, ACenterY, ARadius: Single): Single;
  public
    { ADarkness runs from 0 (sun) to 1 (moon). }
    class procedure Paint(ACanvas: TCanvas; AWidth, AHeight: Integer;
      const AColors: TPalette; ADarkness, AGlow: Single; AFocused: Boolean);
  end;

implementation

{ Coverage of a pixel, from 0 to 1. }
class function TSwitchPainter.Disc(X, Y, ACenterX, ACenterY, ARadius: Single): Single;
begin
  Result := EnsureRange(ARadius - Hypot(X - ACenterX, Y - ACenterY) + 0.5, 0, 1);
end;

class function TSwitchPainter.Capsule(X, Y, ALeft, ARight, ACenterY,
  ARadius: Single): Single;
begin
  Result := Disc(X, Y, EnsureRange(X, ALeft + ARadius, ARight - ARadius), ACenterY,
    ARadius);
end;

class procedure TSwitchPainter.Paint(ACanvas: TCanvas; AWidth, AHeight: Integer;
  const AColors: TPalette; ADarkness, AGlow: Single; AFocused: Boolean);
var
  Image: TLazIntfImage;
  Bitmap: TBitmap;
  Description: TRawImageDescription;
  X, Y: Integer;
  PX, PY, Middle, Radius, Left, Right, Border, KnobRadius, KnobX, Knob: Single;
  Track, Line, KnobColor, Pixel: TColor;
begin
  if (AWidth < 8) or (AHeight < 8) then
    Exit;
  Left := 1;
  Right := AWidth - 1;
  Middle := AHeight / 2;
  Radius := Min(AHeight / 2 - 2, 15);
  Line := AColors.ControlBorder;
  Border := 1;
  if AFocused then
  begin
    Line := AColors.Accent;
    Border := 2;
  end;
  Track := TPalettes.Mix(AColors.Raised, AColors.Hover, AGlow);
  KnobColor := TPalettes.Mix(AColors.Orange, AColors.Accent, ADarkness);
  KnobRadius := Radius - 4;
  KnobX := Left + Radius + ADarkness * (Right - Left - 2 * Radius);

  Description.Init_BPP32_B8G8R8_BIO_TTB(AWidth, AHeight);
  Image := TLazIntfImage.Create(0, 0);
  Bitmap := TBitmap.Create;
  try
    Image.DataDescription := Description;
    for Y := 0 to AHeight - 1 do
      for X := 0 to AWidth - 1 do
      begin
        PX := X + 0.5;
        PY := Y + 0.5;
        Pixel := TPalettes.Mix(AColors.Surface, Line,
          Capsule(PX, PY, Left, Right, Middle, Radius));
        Pixel := TPalettes.Mix(Pixel, Track, Capsule(PX, PY, Left + Border,
          Right - Border, Middle, Radius - Border));
        Knob := Disc(PX, PY, KnobX, Middle, KnobRadius);
        { A second disc bites into the knob to turn the sun into a crescent. }
        Knob := Knob * (1 - Disc(PX, PY, KnobX + KnobRadius * (1.9 - 1.4 * ADarkness),
          Middle - KnobRadius * 0.35, KnobRadius * 0.85 * ADarkness));
        Pixel := TPalettes.Mix(Pixel, KnobColor, Knob);
        Image.Colors[X, Y] := TColorToFPColor(Pixel);
      end;
    Bitmap.LoadFromIntfImage(Image);
    ACanvas.Draw(0, 0, Bitmap);
  finally
    Bitmap.Free;
    Image.Free;
  end;
end;

end.
