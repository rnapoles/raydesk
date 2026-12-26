unit UI.MainForm;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, StdCtrls, ExtCtrls, Clipbrd,
  LCLType, Menus, Domain.Entry, Domain.EntryStore, Domain.EntryFilter,
  Processing.UiSignals, App.ServerCore, UI.Theme, UI.TabStrip, UI.ColorBar, UI.EntryList,
  UI.DetailPage, UI.TrayController, UI.FlatButton, UI.SearchBox,
  UI.ThinSplitter, UI.EntryViewer, UI.DetailHeader, UI.ThemeSwitch,
  UI.ThemeApplier, UI.ScrollHost, UI.ListScrollTarget, UI.HtmlScrollTarget;

type
  { View only: it renders the store and forwards user actions to it. }
  TMainForm = class(TForm, IUiSignals)
  private
    FCore: TServerCore;
    FStore: TEntryStore;
    FHistoryButton: TFlatButton;
    FOnHistory: TNotifyEvent;
    FFilter: TEntryFilter;
    FTray: TTrayController;
    FTabs: TTabStrip;
    FColors: TColorBar;
    FSearch: TSearchBox;
    FList: TEntryList;
    FViewer: TEntryViewer;
    FHeader: TDetailHeader;
    FStatus: TLabel;
    FArchiveButton, FCopyButton, FContinueButton, FStopButton: TFlatButton;
    FTimer: TTimer;
    FOptions: TPopupMenu;
    FMultipleItem: TMenuItem;
    FOptionsButton: TFlatButton;
    FSeenRevision: Integer;
    FSeenScreen: string;
    function NewPanel(AParent: TWinControl; AAlign: TAlign; ASize: Integer): TPanel;
    procedure ThemeChanged(Sender: TObject);
    procedure BuildSidebar;
    procedure BuildDetail;
    function NewButton(AParent: TWinControl; const ACaption: string;
      AKind: TButtonKind; AHandler: TNotifyEvent): TFlatButton;
    procedure AddDivider(AParent: TWinControl; AAlign: TAlign);
    procedure ShortcutPressed(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure BuildHeader;
    procedure BuildBody;
    procedure RefreshView;
    procedure RefreshTabs;
    procedure ShowSelected;
    procedure TimerTick(Sender: TObject);
    procedure FilterChanged(Sender: TObject);
    procedure TabSelected(Sender: TObject);
    procedure SelectionChanged(Sender: TObject; User: Boolean);
    procedure ArchiveClicked(Sender: TObject);
    procedure CopyClicked(Sender: TObject);
    procedure ClearClicked(Sender: TObject);
    procedure HistoryClicked(Sender: TObject);
    procedure OptionsClicked(Sender: TObject);
    procedure ContinueClicked(Sender: TObject);
    procedure StopClicked(Sender: TObject);
    procedure StateChanged(Sender: TObject);
    procedure CloseRequested(Sender: TObject; var CloseAction: TCloseAction);
    procedure HideDeferred(AData: PtrInt);
  protected
    procedure DoShow; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    { The composition root owns the core. }
    procedure Connect(ACore: TServerCore);
    { Set before Connect to offer the history window. }
    property OnHistory: TNotifyEvent write FOnHistory;
    procedure BindMultipleSetting(AChecked: Boolean; AOnToggle: TNotifyEvent);
    procedure ShowApp;
    procedure HideApp;
    procedure Notify(const AText: string);
    procedure ScreenColor(const AColor: string);
  end;

implementation

const
  ArchiveTab = 'Archive';
  MessagesPerTick = 50;

{ The layout is built in code, so there is no form resource to load. }
constructor TMainForm.Create(AOwner: TComponent);
begin
  inherited CreateNew(AOwner);
  Caption := 'RayDesk';
  SetBounds(0, 0, 1120, 720);
  Position := poScreenCenter;
  Constraints.MinWidth := 780;
  Constraints.MinHeight := 460;
  FFilter := TEntryFilter.Create;
  BuildHeader;
  BuildBody;
  FTray := TTrayController.Create(Self);
  KeyPreview := True;
  OnKeyDown := @ShortcutPressed;
  OnClose := @CloseRequested;
  OnWindowStateChange := @StateChanged;
  FTimer := TTimer.Create(Self);
  FTimer.Enabled := False;
  FTimer.Interval := 100;
  FTimer.OnTimer := @TimerTick;
  ThemeChanged(nil);
  TTheme.Subscribe(@ThemeChanged);
end;

destructor TMainForm.Destroy;
begin
  TTheme.Unsubscribe(@ThemeChanged);
  Application.RemoveAsyncCalls(Self);
  FFilter.Free;
  inherited Destroy;
end;

function TMainForm.NewPanel(AParent: TWinControl; AAlign: TAlign;
  ASize: Integer): TPanel;
begin
  Result := TPanel.Create(Self);
  Result.Parent := AParent;
  Result.BevelOuter := bvNone;
  Result.Width := ASize;
  Result.Height := ASize;
  Result.Align := AAlign;
end;

function TMainForm.NewButton(AParent: TWinControl; const ACaption: string;
  AKind: TButtonKind; AHandler: TNotifyEvent): TFlatButton;
begin
  Result := TFlatButton.Create(Self);
  Result.Left := AParent.ControlCount * 1000; // keeps creation order with alLeft
  Result.Parent := AParent;
  Result.Caption := ACaption;
  Result.Kind := AKind;
  Result.AutoSize := True;
  Result.Align := alLeft;
  Result.BorderSpacing.Left := 8;
  Result.BorderSpacing.Top := 9;
  Result.BorderSpacing.Bottom := 9;
  Result.OnClick := AHandler;
end;

{ A one pixel line separating two regions. }
procedure TMainForm.AddDivider(AParent: TWinControl; AAlign: TAlign);
var
  Line: TShape;
begin
  Line := TShape.Create(Self);
  Line.Height := 1;
  if AAlign = alBottom then
    Line.Top := 0
  else
    Line.Top := 1000;
  Line.Parent := AParent;
  Line.Align := AAlign;
end;

{ Application level: identity, filters, history, options and appearance. }
procedure TMainForm.BuildHeader;
var
  Toolbar: TPanel;
  Brand: TLabel;

  procedure PlaceRight(AControl: TControl; AMargin: Integer);
  begin
    AControl.Left := Toolbar.ControlCount * 1000;
    AControl.Parent := Toolbar;
    AControl.Align := alRight;
    AControl.BorderSpacing.Right := AMargin;
    AControl.BorderSpacing.Top := 15;
    AControl.BorderSpacing.Bottom := 15;
  end;

  function HeaderButton(const ACaption: string; AHandler: TNotifyEvent): TFlatButton;
  begin
    Result := TFlatButton.Create(Self);
    Result.Caption := ACaption;
    Result.Kind := bkGhost;
    Result.AutoSize := True;
    Result.OnClick := AHandler;
    PlaceRight(Result, 4);
  end;

begin
  Toolbar := NewPanel(Self, alTop, 64);
  Toolbar.TabOrder := 0;
  Brand := TLabel.Create(Self);
  Brand.Parent := Toolbar;
  Brand.Caption := 'RayDesk';
  Brand.Tag := 1;
  Brand.Font.Size := 14;
  Brand.Font.Style := [fsBold];
  Brand.Layout := tlCenter;
  Brand.Align := alLeft;
  Brand.BorderSpacing.Left := 18;
  Brand.BorderSpacing.Right := 12;

  FSearch := TSearchBox.Create(Self);
  FSearch.Parent := Toolbar;
  FSearch.Align := alClient;
  FSearch.BorderSpacing.Left := 8;
  FSearch.BorderSpacing.Right := 8;
  FSearch.BorderSpacing.Top := 14;
  FSearch.BorderSpacing.Bottom := 14;
  FSearch.OnChange := @FilterChanged;

  FColors := TColorBar.Create(Self);
  FColors.OnSelect := @FilterChanged;
  PlaceRight(FColors, 8);
  FHistoryButton := HeaderButton('History', @HistoryClicked);
  FOptionsButton := HeaderButton('Options', @OptionsClicked);
  PlaceRight(TThemeSwitch.Create(Self), 12);

  FTabs := TTabStrip.Create(Self);
  FTabs.Top := Toolbar.Height;
  FTabs.Parent := Self;
  FTabs.Align := alTop;
  FTabs.OnSelect := @TabSelected;
  AddDivider(Self, alTop);
end;

procedure TMainForm.BuildSidebar;
var
  Sidebar, Footer: TPanel;
  Splitter: TThinSplitter;
  ClearButton: TFlatButton;
  Host: TScrollHost;
begin
  Sidebar := NewPanel(Self, alLeft, 370);
  Footer := NewPanel(Sidebar, alBottom, 52);
  AddDivider(Sidebar, alBottom);
  ClearButton := NewButton(Footer, 'Clear tab', bkGhost, @ClearClicked);
  ClearButton.Align := alRight;
  ClearButton.BorderSpacing.Right := 8;
  FStatus := TLabel.Create(Self);
  FStatus.Parent := Footer;
  FStatus.Align := alClient;
  FStatus.Layout := tlCenter;
  FStatus.AutoSize := False;
  FStatus.BorderSpacing.Left := 14;
  FList := TEntryList.Create(Self);
  FList.OnSelectionChange := @SelectionChanged;
  Host := TScrollHost.Create(Self);
  Host.Parent := Sidebar;
  Host.Align := alClient;
  Host.BorderSpacing.Top := 6;
  Host.Attach(TListScrollTarget.Create(FList));
  Splitter := TThinSplitter.Create(Self);
  Splitter.Left := Sidebar.Width + 1;
  Splitter.Parent := Self;
  Splitter.Align := alLeft;
  Splitter.Width := 7;
end;

{ Everything that acts on the selected entry sits with that entry. }
procedure TMainForm.BuildDetail;
var
  Detail, Actions: TPanel;
  Host: TScrollHost;
begin
  Detail := NewPanel(Self, alClient, 400);
  FHeader := TDetailHeader.Create(Self);
  FHeader.Parent := Detail;
  FHeader.Align := alTop;
  Actions := NewPanel(Detail, alTop, 52);
  Actions.Top := FHeader.Height;
  FCopyButton := NewButton(Actions, 'Copy text', bkSecondary, @CopyClicked);
  FArchiveButton := NewButton(Actions, 'Archive', bkSecondary, @ArchiveClicked);
  FContinueButton := NewButton(Actions, 'Continue', bkPrimary, @ContinueClicked);
  FStopButton := NewButton(Actions, 'Stop script', bkDanger, @StopClicked);
  AddDivider(Detail, alTop);
  FViewer := TEntryViewer.Create(Self);
  FViewer.BorderStyle := bsNone;
  Host := TScrollHost.Create(Self);
  Host.Parent := Detail;
  Host.Align := alClient;
  Host.BorderSpacing.Left := 8;
  Host.Attach(THtmlScrollTarget.Create(FViewer));
end;

procedure TMainForm.BuildBody;
begin
  FOptions := TPopupMenu.Create(Self);
  FMultipleItem := TMenuItem.Create(FOptions);
  FMultipleItem.Caption := 'Allow multiple instances';
  FMultipleItem.AutoCheck := True;
  FOptions.Items.Add(FMultipleItem);
  BuildSidebar;
  BuildDetail;
end;

procedure TMainForm.ThemeChanged(Sender: TObject);
var
  Scroll: Integer;
begin
  Color := TTheme.Colors.Surface;
  TThemeApplier.Apply(Self);
  { The page is rebuilt once, when the colours have settled. }
  if (FStore = nil) or TTheme.Animating then
    Exit;
  Scroll := FViewer.VScrollPos;
  ShowSelected;
  FViewer.VScrollPos := Scroll;
end;

{ Focus starts on the list, so the search placeholder stays readable. }
procedure TMainForm.DoShow;
begin
  inherited DoShow;
  if FList.CanFocus then
    FList.SetFocus;
end;

procedure TMainForm.ShortcutPressed(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if Shift * [ssCtrl, ssMeta] = [] then
    Exit;
  case Key of
    VK_F: FSearch.Activate;
    VK_T: TTheme.Toggle;
  else
    Exit;
  end;
  Key := 0;
end;

procedure TMainForm.Connect(ACore: TServerCore);
begin
  FCore := ACore;
  FStore := ACore.Store;
  FHistoryButton.Visible := Assigned(FOnHistory);
  FSeenRevision := -1;
  FTimer.Enabled := True;
  RefreshView;
end;

procedure TMainForm.TimerTick(Sender: TObject);
var
  Status: string;
  Problem: Boolean;
begin
  FCore.Pump(MessagesPerTick);
  if FStore.Revision <> FSeenRevision then
    RefreshView;
  Problem := True;
  if FCore.Failure <> '' then
    Status := Format('●  Server error on port %d: %s', [FCore.Settings.Port, FCore.Failure])
  else if FCore.StorageFailure <> '' then
    Status := '●  History not saved: ' + FCore.StorageFailure
  else
  begin
    Problem := False;
    Status := Format('●  Port %d  |  %d entries', [FCore.Settings.Port, FStore.Count]);
  end;
  if Problem then
    FStatus.Font.Color := TTheme.Colors.Danger
  else
    FStatus.Font.Color := TTheme.Colors.Muted;
  if FStatus.Caption <> Status then
    FStatus.Caption := Status;
end;

procedure TMainForm.HistoryClicked(Sender: TObject);
begin
  if not Assigned(FOnHistory) then
    Exit;
  FOnHistory(Self);
  RefreshView;
end;

procedure TMainForm.OptionsClicked(Sender: TObject);
var
  Origin: TPoint;
begin
  Origin := FOptionsButton.ClientToScreen(Point(0, 0));
  FOptions.PopUp(Origin.X, Origin.Y);
end;

procedure TMainForm.BindMultipleSetting(AChecked: Boolean; AOnToggle: TNotifyEvent);
begin
  FMultipleItem.Checked := AChecked;
  FMultipleItem.OnClick := AOnToggle;
end;

procedure TMainForm.RefreshTabs;
var
  Names: TStringList;
  Selected: Integer;
begin
  Names := TStringList.Create;
  try
    Names.Assign(FStore.Screens);
    Names.Add(ArchiveTab);
    if FFilter.ShowArchive then
      Selected := Names.Count - 1
    else
      Selected := FStore.Screens.IndexOf(FFilter.Screen);
    FTabs.SetTabs(Names, Selected);
  finally
    Names.Free;
  end;
end;

procedure TMainForm.RefreshView;
begin
  { Follow the client to a new screen, and leave screens that were cleared. }
  if (FStore.Screens.IndexOf(FFilter.Screen) < 0) or
    (FStore.CurrentScreen <> FSeenScreen) then
    FFilter.Screen := FStore.CurrentScreen;
  FSeenScreen := FStore.CurrentScreen;
  FSeenRevision := FStore.Revision;
  RefreshTabs;
  FList.Fill(FStore, FFilter);
  ShowSelected;
end;

procedure TMainForm.ShowSelected;
var
  Entry: TEntry;
  Html: string;
begin
  Entry := FList.Selected;
  Html := TDetailPage.Build(Entry, (FFilter.Text <> '') or (FFilter.Color <> ''));
  FHeader.Describe(Entry);
  if Entry <> nil then
    FViewer.Present(Html, Entry.SourceFile)
  else
    FViewer.Present(Html);
  FArchiveButton.Enabled := Entry <> nil;
  FCopyButton.Enabled := Entry <> nil;
  if (Entry <> nil) and Entry.Archived then
    FArchiveButton.Caption := 'Restore'
  else
    FArchiveButton.Caption := 'Archive';
  FContinueButton.Visible := (Entry <> nil) and (Entry.LockName <> '');
  FStopButton.Visible := FContinueButton.Visible;
end;

procedure TMainForm.FilterChanged(Sender: TObject);
begin
  FFilter.Text := FSearch.Text;
  FFilter.Color := FColors.Selected;
  RefreshView;
end;

procedure TMainForm.TabSelected(Sender: TObject);
begin
  FFilter.ShowArchive := FTabs.Active >= FStore.Screens.Count;
  if not FFilter.ShowArchive then
    FFilter.Screen := FStore.Screens[FTabs.Active];
  RefreshView;
end;

procedure TMainForm.SelectionChanged(Sender: TObject; User: Boolean);
begin
  if User then
    ShowSelected;
end;

procedure TMainForm.ArchiveClicked(Sender: TObject);
begin
  if FList.Selected = nil then
    Exit;
  FStore.ToggleArchived(FList.Selected);
  RefreshView;
end;

procedure TMainForm.CopyClicked(Sender: TObject);
begin
  if FList.Selected <> nil then
    Clipboard.AsText := FList.Selected.SearchText;
end;

procedure TMainForm.ClearClicked(Sender: TObject);
begin
  if FFilter.ShowArchive then
    FStore.ClearArchive
  else
    FStore.ClearScreen(FFilter.Screen);
  RefreshView;
end;

procedure TMainForm.ContinueClicked(Sender: TObject);
begin
  if FList.Selected <> nil then
    FStore.ReleaseLock(FList.Selected, False);
  RefreshView;
end;

procedure TMainForm.StopClicked(Sender: TObject);
begin
  if FList.Selected <> nil then
    FStore.ReleaseLock(FList.Selected, True);
  RefreshView;
end;

procedure TMainForm.StateChanged(Sender: TObject);
begin
  { Hiding inside the state change confuses some window managers, so defer it. }
  if WindowState = wsMinimized then
    Application.QueueAsyncCall(@HideDeferred, 0);
end;

procedure TMainForm.HideDeferred(AData: PtrInt);
begin
  FTray.HideToTray;
end;

procedure TMainForm.CloseRequested(Sender: TObject; var CloseAction: TCloseAction);
begin
  if (not FTray.Quitting) and FTray.HideToTray then
    CloseAction := caNone
  else
  begin
    FTimer.Enabled := False;
    CloseAction := caHide;
    Application.Terminate;
  end;
end;

procedure TMainForm.ShowApp;
begin
  FTray.Restore;
end;

procedure TMainForm.HideApp;
begin
  FTray.HideToTray;
end;

procedure TMainForm.Notify(const AText: string);
begin
  FTray.Balloon(AText);
end;

procedure TMainForm.ScreenColor(const AColor: string);
begin
  FTabs.UnderlineName := AColor;
end;

end.
