unit UI.ColorBar;

{$mode objfpc}{$H+}

interface

uses
  Classes, Controls, Graphics, UI.Theme, UI.ShapePainter;

type
  { Clickable colour dots used as a filter. Click the active dot to clear it. }
  TColorBar = class(TCustomControl)
  private
    FSelected: string;
    FOnSelect: TNotifyEvent;
  protected
    procedure Paint; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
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
  Width := Spacing * Length(TTheme.ColorNames) + 8;
  Cursor := crHandPoint;
end;

procedure TColorBar.Paint;
var
  I, Middle, Center: Integer;
  Fill: TColor;

  procedure Dot(ARadius: Integer; AColor, ABackdrop: TColor);
  begin
    TShapePainter.RoundRect(Canvas, Classes.Rect(Center - ARadius, Middle - ARadius,
      Center + ARadius, Middle + ARadius), ARadius, AColor, AColor, ABackdrop);
  end;

begin
  Canvas.Brush.Color := TTheme.Surface;
  Canvas.FillRect(ClientRect);
  Middle := Height div 2;
  for I := 0 to High(TTheme.ColorNames) do
  begin
    Center := I * Spacing + 13;
    Fill := TTheme.ByName(TTheme.ColorNames[I]);
    if TTheme.ColorNames[I] <> FSelected then
      Dot(7, Fill, TTheme.Surface)
    else
    begin
      { The active filter gets a ring around its dot. }
      Dot(11, Fill, TTheme.Surface);
      Dot(9, TTheme.Surface, Fill);
      Dot(7, Fill, TTheme.Surface);
    end;
  end;
end;

procedure TColorBar.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  Index: Integer;
begin
  inherited MouseDown(Button, Shift, X, Y);
  Index := X div Spacing;
  if (Index < 0) or (Index > High(TTheme.ColorNames)) then
    Exit;
  if FSelected = TTheme.ColorNames[Index] then
    FSelected := ''
  else
    FSelected := TTheme.ColorNames[Index];
  Invalidate;
  if Assigned(FOnSelect) then
    FOnSelect(Self);
end;

end.
