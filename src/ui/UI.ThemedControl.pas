unit UI.ThemedControl;

{$mode objfpc}{$H+}

interface

uses
  Classes, Controls, Graphics, ExtCtrls, UI.Theme, UI.Themeable;

type
  { Base of the custom controls: fading hover highlight and focus repainting. }
  TThemedControl = class(TCustomControl, IThemeable)
  private
    FFade: TTimer;
    FGlow: Single;
    FHovered: Boolean;
    procedure FadeStep(Sender: TObject);
  protected
    procedure MouseEnter; override;
    procedure MouseLeave; override;
    procedure DoEnter; override;
    procedure DoExit; override;
    procedure EnabledChanged; override;
    { 0 when idle, rising to 1 while the pointer is over the control. }
    property Glow: Single read FGlow;
    property Hovered: Boolean read FHovered;
  public
    constructor Create(AOwner: TComponent); override;
    procedure ApplyTheme; virtual;
  end;

implementation

constructor TThemedControl.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  DoubleBuffered := True;
  FFade := TTimer.Create(Self);
  FFade.Enabled := False;
  FFade.Interval := 16;
  FFade.OnTimer := @FadeStep;
end;

procedure TThemedControl.ApplyTheme;
begin
  Invalidate;
end;

procedure TThemedControl.FadeStep(Sender: TObject);
begin
  if FHovered then
    FGlow := FGlow + 0.2
  else
    FGlow := FGlow - 0.2;
  if (FGlow >= 1) or (FGlow <= 0) then
  begin
    FGlow := Ord(FHovered);
    FFade.Enabled := False;
  end;
  Invalidate;
end;

procedure TThemedControl.MouseEnter;
begin
  inherited MouseEnter;
  FHovered := True;
  FFade.Enabled := True;
end;

procedure TThemedControl.MouseLeave;
begin
  inherited MouseLeave;
  FHovered := False;
  FFade.Enabled := True;
end;

procedure TThemedControl.DoEnter;
begin
  inherited DoEnter;
  Invalidate;
end;

procedure TThemedControl.DoExit;
begin
  inherited DoExit;
  Invalidate;
end;

procedure TThemedControl.EnabledChanged;
begin
  inherited EnabledChanged;
  Invalidate;
end;

end.
