unit UI.ColorBar;

{$mode objfpc}{$H+}

interface

uses
  Classes, Controls, Graphics, UI.Theme;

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
end;

procedure TColorBar.Paint;
var
  I, Middle, Radius: Integer;
begin
  Canvas.Brush.Color := TTheme.Surface;
  Canvas.FillRect(ClientRect);
  Middle := Height div 2;
  for I := 0 to High(TTheme.ColorNames) do
  begin
    Canvas.Brush.Color := TTheme.ByName(TTheme.ColorNames[I]);
    Canvas.Pen.Color := Canvas.Brush.Color;
    Radius := 6;
    if TTheme.ColorNames[I] = FSelected then
    begin
      Radius := 9;
      Canvas.Pen.Color := TTheme.Ink;
    end;
    Canvas.Ellipse(I * Spacing + 13 - Radius, Middle - Radius,
      I * Spacing + 13 + Radius, Middle + Radius);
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
