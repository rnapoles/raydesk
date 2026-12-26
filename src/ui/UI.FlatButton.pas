unit UI.FlatButton;

{$mode objfpc}{$H+}

interface

uses
  Classes, Types, Controls, Graphics, LCLType, UI.Theme, UI.Palette, UI.Palettes,
  UI.ShapePainter, UI.ThemedControl;

type
  TButtonKind = (bkSecondary, bkPrimary, bkDanger, bkGhost);

  { Themed button with hover, pressed, disabled and keyboard focus states. }
  TFlatButton = class(TThemedControl)
  private
    FKind: TButtonKind;
    FPressed: Boolean;
    procedure SetKind(AValue: TButtonKind);
  protected
    procedure Paint; override;
    procedure CalculatePreferredSize(var PreferredWidth, PreferredHeight: Integer;
      WithThemeSpace: Boolean); override;
    procedure TextChanged; override;
    procedure MouseLeave; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure KeyUp(var Key: Word; Shift: TShiftState); override;
  public
    constructor Create(AOwner: TComponent); override;
    property Kind: TButtonKind write SetKind;
    property Caption;
    property OnClick;
  end;

implementation

constructor TFlatButton.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle - [csSetCaption];
  Height := 34;
  Width := 90;
  TabStop := True;
  Cursor := crHandPoint;
end;

procedure TFlatButton.SetKind(AValue: TButtonKind);
begin
  FKind := AValue;
  Invalidate;
end;

procedure TFlatButton.CalculatePreferredSize(var PreferredWidth,
  PreferredHeight: Integer; WithThemeSpace: Boolean);
var
  Measure: TBitmap;
begin
  Measure := TBitmap.Create;
  try
    Measure.Canvas.Font := Font;
    PreferredWidth := Measure.Canvas.TextWidth(Caption) + 30;
  finally
    Measure.Free;
  end;
  PreferredHeight := 34;
end;

procedure TFlatButton.TextChanged;
begin
  inherited TextChanged;
  InvalidatePreferredSize;
  AdjustSize;
  Invalidate;
end;

procedure TFlatButton.Paint;
var
  Colors: TPalette;
  Fill, HoverFill, Line, Ink: TColor;
  Size: TSize;
begin
  Colors := TTheme.Colors;
  Fill := Colors.Surface;
  HoverFill := Colors.Hover;
  Line := Colors.ControlBorder;
  Ink := Colors.Ink;
  case FKind of
    bkPrimary:
      begin
        Fill := Colors.Accent;
        HoverFill := Colors.AccentHover;
        Line := Fill;
        Ink := Colors.OnAccent;
      end;
    bkDanger:
      begin
        HoverFill := Colors.DangerHover;
        Line := Colors.Danger;
        Ink := Colors.Danger;
      end;
    bkGhost:
      begin
        Line := Colors.Surface;
        Ink := Colors.Muted;
      end;
  end;
  if Enabled then
  begin
    Fill := TPalettes.Mix(Fill, HoverFill, Glow);
    if FKind in [bkPrimary, bkGhost] then
      Line := Fill;
    if FPressed then
      Fill := TPalettes.Mix(Fill, Colors.Ink, 0.12);
  end
  else
  begin
    Fill := Colors.Raised;
    Line := Colors.Border;
    Ink := Colors.Disabled;
  end;

  Canvas.Brush.Color := Colors.Surface;
  Canvas.FillRect(ClientRect);
  if Focused then
  begin
    { A two pixel ring, separated from the button so it shows on any fill. }
    TShapePainter.RoundRect(Canvas, ClientRect, 10, Colors.Accent, Colors.Accent, Colors.Surface);
    TShapePainter.RoundRect(Canvas, Rect(2, 2, Width - 2, Height - 2), 8,
      Colors.Surface, Colors.Surface, Colors.Accent);
    TShapePainter.RoundRect(Canvas, Rect(3, 3, Width - 3, Height - 3), 7, Fill, Line, Colors.Surface);
  end
  else
    TShapePainter.RoundRect(Canvas, ClientRect, 9, Fill, Line, Colors.Surface);
  Canvas.Font := Font;
  Canvas.Font.Color := Ink;
  Canvas.Brush.Style := bsClear;
  Size := Canvas.TextExtent(Caption);
  Canvas.TextOut((Width - Size.cx) div 2, (Height - Size.cy) div 2, Caption);
end;

procedure TFlatButton.MouseLeave;
begin
  FPressed := False;
  inherited MouseLeave;
end;

procedure TFlatButton.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  FPressed := Button = mbLeft;
  Invalidate;
end;

{ The inherited handlers raise OnClick; this only resets the pressed look. }
procedure TFlatButton.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  FPressed := False;
  Invalidate;
  inherited MouseUp(Button, Shift, X, Y);
end;

procedure TFlatButton.KeyUp(var Key: Word; Shift: TShiftState);
begin
  inherited KeyUp(Key, Shift);
  if (Key = VK_RETURN) or (Key = VK_SPACE) then
    Click;
end;

end.
