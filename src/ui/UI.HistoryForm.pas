unit UI.HistoryForm;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, DateUtils, Contnrs, Forms, Controls, Graphics, StdCtrls,
  ExtCtrls, Dialogs, LCLType, Domain.Entry, Domain.EntryStore,
  Domain.EntryQuery, Domain.EntryHistory, UI.Theme, UI.ColorBar, UI.SearchBox,
  UI.FlatButton, UI.DetailPage, UI.EntryViewer,
  UI.ChoiceBox, UI.EntryTable, UI.ThinSplitter, UI.ThemeApplier,
  UI.ScrollHost, UI.GridScrollTarget, UI.HtmlScrollTarget;

type
  { Browses, filters and deletes the stored entries. }
  THistoryForm = class(TForm)
  private
    FHistory: IEntryHistory;
    FStore: TEntryStore;
    FFound: TFPObjectList;
    FSearch: TSearchBox;
    FColors: TColorBar;
    FKind, FProject, FPeriod: TChoiceBox;
    FList: TEntryTable;
    FViewer: TEntryViewer;
    FCount: TLabel;
    procedure BuildFilters;
    procedure BuildContent;
    function NewChoice(AParent: TWinControl): TChoiceBox;
    function NewPanel(AAlign: TAlign; AHeight: Integer): TPanel;
    procedure ThemeChanged(Sender: TObject);
    procedure ShortcutPressed(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure AddButton(AParent: TWinControl; const ACaption: string;
      AKind: TButtonKind; AHandler: TNotifyEvent);
    procedure FillChoices(AChoice: TChoiceBox; const AFirst: string;
      const AValues: TStringArray);
    function CurrentQuery: TEntryQuery;
    procedure Reload;
    procedure DeleteMatching(AQuery: TEntryQuery);
    procedure FilterChanged(Sender: TObject);
    procedure RowSelected(Sender: TObject);
    procedure DeleteSelectedClicked(Sender: TObject);
    procedure DeleteFilteredClicked(Sender: TObject);
    procedure RefreshClicked(Sender: TObject);
  public
    constructor CreateFor(AOwner: TComponent; const AHistory: IEntryHistory;
      AStore: TEntryStore);
    destructor Destroy; override;
  end;

implementation

const
  PageSize = 500;
  Periods: array[0..5] of string = ('Any time', 'Today', 'Last 7 days',
    'Older than 1 day', 'Older than 7 days', 'Older than 30 days');

constructor THistoryForm.CreateFor(AOwner: TComponent;
  const AHistory: IEntryHistory; AStore: TEntryStore);
var
  Period: string;
begin
  inherited CreateNew(AOwner);
  FHistory := AHistory;
  FStore := AStore;
  Caption := 'RayDesk history';
  SetBounds(0, 0, 940, 640);
  Position := poOwnerFormCenter;
  Color := TTheme.Colors.Surface;
  Constraints.MinWidth := 660;
  Constraints.MinHeight := 440;
  KeyPreview := True;
  OnKeyDown := @ShortcutPressed;
  BuildFilters;
  BuildContent;
  FillChoices(FKind, 'All types', FHistory.Kinds);
  FillChoices(FProject, 'All projects', FHistory.Projects);
  for Period in Periods do
    FPeriod.Items.Add(Period);
  FPeriod.ItemIndex := 0;
  Reload;
  TThemeApplier.Apply(Self);
  TTheme.Subscribe(@ThemeChanged);
end;

destructor THistoryForm.Destroy;
begin
  TTheme.Unsubscribe(@ThemeChanged);
  FFound.Free;
  inherited Destroy;
end;

function THistoryForm.NewChoice(AParent: TWinControl): TChoiceBox;
begin
  Result := TChoiceBox.Create(Self);
  Result.Left := AParent.ControlCount * 1000;
  Result.Parent := AParent;
  Result.Align := alLeft;
  Result.BorderSpacing.Left := 12;
  Result.BorderSpacing.Top := 4;
  Result.BorderSpacing.Bottom := 12;
  Result.OnChange := @FilterChanged;
end;

function THistoryForm.NewPanel(AAlign: TAlign; AHeight: Integer): TPanel;
begin
  Result := TPanel.Create(Self);
  Result.BevelOuter := bvNone;
  Result.Height := AHeight;
  if AAlign = alBottom then
    Result.Top := ClientHeight
  else
    Result.Top := ControlCount * 100;
  Result.Parent := Self;
  Result.Align := AAlign;
end;

procedure THistoryForm.BuildFilters;
var
  Top_, Choices: TPanel;
begin
  Top_ := NewPanel(alTop, 60);
  FColors := TColorBar.Create(Self);
  FColors.Parent := Top_;
  FColors.Align := alRight;
  FColors.BorderSpacing.Right := 12;
  FColors.OnSelect := @FilterChanged;
  FSearch := TSearchBox.Create(Self);
  FSearch.Parent := Top_;
  FSearch.Align := alClient;
  FSearch.BorderSpacing.Around := 12;
  FSearch.OnChange := @FilterChanged;
  Top_.TabOrder := 0;

  Choices := NewPanel(alTop, 52);
  FKind := NewChoice(Choices);
  FProject := NewChoice(Choices);
  FPeriod := NewChoice(Choices);
end;

procedure THistoryForm.AddButton(AParent: TWinControl; const ACaption: string;
  AKind: TButtonKind; AHandler: TNotifyEvent);
var
  Button: TFlatButton;
begin
  Button := TFlatButton.Create(Self);
  Button.Left := AParent.ControlCount * 1000;
  Button.Parent := AParent;
  Button.Caption := ACaption;
  Button.Kind := AKind;
  Button.AutoSize := True;
  Button.Align := alLeft;
  Button.BorderSpacing.Left := 10;
  Button.BorderSpacing.Top := 10;
  Button.BorderSpacing.Bottom := 10;
  Button.OnClick := AHandler;
end;

procedure THistoryForm.BuildContent;
var
  Actions: TPanel;
  Splitter: TThinSplitter;
  ListHost, ViewHost: TScrollHost;
begin
  Actions := NewPanel(alBottom, 56);
  FCount := TLabel.Create(Self);
  FCount.Parent := Actions;
  FCount.Align := alRight;
  FCount.Layout := tlCenter;
  FCount.BorderSpacing.Right := 16;
  AddButton(Actions, 'Delete selected', bkDanger, @DeleteSelectedClicked);
  AddButton(Actions, 'Delete all matching', bkDanger, @DeleteFilteredClicked);
  AddButton(Actions, 'Refresh', bkSecondary, @RefreshClicked);

  FList := TEntryTable.Create(Self);
  FList.OnPick := @RowSelected;
  ListHost := TScrollHost.Create(Self);
  ListHost.Top := 200;
  ListHost.Height := 260;
  ListHost.Parent := Self;
  ListHost.Align := alTop;
  ListHost.Attach(TGridScrollTarget.Create(FList));

  Splitter := TThinSplitter.Create(Self);
  Splitter.Top := ListHost.Top + ListHost.Height + 1;
  Splitter.Parent := Self;
  Splitter.Align := alTop;
  Splitter.Height := 7;

  FViewer := TEntryViewer.Create(Self);
  FViewer.BorderStyle := bsNone;
  ViewHost := TScrollHost.Create(Self);
  ViewHost.Parent := Self;
  ViewHost.Align := alClient;
  ViewHost.Attach(THtmlScrollTarget.Create(FViewer));
end;

procedure THistoryForm.FillChoices(AChoice: TChoiceBox; const AFirst: string;
  const AValues: TStringArray);
var
  Value: string;
begin
  AChoice.Items.Add(AFirst);
  for Value in AValues do
    AChoice.Items.Add(Value);
  AChoice.ItemIndex := 0;
end;

{ The caller frees the result. }
function THistoryForm.CurrentQuery: TEntryQuery;
begin
  Result := TEntryQuery.Create;
  Result.Text := FSearch.Text;
  Result.Color := FColors.Selected;
  if FKind.ItemIndex > 0 then
    Result.Kind := FKind.Text;
  if FProject.ItemIndex > 0 then
    Result.Project := FProject.Text;
  case FPeriod.ItemIndex of
    1: Result.Since := Date;
    2: Result.Since := IncDay(Now, -7);
    3: Result.Before := IncDay(Now, -1);
    4: Result.Before := IncDay(Now, -7);
    5: Result.Before := IncDay(Now, -30);
  end;
end;

procedure THistoryForm.Reload;
var
  Query: TEntryQuery;
  Total: Integer;
begin
  Query := CurrentQuery;
  try
    Total := FHistory.Count(Query);
    Query.Limit := PageSize;
    FreeAndNil(FFound);
    FFound := FHistory.Find(Query);
  finally
    Query.Free;
  end;
  FList.Show_(FFound);
  FCount.Caption := Format('%d of %d matching shown', [FFound.Count, Total]);
  RowSelected(nil);
end;

procedure THistoryForm.DeleteMatching(AQuery: TEntryQuery);
var
  Found: TFPObjectList;
  Ids: array of Int64;
  I, Total: Integer;
begin
  Total := FHistory.Count(AQuery);
  if (Total = 0) or (MessageDlg('Delete entries',
    Format('Permanently delete the matching entries (%d)?', [Total]), mtConfirmation,
    [mbYes, mbNo], 0) <> mrYes) then
    Exit;
  { Remember the ids so the live view drops the same entries. }
  Found := FHistory.Find(AQuery);
  try
    Ids := nil;
    SetLength(Ids, Found.Count);
    for I := 0 to Found.Count - 1 do
      Ids[I] := TEntry(Found[I]).Id;
  finally
    Found.Free;
  end;
  FHistory.Delete(AQuery);
  FStore.Forget(Ids);
  Reload;
end;

procedure THistoryForm.FilterChanged(Sender: TObject);
begin
  Reload;
end;

procedure THistoryForm.RowSelected(Sender: TObject);
var
  Entry: TEntry;
begin
  Entry := FList.CurrentEntry;
  if Entry <> nil then
    FViewer.Present(TDetailPage.Build(Entry, False), Entry.SourceFile)
  else
    FViewer.Present(TDetailPage.Build(nil, True));
end;

procedure THistoryForm.ThemeChanged(Sender: TObject);
begin
  Color := TTheme.Colors.Surface;
  TThemeApplier.Apply(Self);
  if not TTheme.Animating then
    RowSelected(nil);
end;

procedure THistoryForm.ShortcutPressed(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if (Key = VK_F) and (Shift * [ssCtrl, ssMeta] <> []) then
    FSearch.Activate
  else if (Key = VK_T) and (Shift * [ssCtrl, ssMeta] <> []) then
    TTheme.Toggle
  else if (Key = VK_ESCAPE) and not (ActiveControl is TEdit) then
    Close
  else
    Exit;
  Key := 0;
end;

procedure THistoryForm.DeleteSelectedClicked(Sender: TObject);
var
  Query: TEntryQuery;
  Picked: TFPList;
  I: Integer;
begin
  Query := TEntryQuery.Create;
  Picked := FList.SelectedEntries;
  try
    for I := 0 to Picked.Count - 1 do
      Query.AddId(TEntry(Picked[I]).Id);
    if Query.HasCriteria then
      DeleteMatching(Query);
  finally
    Picked.Free;
    Query.Free;
  end;
end;

procedure THistoryForm.DeleteFilteredClicked(Sender: TObject);
var
  Query: TEntryQuery;
begin
  Query := CurrentQuery;
  try
    DeleteMatching(Query);
  finally
    Query.Free;
  end;
end;

procedure THistoryForm.RefreshClicked(Sender: TObject);
begin
  Reload;
end;

end.
