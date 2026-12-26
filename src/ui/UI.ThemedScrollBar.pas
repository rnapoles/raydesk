unit UI.ThemedScrollBar;

{$mode objfpc}{$H+}

interface

uses
  Classes, Types, Math, Controls, Graphics, UI.Theme, UI.Palette, UI.Palettes,
  UI.ShapePainter, UI.ThemedControl, UI.ScrollTarget;

type
  { Slim scrollbar in the theme colours. Drag the thumb, or click the track to
    move one page. The content itself keeps the keyboard and wheel handling. }
  TThemedScrollBar = class(TThemedControl)
  private
    FAxis: TScrollAxis;
    FTarget: IScrollTarget;
    FTotal, FPage, FPosition: Integer;
    FDragging: Boolean;
    FGrab: Integer;
    function TrackLength: Integer;
    function ThumbLength: Integer;
    function ThumbStart: Integer;
    function Along(X, Y: Integer): Integer;
    procedure MoveTo(APosition: Integer);
  protected
    procedure Paint; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
  public
    constructor CreateFor(AOwner: TComponent; AAxis: TScrollAxis;
      const ATarget: IScrollTarget); reintroduce;
    { Reads the target again and repaints when it moved. }
    procedure Sync;
    function Needed: Boolean;
  end;

implementation

const
  MinThumb = 32;

constructor TThemedScrollBar.CreateFor(AOwner: TComponent; AAxis: TScrollAxis;
  const ATarget: IScrollTarget);
begin
  inherited Create(AOwner);
  FAxis := AAxis;
  FTarget := ATarget;
end;

procedure TThemedScrollBar.Sync;
var
  Total, Page, Position: Integer;
begin
  FTarget.Metrics(FAxis, Total, Page, Position);
  if (Total = FTotal) and (Page = FPage) and (Position = FPosition) then
    Exit;
  FTotal := Total;
  FPage := Page;
  FPosition := Position;
  Invalidate;
end;

function TThemedScrollBar.Needed: Boolean;
begin
  Result := FTotal > FPage;
end;

function TThemedScrollBar.TrackLength: Integer;
begin
  if FAxis = saVertical then
    Result := Height - 4
  else
    Result := Width - 4;
end;

function TThemedScrollBar.ThumbLength: Integer;
begin
  Result := EnsureRange(Round(TrackLength * FPage / Max(1, FTotal)),
    Min(MinThumb, TrackLength), TrackLength);
end;

function TThemedScrollBar.ThumbStart: Integer;
begin
  Result := 2 + Round((TrackLength - ThumbLength) *
    EnsureRange(FPosition / Max(1, FTotal - FPage), 0, 1));
end;

function TThemedScrollBar.Along(X, Y: Integer): Integer;
begin
  if FAxis = saVertical then
    Result := Y
  else
    Result := X;
end;

procedure TThemedScrollBar.MoveTo(APosition: Integer);
begin
  FTarget.ScrollTo(FAxis, EnsureRange(APosition, 0, Max(0, FTotal - FPage)));
  Sync;
end;

procedure TThemedScrollBar.Paint;
var
  Colors: TPalette;
  Thumb: TColor;
  Size, Start, Inset: Integer;
  Area: TRect;
begin
  Colors := TTheme.Colors;
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := Colors.Surface;
  Canvas.FillRect(ClientRect);
  if not Needed then
    Exit;
  Thumb := TPalettes.Mix(Colors.Surface, Colors.ControlBorder, 0.55 + 0.45 * Glow);
  if FDragging then
    Thumb := Colors.Muted;
  Start := ThumbStart;
  Size := ThumbLength;
  { The thumb widens a little under the pointer. }
  Inset := 3;
  if Hovered or FDragging then
    Inset := 2;
  if FAxis = saVertical then
    Area := Rect(Inset, Start, Width - Inset, Start + Size)
  else
    Area := Rect(Start, Inset, Start + Size, Height - Inset);
  TShapePainter.RoundRect(Canvas, Area, Min(Area.Width, Area.Height) div 2, Thumb,
    Thumb, Colors.Surface);
end;

procedure TThemedScrollBar.MouseDown(Button: TMouseButton; Shift: TShiftState;
  X, Y: Integer);
var
  Point: Integer;
begin
  inherited MouseDown(Button, Shift, X, Y);
  if (Button <> mbLeft) or not Needed then
    Exit;
  Point := Along(X, Y);
  if Point < ThumbStart then
    MoveTo(FPosition - FPage)
  else if Point >= ThumbStart + ThumbLength then
    MoveTo(FPosition + FPage)
  else
  begin
    FDragging := True;
    FGrab := Point - ThumbStart;
    Invalidate;
  end;
end;

procedure TThemedScrollBar.MouseMove(Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseMove(Shift, X, Y);
  if FDragging then
    MoveTo(Round((Along(X, Y) - FGrab - 2) / Max(1, TrackLength - ThumbLength) *
      (FTotal - FPage)));
end;

procedure TThemedScrollBar.MouseUp(Button: TMouseButton; Shift: TShiftState;
  X, Y: Integer);
begin
  inherited MouseUp(Button, Shift, X, Y);
  FDragging := False;
  Invalidate;
end;

end.
