unit UI.ThemeSwitch;

{$mode objfpc}{$H+}

interface

uses
  Classes, Types, Controls, Graphics, LCLType, UI.Theme, UI.Palette, UI.Palettes,
  UI.ShapePainter, UI.ThemedControl;

type
  { Light/dark switch: a sun that slides over and becomes a crescent moon. }
  TThemeSwitch = class(TThemedControl)
  protected
    procedure Paint; override;
    procedure Click; override;
    procedure KeyUp(var Key: Word; Shift: TShiftState); override;
  public
    constructor Create(AOwner: TComponent); override;
  end;

implementation

constructor TThemeSwitch.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Width := 62;
  Height := 34;
  TabStop := True;
  Cursor := crHandPoint;
  ShowHint := True;
  Hint := 'Switch between light and dark (Ctrl+T)';
end;

procedure TThemeSwitch.Paint;
var
  Colors: TPalette;
  Track, Knob: TColor;
  Edge, Offset: Integer;

  procedure Disc(ALeft, ATop, ASize: Integer; AColor, ABackdrop: TColor);
  begin
    TShapePainter.RoundRect(Canvas, Rect(ALeft, ATop, ALeft + ASize, ATop + ASize),
      ASize div 2, AColor, AColor, ABackdrop);
  end;

begin
  Colors := TTheme.Colors;
  Canvas.Brush.Color := Colors.Surface;
  Canvas.FillRect(ClientRect);
  Edge := (Height - 28) div 2;
  Track := TPalettes.Mix(Colors.Raised, Colors.Hover, Glow);
  if Focused then
    TShapePainter.RoundRect(Canvas, Rect(3, Edge, Width - 3, Edge + 28), 14, Track,
      Colors.Accent, Colors.Surface)
  else
    TShapePainter.RoundRect(Canvas, Rect(3, Edge, Width - 3, Edge + 28), 14, Track,
      Colors.ControlBorder, Colors.Surface);
  if Focused then
    TShapePainter.RoundRect(Canvas, Rect(4, Edge + 1, Width - 4, Edge + 27), 13, Track,
      Colors.Accent, Track);
  Offset := 6 + Round(TTheme.Darkness * (Width - 12 - 22));
  Knob := TPalettes.Mix(Colors.Orange, Colors.Accent, TTheme.Darkness);
  Disc(Offset, Edge + 3, 22, Knob, Track);
  { The shadow disc slides in to carve the moon. }
  if TTheme.Darkness > 0.5 then
    Disc(Offset + 8, Edge + 4, Round(30 * (TTheme.Darkness - 0.5)), Track, Knob);
end;

procedure TThemeSwitch.Click;
begin
  inherited Click;
  TTheme.Toggle;
end;

procedure TThemeSwitch.KeyUp(var Key: Word; Shift: TShiftState);
begin
  inherited KeyUp(Key, Shift);
  if (Key = VK_RETURN) or (Key = VK_SPACE) then
    Click;
end;

end.
