unit UI.EntryTable;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Types, Contnrs, Controls, Graphics, StdCtrls, Grids, Domain.Entry,
  UI.Theme, UI.Palette, UI.Themeable;

type
  { Themed table of stored entries with resizable columns and multiple selection
    (Shift or Ctrl). }
  TEntryTable = class(TDrawGrid, IThemeable)
  private
    FEntries: TFPObjectList;
    FOnPick: TNotifyEvent;
    function CellText(ACol, ARow: Integer): string;
    function EntryAt(ARow: Integer): TEntry;
  protected
    procedure DrawCell(ACol, ARow: Integer; ARect: TRect; AState: TGridDrawState); override;
    procedure AfterMoveSelection(const PriorCol, PriorRow: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure ApplyTheme;
    { The list stays owned by the caller and must outlive its display. }
    procedure Show_(AEntries: TFPObjectList);
    function CurrentEntry: TEntry;
    function SelectedEntries: TFPList;
    property OnPick: TNotifyEvent write FOnPick;
  end;

implementation

const
  Titles: array[0..4] of string = ('Received', 'Type', 'Label', 'Screen', 'Summary');
  Widths: array[0..4] of Integer = (170, 110, 110, 100, 520);

constructor TEntryTable.Create(AOwner: TComponent);
var
  I: Integer;
begin
  inherited Create(AOwner);
  ColCount := Length(Titles);
  FixedCols := 0;
  FixedRows := 1;
  RowCount := 1;
  DefaultRowHeight := 32;
  for I := 0 to High(Widths) do
    ColWidths[I] := Widths[I];
  Options := [goRowSelect, goRangeSelect, goColSizing, goThumbTracking];
  RangeSelectMode := rsmMulti;
  BorderStyle := bsNone;
  ScrollBars := ssNone;
  Flat := True;
  FocusRectVisible := False;
  DefaultDrawing := False;
  ApplyTheme;
end;

procedure TEntryTable.ApplyTheme;
begin
  Color := TTheme.Colors.Surface;
  FixedColor := TTheme.Colors.Raised;
  Invalidate;
end;

procedure TEntryTable.Show_(AEntries: TFPObjectList);
begin
  FEntries := AEntries;
  ClearSelections;
  RowCount := AEntries.Count + 1;
  if AEntries.Count > 0 then
    Row := 1;
  Invalidate;
end;

function TEntryTable.EntryAt(ARow: Integer): TEntry;
begin
  if (FEntries <> nil) and (ARow >= 1) and (ARow <= FEntries.Count) then
    Result := TEntry(FEntries[ARow - 1])
  else
    Result := nil;
end;

function TEntryTable.CurrentEntry: TEntry;
begin
  Result := EntryAt(Row);
end;

{ The caller frees the list; the entries remain owned by the data source. }
function TEntryTable.SelectedEntries: TFPList;
var
  I, Index: Integer;

  procedure Include(AFirst, ALast: Integer);
  var
    R: Integer;
  begin
    for R := AFirst to ALast do
      if (EntryAt(R) <> nil) and (Result.IndexOf(EntryAt(R)) < 0) then
        Result.Add(EntryAt(R));
  end;

begin
  Result := TFPList.Create;
  for Index := 0 to SelectedRangeCount - 1 do
    Include(SelectedRange[Index].Top, SelectedRange[Index].Bottom);
  I := Row;
  if Result.Count = 0 then
    Include(I, I);
end;

function TEntryTable.CellText(ACol, ARow: Integer): string;
var
  Entry: TEntry;
begin
  if ARow = 0 then
    Exit(Titles[ACol]);
  Entry := EntryAt(ARow);
  if Entry = nil then
    Exit('');
  case ACol of
    0: Result := FormatDateTime('yyyy-mm-dd hh:nn:ss', Entry.ReceivedAt);
    1: Result := Entry.Kind;
    2: Result := Entry.Style.Caption;
    3: Result := Entry.Screen;
  else
    Result := Entry.Summary;
  end;
end;

procedure TEntryTable.DrawCell(ACol, ARow: Integer; ARect: TRect; AState: TGridDrawState);
var
  Colors: TPalette;
  Entry: TEntry;
  Fill: TColor;
  Indent: Integer;
begin
  Colors := TTheme.Colors;
  Fill := Colors.Surface;
  if ARow = 0 then
    Fill := Colors.Raised
  else if (gdSelected in AState) or IsCellSelected[ACol, ARow] then
    Fill := Colors.Selected;
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := Fill;
  Canvas.FillRect(ARect);
  Canvas.Brush.Color := Colors.Border;
  Canvas.FillRect(ARect.Left, ARect.Bottom - 1, ARect.Right, ARect.Bottom);
  Indent := 10;
  Entry := EntryAt(ARow);
  if ACol = 0 then
  begin
    Indent := 18;
    if (Entry <> nil) and (Entry.Style.Color <> '') then
    begin
      Canvas.Brush.Color := TTheme.ByName(Entry.Style.Color);
      Canvas.FillRect(ARect.Left + 6, ARect.Top + 8, ARect.Left + 10, ARect.Bottom - 9);
    end;
  end;
  Canvas.Brush.Style := bsClear;
  Canvas.Font := Font;
  Canvas.Font.Color := Colors.Ink;
  if ARow = 0 then
  begin
    Canvas.Font.Color := Colors.Muted;
    Canvas.Font.Style := [fsBold];
  end;
  Canvas.TextRect(ARect, ARect.Left + Indent,
    ARect.Top + (ARect.Bottom - ARect.Top - Canvas.TextHeight('A')) div 2,
    CellText(ACol, ARow));
end;

procedure TEntryTable.AfterMoveSelection(const PriorCol, PriorRow: Integer);
begin
  inherited AfterMoveSelection(PriorCol, PriorRow);
  Invalidate;
  if Assigned(FOnPick) then
    FOnPick(Self);
end;

end.
