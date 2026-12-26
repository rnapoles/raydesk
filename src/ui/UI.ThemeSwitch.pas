unit UI.ThemeSwitch;

{$mode objfpc}{$H+}

interface

uses
  Classes, Controls, LCLType, UI.Theme, UI.ThemedControl, UI.SwitchPainter;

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
begin
  TSwitchPainter.Paint(Canvas, ClientWidth, ClientHeight, TTheme.Colors,
    TTheme.Darkness, Glow, Focused);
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
