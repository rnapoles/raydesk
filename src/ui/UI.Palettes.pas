unit UI.Palettes;

{$mode objfpc}{$H+}

interface

uses
  Graphics, UI.Palette;

type
  { The two hand-tuned palettes and the mix between them used by the transition. }
  TPalettes = class
  private
    class function Rgb(AHex: LongInt): TColor;
  public
    class function Light: TPalette;
    class function Dark: TPalette;
    class function Mix(AFrom, ATo: TColor; AAmount: Single): TColor;
    class function Blend(const AFrom, ATo: TPalette; AAmount: Single): TPalette;
  end;

implementation

{ Converts web notation ($RRGGBB) into TColor. }
class function TPalettes.Rgb(AHex: LongInt): TColor;
begin
  Result := TColor(((AHex and $FF) shl 16) or (AHex and $FF00) or (AHex shr 16));
end;

{ Cool paper whites with an indigo signal colour. }
class function TPalettes.Light: TPalette;
begin
  Result.Window := Rgb($F4F5F9);
  Result.Surface := Rgb($FFFFFF);
  Result.Raised := Rgb($F7F8FB);
  Result.Hover := Rgb($EEF0F6);
  Result.Selected := Rgb($E9EBFF);
  Result.Border := Rgb($DFE2EB);
  Result.ControlBorder := Rgb($81889B);
  Result.Ink := Rgb($171C2C);
  Result.Muted := Rgb($545C72);
  Result.Disabled := Rgb($9AA0B1);
  Result.Accent := Rgb($4338CA);
  Result.AccentHover := Rgb($352CA8);
  Result.OnAccent := Rgb($FFFFFF);
  Result.Danger := Rgb($B4232C);
  Result.DangerHover := Rgb($FDECEE);
  Result.Success := Rgb($15803D);
  Result.TextString := Rgb($146C34);
  Result.TextNumber := Rgb($1D4ED8);
  Result.TextConstant := Rgb($A84808);
  Result.TextKey := Rgb($6D28D9);
  Result.TextNote := Rgb($0F6F68);
  Result.Green := Rgb($16A34A);
  Result.Orange := Rgb($EA6A0C);
  Result.Red := Rgb($DC2F3C);
  Result.Purple := Rgb($9333EA);
  Result.Blue := Rgb($2563EB);
  Result.Gray := Rgb($7C8396);
end;

{ Deep slate with softened, lighter accents so nothing glares. }
class function TPalettes.Dark: TPalette;
begin
  Result.Window := Rgb($12141C);
  Result.Surface := Rgb($191C27);
  Result.Raised := Rgb($1F2330);
  Result.Hover := Rgb($262B3A);
  Result.Selected := Rgb($2B2F55);
  Result.Border := Rgb($2E3344);
  Result.ControlBorder := Rgb($6E7690);
  Result.Ink := Rgb($E7E9F2);
  Result.Muted := Rgb($A5ACC0);
  Result.Disabled := Rgb($646B80);
  Result.Accent := Rgb($A5AEFF);
  Result.AccentHover := Rgb($BCC3FF);
  Result.OnAccent := Rgb($14172A);
  Result.Danger := Rgb($FF8A90);
  Result.DangerHover := Rgb($3A222C);
  Result.Success := Rgb($5BD68A);
  Result.TextString := Rgb($8EE3A8);
  Result.TextNumber := Rgb($93BBFF);
  Result.TextConstant := Rgb($F5C26B);
  Result.TextKey := Rgb($CBB2FF);
  Result.TextNote := Rgb($6FDCCF);
  Result.Green := Rgb($4ADE80);
  Result.Orange := Rgb($FB9A4B);
  Result.Red := Rgb($F87178);
  Result.Purple := Rgb($C084FC);
  Result.Blue := Rgb($6BA5FA);
  Result.Gray := Rgb($9098AE);
end;

class function TPalettes.Mix(AFrom, ATo: TColor; AAmount: Single): TColor;

  function Channel(AShift: Integer): Integer;
  var
    First: Integer;
  begin
    First := (AFrom shr AShift) and $FF;
    Result := Round(First + (((ATo shr AShift) and $FF) - First) * AAmount) shl AShift;
  end;

begin
  if AAmount <= 0 then
    Exit(AFrom);
  if AAmount >= 1 then
    Exit(ATo);
  AFrom := ColorToRGB(AFrom);
  ATo := ColorToRGB(ATo);
  Result := TColor(Channel(0) or Channel(8) or Channel(16));
end;

{ The record holds only colours, so it can be mixed field by field as an array. }
class function TPalettes.Blend(const AFrom, ATo: TPalette; AAmount: Single): TPalette;
type
  TColors = array[0..SizeOf(TPalette) div SizeOf(TColor) - 1] of TColor;
var
  I: Integer;
begin
  for I := 0 to High(TColors) do
    TColors(Result)[I] := Mix(TColors(AFrom)[I], TColors(ATo)[I], AAmount);
end;

end.
