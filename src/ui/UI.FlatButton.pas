unit UI.FlatButton;

{$mode objfpc}{$H+}

interface

uses
  Classes, Types, Controls, Graphics, LCLType, UI.Theme, UI.ShapePainter;

type
  TButtonKind = (bkSecondary, bkPrimary, bkDanger, bkGhost);

  { Themed button with hover, pressed, disabled and keyboard focus states. }
  TFlatButton = class(TCustomControl)
  private
    FKind: TButtonKind;
    FHovered: Boolean;
    FPressed: Boolean;
    procedure SetKind(AValue: TButtonKind);
  protected
    procedure Paint; override;
    procedure CalculatePreferredSize(var PreferredWidth, PreferredHeight: Integer;
      WithThemeSpace: Boolean); override;
    procedure TextChanged; override;
    procedure MouseEnter; override;
    procedure MouseLeave; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure KeyUp(var Key: Word; Shift: TShiftState); override;
    procedure DoEnter; override;
    procedure DoExit; override;
    procedure EnabledChanged; override;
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
    PreferredWidth := Measure.Canvas.TextWidth(Caption) + 32;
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
  Fill, Line, Ink: TColor;
  Size: TSize;
begin
  Fill := TTheme.Surface;
  Line := TTheme.Border;
  Ink := TTheme.Ink;
  case FKind of
    bkPrimary:
      begin
        Fill := TTheme.Accent;
        Line := Fill;
        Ink := TTheme.Surface;
      end;
    bkDanger:
      begin
        Line := TTheme.DangerBorder;
        Ink := TTheme.Danger;
      end;
    bkGhost:
      begin
        Line := TTheme.Surface;
        Ink := TTheme.Muted;
      end;
  end;
  if Enabled and (FHovered or FPressed) then
    case FKind of
      bkPrimary: Fill := TTheme.AccentHover;
      bkDanger: Fill := TTheme.DangerHover;
    else
      Fill := TTheme.Hover;
    end;
  if Enabled and FPressed and (FKind <> bkPrimary) then
    Fill := TTheme.Border;
  if not Enabled then
  begin
    Fill := TTheme.Surface;
    Line := TTheme.Border;
    Ink := TTheme.Disabled;
  end;
  if Focused then
    Line := TTheme.Accent;

  Canvas.Brush.Color := TTheme.Surface;
  Canvas.FillRect(ClientRect);
  TShapePainter.RoundRect(Canvas, ClientRect, 8, Fill, Line, TTheme.Surface);
  Canvas.Font := Font;
  Canvas.Font.Color := Ink;
  Canvas.Brush.Style := bsClear;
  Size := Canvas.TextExtent(Caption);
  Canvas.TextOut((Width - Size.cx) div 2, (Height - Size.cy) div 2, Caption);
end;

procedure TFlatButton.MouseEnter;
begin
  inherited MouseEnter;
  FHovered := True;
  Invalidate;
end;

procedure TFlatButton.MouseLeave;
begin
  inherited MouseLeave;
  FHovered := False;
  FPressed := False;
  Invalidate;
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

procedure TFlatButton.DoEnter;
begin
  inherited DoEnter;
  Invalidate;
end;

procedure TFlatButton.DoExit;
begin
  inherited DoExit;
  Invalidate;
end;

procedure TFlatButton.EnabledChanged;
begin
  inherited EnabledChanged;
  Invalidate;
end;

end.
