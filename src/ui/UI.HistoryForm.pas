unit UI.HistoryForm;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, DateUtils, Contnrs, Forms, Controls, Graphics, StdCtrls,
  ExtCtrls, ComCtrls, Dialogs, Domain.Entry, Domain.EntryStore,
  Domain.EntryQuery, Domain.EntryHistory, UI.Theme, UI.ColorBar, UI.SearchBox,
  UI.FlatButton, UI.DetailPage, UI.EntryViewer;

type
  { Browses, filters and deletes the stored entries. }
  THistoryForm = class(TForm)
  private
    FHistory: IEntryHistory;
    FStore: TEntryStore;
    FFound: TFPObjectList;
    FSearch: TSearchBox;
    FColors: TColorBar;
    FKind, FProject, FPeriod: TComboBox;
    FList: TListView;
    FViewer: TEntryViewer;
    FCount: TLabel;
    procedure BuildFilters;
    procedure BuildContent;
    function NewCombo(AParent: TWinControl): TComboBox;
    procedure AddButton(AParent: TWinControl; const ACaption: string;
      AKind: TButtonKind; AHandler: TNotifyEvent);
    procedure FillChoices(ACombo: TComboBox; const AFirst: string;
      const AValues: TStringArray);
    function CurrentQuery: TEntryQuery;
    procedure Reload;
    procedure DeleteMatching(AQuery: TEntryQuery);
    procedure FilterChanged(Sender: TObject);
    procedure RowSelected(Sender: TObject; AItem: TListItem; ASelected: Boolean);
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
  Color := TTheme.Surface;
  BuildFilters;
  BuildContent;
  FillChoices(FKind, 'All types', FHistory.Kinds);
  FillChoices(FProject, 'All projects', FHistory.Projects);
  for Period in Periods do
    FPeriod.Items.Add(Period);
  FPeriod.ItemIndex := 0;
  Reload;
end;

destructor THistoryForm.Destroy;
begin
  FFound.Free;
  inherited Destroy;
end;

function THistoryForm.NewCombo(AParent: TWinControl): TComboBox;
begin
  Result := TComboBox.Create(Self);
  Result.Left := AParent.ControlCount * 1000;
  Result.Parent := AParent;
  Result.Style := csDropDownList;
  Result.Width := 160;
  Result.Align := alLeft;
  Result.BorderSpacing.Around := 8;
  Result.OnChange := @FilterChanged;
end;

procedure THistoryForm.BuildFilters;
var
  Top_, Choices: TPanel;
begin
  Top_ := TPanel.Create(Self);
  Top_.Parent := Self;
  Top_.BevelOuter := bvNone;
  Top_.Height := 56;
  Top_.Align := alTop;
  FColors := TColorBar.Create(Self);
  FColors.Parent := Top_;
  FColors.Align := alRight;
  FColors.OnSelect := @FilterChanged;
  FSearch := TSearchBox.Create(Self);
  FSearch.Parent := Top_;
  FSearch.Align := alClient;
  FSearch.BorderSpacing.Around := 10;
  FSearch.OnChange := @FilterChanged;

  Choices := TPanel.Create(Self);
  Choices.Top := Top_.Height;
  Choices.Parent := Self;
  Choices.BevelOuter := bvNone;
  Choices.Height := 48;
  Choices.Align := alTop;
  FKind := NewCombo(Choices);
  FProject := NewCombo(Choices);
  FPeriod := NewCombo(Choices);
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
  Splitter: TSplitter;

  procedure Column(const ACaption: string; AWidth: Integer);
  var
    Item: TListColumn;
  begin
    Item := FList.Columns.Add;
    Item.Caption := ACaption;
    Item.Width := AWidth;
  end;

begin
  Actions := TPanel.Create(Self);
  Actions.Parent := Self;
  Actions.BevelOuter := bvNone;
  Actions.Height := 54;
  Actions.Align := alBottom;
  FCount := TLabel.Create(Self);
  FCount.Parent := Actions;
  FCount.Align := alRight;
  FCount.Layout := tlCenter;
  FCount.BorderSpacing.Right := 14;
  AddButton(Actions, 'Delete selected', bkDanger, @DeleteSelectedClicked);
  AddButton(Actions, 'Delete all matching', bkDanger, @DeleteFilteredClicked);
  AddButton(Actions, 'Refresh', bkSecondary, @RefreshClicked);

  FList := TListView.Create(Self);
  FList.Top := 110;
  FList.Parent := Self;
  FList.Height := 260;
  FList.Align := alTop;
  FList.ViewStyle := vsReport;
  FList.ReadOnly := True;
  FList.RowSelect := True;
  FList.MultiSelect := True;
  Column('Received', 150);
  Column('Type', 100);
  Column('Label', 100);
  Column('Screen', 90);
  Column('Summary', 470);
  FList.OnSelectItem := @RowSelected;

  Splitter := TSplitter.Create(Self);
  Splitter.Top := FList.Top + FList.Height + 1;
  Splitter.Parent := Self;
  Splitter.Align := alTop;

  FViewer := TEntryViewer.Create(Self);
  FViewer.Parent := Self;
  FViewer.Align := alClient;
end;

procedure THistoryForm.FillChoices(ACombo: TComboBox; const AFirst: string;
  const AValues: TStringArray);
var
  Value: string;
begin
  ACombo.Items.Add(AFirst);
  for Value in AValues do
    ACombo.Items.Add(Value);
  ACombo.ItemIndex := 0;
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
  Entry: TEntry;
  Item: TListItem;
  I, Total: Integer;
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
  FList.Items.BeginUpdate;
  try
    FList.Items.Clear;
    for I := 0 to FFound.Count - 1 do
    begin
      Entry := TEntry(FFound[I]);
      Item := FList.Items.Add;
      Item.Caption := FormatDateTime('yyyy-mm-dd hh:nn:ss', Entry.ReceivedAt);
      Item.SubItems.Add(Entry.Kind);
      Item.SubItems.Add(Entry.Style.Caption);
      Item.SubItems.Add(Entry.Screen);
      Item.SubItems.Add(Entry.Summary);
      Item.Data := Entry;
    end;
  finally
    FList.Items.EndUpdate;
  end;
  FCount.Caption := Format('%d of %d matching shown', [FFound.Count, Total]);
  FViewer.Present('<html><body></body></html>');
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

procedure THistoryForm.RowSelected(Sender: TObject; AItem: TListItem;
  ASelected: Boolean);
begin
  if ASelected and (AItem <> nil) then
    FViewer.Present(TDetailPage.Build(TEntry(AItem.Data), False),
      TEntry(AItem.Data).SourceFile);
end;

procedure THistoryForm.DeleteSelectedClicked(Sender: TObject);
var
  Query: TEntryQuery;
  I: Integer;
begin
  Query := TEntryQuery.Create;
  try
    for I := 0 to FList.Items.Count - 1 do
      if FList.Items[I].Selected then
        Query.AddId(TEntry(FList.Items[I].Data).Id);
    if Query.HasCriteria then
      DeleteMatching(Query);
  finally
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
