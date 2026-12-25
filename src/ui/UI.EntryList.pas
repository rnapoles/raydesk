unit UI.EntryList;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Types, Controls, Graphics, StdCtrls, LCLType,
  Domain.Entry, Domain.EntryStore, Domain.EntryFilter, UI.Theme;

type
  { Owner-drawn list of the entries that pass the current filter, newest first. }
  TEntryList = class(TCustomListBox)
  private
    procedure DrawEntry(Control: TWinControl; Index: Integer; ARect: TRect;
      State: TOwnerDrawState);
  public
    constructor Create(AOwner: TComponent); override;
    procedure Fill(AStore: TEntryStore; AFilter: TEntryFilter);
    function Selected: TEntry;
    property OnSelectionChange;
  end;

implementation

constructor TEntryList.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Style := lbOwnerDrawFixed;
  ItemHeight := 52;
  BorderStyle := bsNone;
  Color := TTheme.Surface;
  OnDrawItem := @DrawEntry;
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

procedure TEntryList.DrawEntry(Control: TWinControl; Index: Integer; ARect: TRect;
  State: TOwnerDrawState);
var
  Entry: TEntry;
  Title: string;
begin
  Entry := TEntry(Items.Objects[Index]);
  Canvas.Brush.Style := bsSolid;
  if odSelected in State then
    Canvas.Brush.Color := TTheme.Selected
  else
    Canvas.Brush.Color := TTheme.Surface;
  Canvas.FillRect(ARect);
  Canvas.Brush.Color := TTheme.ByName(Entry.Style.Color);
  Canvas.FillRect(ARect.Left, ARect.Top + 4, ARect.Left + 4, ARect.Bottom - 4);
  Canvas.Pen.Color := TTheme.Border;
  Canvas.Line(ARect.Left, ARect.Bottom - 1, ARect.Right, ARect.Bottom - 1);

  Title := Entry.Kind;
  if Entry.Style.Caption <> '' then
    Title := Entry.Style.Caption + '  ·  ' + Title;
  Canvas.Brush.Style := bsClear;
  Canvas.Font.Color := TTheme.Accent;
  Canvas.Font.Style := [fsBold];
  Canvas.TextRect(ARect, ARect.Left + 14, ARect.Top + 7, Title);
  Canvas.Font.Style := [];
  Canvas.Font.Color := TTheme.Muted;
  Canvas.TextOut(ARect.Right - Canvas.TextWidth('00:00:00') - 10, ARect.Top + 7,
    FormatDateTime('hh:nn:ss', Entry.ReceivedAt));
  Canvas.Font.Color := TTheme.Ink;
  if Entry.Style.Collapsed then
    Canvas.Font.Color := TTheme.Muted;
  Canvas.TextRect(ARect, ARect.Left + 14, ARect.Top + 28, Entry.Summary);
end;

end.
