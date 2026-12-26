unit UI.TabStrip;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, Controls, Graphics, LCLType, UI.Theme, UI.Palette,
  UI.ShapePainter, UI.ThemedControl;

type
  { Tab bar: one tab per screen plus the archive. Arrow keys, Home and End move
    between tabs, and it scrolls when the tabs do not fit. }
  TTabStrip = class(TThemedControl)
  private
    FTabs: TStringList;
    FActive: Integer;
    FHot: Integer;
    FScroll: Integer;
    FUnderlineName: string;
    FOnSelect: TNotifyEvent;
    function TabWidth(AIndex: Integer): Integer;
    function TabLeft(AIndex: Integer): Integer;
    function TabAt(X: Integer): Integer;
    procedure RevealActive;
    procedure Choose(AIndex: Integer);
    procedure SetUnderlineName(const AValue: string);
  protected
    procedure Paint; override;
    procedure Resize; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseLeave; override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure SetTabs(ATabs: TStrings; AActive: Integer);
    property Active: Integer read FActive;
    { A tag colour name, or empty for the accent colour. }
    property UnderlineName: string write SetUnderlineName;
    property OnSelect: TNotifyEvent write FOnSelect;
  end;

implementation

const
  Margin = 12;
  Gap = 4;

constructor TTabStrip.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FTabs := TStringList.Create;
  FHot := -1;
  Height := 44;
  TabStop := True;
end;

destructor TTabStrip.Destroy;
begin
  FTabs.Free;
  inherited Destroy;
end;

procedure TTabStrip.SetUnderlineName(const AValue: string);
begin
  FUnderlineName := AValue;
  Invalidate;
end;

procedure TTabStrip.SetTabs(ATabs: TStrings; AActive: Integer);
begin
  if (FActive = AActive) and FTabs.Equals(ATabs) then
    Exit;
  FTabs.Assign(ATabs);
  FActive := AActive;
  RevealActive;
  Invalidate;
end;

function TTabStrip.TabWidth(AIndex: Integer): Integer;
begin
  Result := Canvas.TextWidth(FTabs[AIndex]) + 30;
end;

function TTabStrip.TabLeft(AIndex: Integer): Integer;
var
  I: Integer;
begin
  Result := Margin - FScroll;
  for I := 0 to AIndex - 1 do
    Inc(Result, TabWidth(I) + Gap);
end;

function TTabStrip.TabAt(X: Integer): Integer;
var
  I: Integer;
begin
  for I := 0 to FTabs.Count - 1 do
    if (X >= TabLeft(I)) and (X < TabLeft(I) + TabWidth(I)) then
      Exit(I);
  Result := -1;
end;

procedure TTabStrip.RevealActive;
var
  Start: Integer;
begin
  if (FActive < 0) or (FActive >= FTabs.Count) or not HandleAllocated then
    Exit;
  Start := TabLeft(FActive) + FScroll;
  FScroll := Max(0, Max(Min(FScroll, Start - Margin),
    Start + TabWidth(FActive) + Margin - Width));
end;

procedure TTabStrip.Resize;
begin
  inherited Resize;
  RevealActive;
end;

procedure TTabStrip.Paint;
var
  Colors: TPalette;
  I, Start, Size: Integer;
  Line: TColor;
begin
  Colors := TTheme.Colors;
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := Colors.Surface;
  Canvas.FillRect(ClientRect);
  if FUnderlineName = '' then
    Line := Colors.Accent
  else
    Line := TTheme.ByName(FUnderlineName);
  for I := 0 to FTabs.Count - 1 do
  begin
    Start := TabLeft(I);
    Size := TabWidth(I);
    if (I = FHot) and (I <> FActive) then
      TShapePainter.RoundRect(Canvas, Rect(Start, 6, Start + Size, Height - 8), 8,
        Colors.Hover, Colors.Hover, Colors.Surface);
    if (I = FActive) and Focused then
      TShapePainter.RoundRect(Canvas, Rect(Start, 6, Start + Size, Height - 8), 8,
        Colors.Selected, Colors.Accent, Colors.Surface);
    Canvas.Brush.Style := bsClear;
    Canvas.Font.Style := [];
    Canvas.Font.Color := Colors.Muted;
    if I = FActive then
      Canvas.Font.Color := Colors.Ink;
    Canvas.TextOut(Start + 15, (Height - 2 - Canvas.TextHeight('A')) div 2, FTabs[I]);
    Canvas.Brush.Style := bsSolid;
    if I = FActive then
      TShapePainter.RoundRect(Canvas, Rect(Start + 10, Height - 3, Start + Size - 10, Height),
        1, Line, Line, Colors.Surface);
  end;
end;

procedure TTabStrip.Choose(AIndex: Integer);
begin
  if (AIndex < 0) or (AIndex >= FTabs.Count) then
    Exit;
  FActive := AIndex;
  RevealActive;
  Invalidate;
  if Assigned(FOnSelect) then
    FOnSelect(Self);
end;

procedure TTabStrip.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  if Button = mbLeft then
    Choose(TabAt(X));
end;

procedure TTabStrip.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  Index: Integer;
begin
  inherited MouseMove(Shift, X, Y);
  Index := TabAt(X);
  if Index = FHot then
    Exit;
  FHot := Index;
  if Index < 0 then
    Cursor := crDefault
  else
    Cursor := crHandPoint;
  Invalidate;
end;

procedure TTabStrip.MouseLeave;
begin
  FHot := -1;
  inherited MouseLeave;
  Invalidate;
end;

procedure TTabStrip.KeyDown(var Key: Word; Shift: TShiftState);
begin
  inherited KeyDown(Key, Shift);
  case Key of
    VK_LEFT: Choose(FActive - 1);
    VK_RIGHT: Choose(FActive + 1);
    VK_HOME: Choose(0);
    VK_END: Choose(FTabs.Count - 1);
  else
    Exit;
  end;
  Key := 0;
end;

end.
