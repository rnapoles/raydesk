unit UI.ShapePainter;

{$mode objfpc}{$H+}

interface

uses
  Types, Graphics;

type
  { Antialiased rounded rectangles that look the same on every widget set.
    A circle is a square whose radius is half its side. }
  TShapePainter = class
  private
    class function Blend(AFrom, ATo: TColor; AAmount: Single): TColor;
    class procedure Corner(ACanvas: TCanvas; const ARect: TRect;
      ARadius, ACornerX, ACornerY: Integer; AFill, ABorder, ABackdrop: TColor);
  public
    class procedure RoundRect(ACanvas: TCanvas; const ARect: TRect;
      ARadius: Integer; AFill, ABorder, ABackdrop: TColor);
  end;

implementation

class function TShapePainter.Blend(AFrom, ATo: TColor; AAmount: Single): TColor;
var
  A, B: LongInt;

  function Mix(AShift: Integer): Integer;
  var
    First: Integer;
  begin
    First := (A shr AShift) and $FF;
    Result := Round(First + (((B shr AShift) and $FF) - First) * AAmount) shl AShift;
  end;

begin
  if AAmount <= 0 then
    Exit(AFrom);
  if AAmount >= 1 then
    Exit(ATo);
  A := ColorToRGB(AFrom);
  B := ColorToRGB(ATo);
  Result := TColor(Mix(0) or Mix(8) or Mix(16));
end;

class procedure TShapePainter.Corner(ACanvas: TCanvas; const ARect: TRect;
  ARadius, ACornerX, ACornerY: Integer; AFill, ABorder, ABackdrop: TColor);
var
  X, Y, Left, Top: Integer;
  Distance: Single;
  Pixel: TColor;
begin
  if ACornerX = 0 then
    Left := ARect.Left
  else
    Left := ARect.Right - ARadius;
  if ACornerY = 0 then
    Top := ARect.Top
  else
    Top := ARect.Bottom - ARadius;
  for Y := 0 to ARadius - 1 do
    for X := 0 to ARadius - 1 do
    begin
      { Distance from the pixel centre to the centre of the corner arc. }
      Distance := Sqrt(Sqr(ARadius * (1 - ACornerX) - X - 0.5) +
        Sqr(ARadius * (1 - ACornerY) - Y - 0.5));
      Pixel := Blend(AFill, ABorder, Distance - (ARadius - 1.5));
      ACanvas.Pixels[Left + X, Top + Y] := Blend(Pixel, ABackdrop, Distance - (ARadius - 0.5));
    end;
end;

class procedure TShapePainter.RoundRect(ACanvas: TCanvas; const ARect: TRect;
  ARadius: Integer; AFill, ABorder, ABackdrop: TColor);
var
  X, Y: Integer;
begin
  ACanvas.Brush.Style := bsSolid;
  ACanvas.Brush.Color := AFill;
  ACanvas.FillRect(ARect);
  ACanvas.Brush.Color := ABorder;
  ACanvas.FillRect(ARect.Left + ARadius, ARect.Top, ARect.Right - ARadius, ARect.Top + 1);
  ACanvas.FillRect(ARect.Left + ARadius, ARect.Bottom - 1, ARect.Right - ARadius, ARect.Bottom);
  ACanvas.FillRect(ARect.Left, ARect.Top + ARadius, ARect.Left + 1, ARect.Bottom - ARadius);
  ACanvas.FillRect(ARect.Right - 1, ARect.Top + ARadius, ARect.Right, ARect.Bottom - ARadius);
  for Y := 0 to 1 do
    for X := 0 to 1 do
      Corner(ACanvas, ARect, ARadius, X, Y, AFill, ABorder, ABackdrop);
end;

end.
