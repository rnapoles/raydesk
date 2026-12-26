unit UI.ThemeApplier;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, Graphics, ExtCtrls, StdCtrls, UI.Theme, UI.Themeable;

type
  { Repaints a control tree with the current palette. Panels with Tag 1 use the
    window colour, other panels the surface colour. }
  TThemeApplier = class
  public
    class procedure Apply(ARoot: TWinControl);
  end;

implementation

class procedure TThemeApplier.Apply(ARoot: TWinControl);
var
  I: Integer;
  Child: TControl;
  Themeable: IThemeable;
begin
  for I := 0 to ARoot.ControlCount - 1 do
  begin
    Child := ARoot.Controls[I];
    if Child is TPanel then
    begin
      if Child.Tag = 1 then
        TPanel(Child).Color := TTheme.Colors.Window
      else
        TPanel(Child).Color := TTheme.Colors.Surface;
    end
    else if Child is TShape then
    begin
      TShape(Child).Pen.Color := TTheme.Colors.Border;
      TShape(Child).Brush.Color := TTheme.Colors.Border;
    end
    else if Child is TLabel then
    begin
      if Child.Tag = 1 then
        TLabel(Child).Font.Color := TTheme.Colors.Ink
      else
        TLabel(Child).Font.Color := TTheme.Colors.Muted;
    end;
    if Supports(Child, IThemeable, Themeable) then
      Themeable.ApplyTheme;
    Child.Invalidate;
    if Child is TWinControl then
      Apply(TWinControl(Child));
  end;
end;

end.
