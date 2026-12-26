unit UI.ScrollHost;

{$mode objfpc}{$H+}

interface

uses
  Classes, Controls, ExtCtrls, UI.ScrollTarget, UI.ThemedScrollBar;

type
  { Shows a scrolling control with themed scrollbars. The control is made larger
    than its clipping area, which leaves its native scrollbars out of sight. }
  TScrollHost = class(TPanel)
  private
    FTarget: IScrollTarget;
    FClip: TPanel;
    FVertical, FHorizontal: TThemedScrollBar;
    FTimer: TTimer;
    procedure Tick(Sender: TObject);
    procedure Arrange;
  protected
    procedure Resize; override;
  public
    constructor Create(AOwner: TComponent); override;
    { Moves the target's control into this host. }
    procedure Attach(const ATarget: IScrollTarget);
  end;

implementation

const
  Thickness = 12;

constructor TScrollHost.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  BevelOuter := bvNone;
  FClip := TPanel.Create(Self);
  FClip.BevelOuter := bvNone;
  FClip.Parent := Self;
  FTimer := TTimer.Create(Self);
  FTimer.Enabled := False;
  FTimer.Interval := 40;
  FTimer.OnTimer := @Tick;
end;

procedure TScrollHost.Attach(const ATarget: IScrollTarget);
begin
  FTarget := ATarget;
  ATarget.Control.Align := alNone;
  ATarget.Control.Parent := FClip;
  FVertical := TThemedScrollBar.CreateFor(Self, saVertical, ATarget);
  FVertical.Parent := Self;
  FHorizontal := TThemedScrollBar.CreateFor(Self, saHorizontal, ATarget);
  FHorizontal.Parent := Self;
  Arrange;
  FTimer.Enabled := True;
end;

{ The vertical gutter is always reserved, so content never reflows as it grows. }
procedure TScrollHost.Arrange;
var
  AreaWidth, AreaHeight: Integer;
begin
  if FVertical = nil then
    Exit;
  AreaWidth := ClientWidth - Thickness;
  AreaHeight := ClientHeight;
  if FHorizontal.Needed then
    Dec(AreaHeight, Thickness);
  FClip.SetBounds(0, 0, AreaWidth, AreaHeight);
  FTarget.Control.SetBounds(0, 0, AreaWidth + FTarget.NativeSize(saVertical),
    AreaHeight + FTarget.NativeSize(saHorizontal));
  FVertical.SetBounds(AreaWidth, 0, Thickness, AreaHeight);
  FHorizontal.Visible := FHorizontal.Needed;
  FHorizontal.SetBounds(0, AreaHeight, AreaWidth, Thickness);
end;

{ Content, wheel and keyboard change the scroll state without notice. }
procedure TScrollHost.Tick(Sender: TObject);
begin
  if not IsVisible then
    Exit;
  FClip.Color := Color;
  FVertical.Sync;
  FHorizontal.Sync;
  Arrange;
end;

procedure TScrollHost.Resize;
begin
  inherited Resize;
  Arrange;
end;

end.
