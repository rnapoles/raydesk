unit UI.ColorBar;

{$mode objfpc}{$H+}

interface

uses
  Classes, Controls, Graphics, LCLType, UI.Theme, UI.Palette, UI.ShapePainter,
  UI.ThemedControl;

type
  { Colour dots used as a filter. Click the active dot to clear it. With the
    keyboard, arrows move and Space toggles. }
  TColorBar = class(TThemedControl)
  private
    FSelected: string;
    FCursorIndex: Integer;
    FHot: Integer;
    FOnSelect: TNotifyEvent;
    procedure ToggleIndex(AIndex: Integer);
    procedure PointAt(AIndex: Integer);
  protected
    procedure Paint; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseLeave; override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
  public
    constructor Create(AOwner: TComponent); override;
    property Selected: string read FSelected;
    property OnSelect: TNotifyEvent write FOnSelect;
  end;

implementation

const
  Spacing = 26;

constructor TColorBar.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Width := Spacing * Length(TTheme.ColorNames) + 4;
  Height := 34;
  Cursor := crHandPoint;
  TabStop := True;
  ShowHint := True;
  FHot := -1;
end;

procedure TColorBar.Paint;
var
  Colors: TPalette;
  I, Middle, Center: Integer;
  Fill: TColor;

  procedure Dot(ARadius: Integer; AColor, ABackdrop: TColor);
  begin
    TShapePainter.RoundRect(Canvas, Classes.Rect(Center - ARadius, Middle - ARadius,
      Center + ARadius, Middle + ARadius), ARadius, AColor, AColor, ABackdrop);
  end;

begin
  Colors := TTheme.Colors;
  Canvas.Brush.Color := Colors.Surface;
  Canvas.FillRect(ClientRect);
  Middle := Height div 2;
  for I := 0 to High(TTheme.ColorNames) do
  begin
    Center := I * Spacing + 15;
    Fill := TTheme.ByName(TTheme.ColorNames[I]);
    if (I = FHot) or (Focused and (I = FCursorIndex)) then
    begin
      if Focused and (I = FCursorIndex) then
      begin
        Dot(13, Colors.Accent, Colors.Surface);
        Dot(11, Colors.Surface, Colors.Accent);
      end
      else
        Dot(12, Colors.Hover, Colors.Surface);
    end;
    if TTheme.ColorNames[I] = FSelected then
    begin
      Dot(10, Colors.Ink, Colors.Surface);
      Dot(8, Colors.Surface, Colors.Ink);
      Dot(6, Fill, Colors.Surface);
    end
    else
      Dot(6, Fill, Colors.Surface);
  end;
end;

procedure TColorBar.ToggleIndex(AIndex: Integer);
begin
  if (AIndex < 0) or (AIndex > High(TTheme.ColorNames)) then
    Exit;
  if FSelected = TTheme.ColorNames[AIndex] then
    FSelected := ''
  else
    FSelected := TTheme.ColorNames[AIndex];
  Invalidate;
  if Assigned(FOnSelect) then
    FOnSelect(Self);
end;

procedure TColorBar.PointAt(AIndex: Integer);
begin
  if (AIndex < 0) or (AIndex > High(TTheme.ColorNames)) then
    Exit;
  FCursorIndex := AIndex;
  Hint := 'Filter by ' + TTheme.ColorNames[AIndex];
  Invalidate;
end;

procedure TColorBar.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  PointAt((X - 2) div Spacing);
  ToggleIndex((X - 2) div Spacing);
end;

procedure TColorBar.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  Index: Integer;
begin
  inherited MouseMove(Shift, X, Y);
  Index := (X - 2) div Spacing;
  if (Index = FHot) or (Index > High(TTheme.ColorNames)) then
    Exit;
  FHot := Index;
  Hint := 'Filter by ' + TTheme.ColorNames[Index];
  Invalidate;
end;

procedure TColorBar.MouseLeave;
begin
  FHot := -1;
  inherited MouseLeave;
  Invalidate;
end;

procedure TColorBar.KeyDown(var Key: Word; Shift: TShiftState);
begin
  inherited KeyDown(Key, Shift);
  case Key of
    VK_LEFT: PointAt(FCursorIndex - 1);
    VK_RIGHT: PointAt(FCursorIndex + 1);
    VK_SPACE, VK_RETURN: ToggleIndex(FCursorIndex);
  else
    Exit;
  end;
  Key := 0;
end;

end.
