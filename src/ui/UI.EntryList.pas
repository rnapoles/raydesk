unit UI.EntryList;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Types, Controls, Graphics, StdCtrls, LCLType,
  Domain.Entry, Domain.EntryStore, Domain.EntryFilter, UI.Theme, UI.Palette,
  UI.ShapePainter, UI.Themeable;

type
  { Timeline of the entries that pass the current filter, newest first. }
  TEntryList = class(TCustomListBox, IThemeable)
  private
    FHot: Integer;
    procedure DrawEntry(Control: TWinControl; Index: Integer; ARect: TRect;
      State: TOwnerDrawState);
    procedure SetHot(AIndex: Integer);
  protected
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseLeave; override;
    procedure DoEnter; override;
    procedure DoExit; override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure ApplyTheme;
    procedure Fill(AStore: TEntryStore; AFilter: TEntryFilter);
    function Selected: TEntry;
    property OnSelectionChange;
  end;

implementation

const
  RailX = 18;
  TextX = 34;

constructor TEntryList.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Style := lbOwnerDrawFixed;
  ItemHeight := 58;
  BorderStyle := bsNone;
  OnDrawItem := @DrawEntry;
  FHot := -1;
  ApplyTheme;
end;

procedure TEntryList.ApplyTheme;
begin
  Color := TTheme.Colors.Surface;
  Invalidate;
end;

{ Call right after any store change: items hold references to live entries. }
procedure TEntryList.Fill(AStore: TEntryStore; AFilter: TEntryFilter);
var
  I, Index: Integer;
  Previous: Pointer;
begin
  { The previous entry may already be freed, so only its address is compared. }
  Previous := Selected;
  Items.BeginUpdate;
  try
    Items.Clear;
    for I := AStore.Count - 1 downto 0 do
      if AFilter.Matches(AStore[I]) then
        Items.AddObject(AStore[I].Summary, AStore[I]);
  finally
    Items.EndUpdate;
  end;
  Index := -1;
  if Previous <> nil then
    Index := Items.IndexOfObject(TObject(Previous));
  if (Index < 0) and (Items.Count > 0) then
    Index := 0;
  ItemIndex := Index;
  Invalidate;
end;

function TEntryList.Selected: TEntry;
begin
  if (ItemIndex >= 0) and (ItemIndex < Items.Count) then
    Result := TEntry(Items.Objects[ItemIndex])
  else
    Result := nil;
end;

procedure TEntryList.SetHot(AIndex: Integer);
begin
  if AIndex = FHot then
    Exit;
  FHot := AIndex;
  Invalidate;
end;

procedure TEntryList.MouseMove(Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseMove(Shift, X, Y);
  SetHot(ItemAtPos(Point(X, Y), True));
end;

procedure TEntryList.MouseLeave;
begin
  inherited MouseLeave;
  SetHot(-1);
end;

procedure TEntryList.DoEnter;
begin
  inherited DoEnter;
  Invalidate;
end;

procedure TEntryList.DoExit;
begin
  inherited DoExit;
  Invalidate;
end;

{ A vertical rail joins the entries; each one marks it with its colour. }
procedure TEntryList.DrawEntry(Control: TWinControl; Index: Integer; ARect: TRect;
  State: TOwnerDrawState);
var
  Colors: TPalette;
  Entry: TEntry;
  Back, Mark, Line: TColor;
  Title, Time: string;
  Card, Clip: TRect;
  DotY: Integer;
begin
  Entry := TEntry(Items.Objects[Index]);
  Colors := TTheme.Colors;
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := Colors.Surface;
  Canvas.FillRect(ARect);

  Back := Colors.Surface;
  if Index = FHot then
    Back := Colors.Hover;
  if odSelected in State then
    Back := Colors.Selected;
  Line := Back;
  if (odSelected in State) and Focused then
    Line := Colors.Accent;
  Card := Rect(ARect.Left + 6, ARect.Top + 2, ARect.Right - 6, ARect.Bottom - 2);
  TShapePainter.RoundRect(Canvas, Card, 9, Back, Line, Colors.Surface);

  Canvas.Brush.Color := Colors.Border;
  Canvas.FillRect(ARect.Left + RailX, ARect.Top, ARect.Left + RailX + 1, ARect.Bottom);
  DotY := ARect.Top + 17;
  Mark := Colors.ControlBorder;
  if Entry.Style.Color <> '' then
    Mark := TTheme.ByName(Entry.Style.Color);
  TShapePainter.RoundRect(Canvas, Rect(ARect.Left + RailX - 4, DotY - 4,
    ARect.Left + RailX + 5, DotY + 5), 4, Mark, Mark, Back);

  Time := FormatDateTime('hh:nn:ss', Entry.ReceivedAt);
  Title := Entry.Kind;
  if Entry.Style.Caption <> '' then
    Title := Entry.Style.Caption + '  ·  ' + Title;
  Canvas.Font := Font;
  Canvas.Brush.Style := bsClear;
  Canvas.Font.Color := Colors.Muted;
  Canvas.TextOut(Card.Right - Canvas.TextWidth(Time) - 10, ARect.Top + 9, Time);
  Canvas.Font.Color := Colors.Ink;
  Canvas.Font.Style := [fsBold];
  Clip := Rect(ARect.Left + TextX, ARect.Top, Card.Right - Canvas.TextWidth(Time) - 18,
    ARect.Bottom);
  Canvas.TextRect(Clip, Clip.Left, ARect.Top + 9, Title);
  Canvas.Font.Style := [];
  Canvas.Font.Color := Colors.Muted;
  if Entry.Style.Collapsed then
    Canvas.Font.Color := Colors.Disabled;
  Clip.Right := Card.Right - 8;
  Canvas.TextRect(Clip, Clip.Left, ARect.Top + 31, Entry.Summary);
end;

end.
