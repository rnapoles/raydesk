unit UI.MainForm;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, StdCtrls, ExtCtrls, Clipbrd,
  IpHtml, Domain.Entry, Domain.EntryStore, Domain.EntryFilter,
  Processing.RequestProcessor, Processing.UiSignals, Server.MessageQueue,
  Server.ServerThread, UI.Theme, UI.TabStrip, UI.ColorBar, UI.EntryList,
  UI.DetailPage, UI.TrayController;

type
  { View only: it renders the store and forwards user actions to it. }
  TMainForm = class(TForm, IUiSignals)
  private
    FStore: TEntryStore;
    FQueue: TMessageQueue;
    FProcessor: TRequestProcessor;
    FServer: TServerThread;
    FFilter: TEntryFilter;
    FTray: TTrayController;
    FTabs: TTabStrip;
    FColors: TColorBar;
    FSearch: TEdit;
    FList: TEntryList;
    FViewer: TIpHtmlPanel;
    FStatus: TLabel;
    FArchiveButton, FContinueButton, FStopButton: TButton;
    FTimer: TTimer;
    FSeenRevision: Integer;
    FSeenScreen: string;
    FShownHtml: string;
    FPort: Word;
    function NewPanel(AParent: TWinControl; AAlign: TAlign; ASize: Integer): TPanel;
    function NewButton(AParent: TWinControl; const ACaption: string;
      AHandler: TNotifyEvent): TButton;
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
    procedure ContinueClicked(Sender: TObject);
    procedure StopClicked(Sender: TObject);
    procedure StateChanged(Sender: TObject);
    procedure CloseRequested(Sender: TObject; var CloseAction: TCloseAction);
    procedure HideDeferred(AData: PtrInt);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    { The form keeps references; the composition root owns these objects. }
    procedure Connect(AStore: TEntryStore; AQueue: TMessageQueue;
      AProcessor: TRequestProcessor; AServer: TServerThread; APort: Word);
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
  SetBounds(0, 0, 1060, 680);
  Position := poScreenCenter;
  Color := TTheme.Background;
  Constraints.MinWidth := 720;
  Constraints.MinHeight := 420;
  FFilter := TEntryFilter.Create;
  BuildHeader;
  BuildBody;
  FTray := TTrayController.Create(Self);
  OnClose := @CloseRequested;
  OnWindowStateChange := @StateChanged;
  FTimer := TTimer.Create(Self);
  FTimer.Enabled := False;
  FTimer.Interval := 100;
  FTimer.OnTimer := @TimerTick;
end;

destructor TMainForm.Destroy;
begin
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
  Result.Color := TTheme.Surface;
  Result.Width := ASize;
  Result.Height := ASize;
  Result.Align := AAlign;
end;

function TMainForm.NewButton(AParent: TWinControl; const ACaption: string;
  AHandler: TNotifyEvent): TButton;
begin
  Result := TButton.Create(Self);
  Result.Parent := AParent;
  Result.Caption := ACaption;
  Result.AutoSize := True;
  Result.Left := AParent.ControlCount * 1000; // keeps creation order with alLeft
  Result.Align := alLeft;
  Result.BorderSpacing.Around := 6;
  Result.OnClick := AHandler;
end;

procedure TMainForm.BuildHeader;
var
  Toolbar: TPanel;
begin
  Toolbar := NewPanel(Self, alTop, 46);
  FColors := TColorBar.Create(Self);
  FColors.Parent := Toolbar;
  FColors.Align := alRight;
  FColors.OnSelect := @FilterChanged;
  FSearch := TEdit.Create(Self);
  FSearch.Parent := Toolbar;
  FSearch.Align := alClient;
  FSearch.BorderSpacing.Around := 8;
  FSearch.TextHint := 'Search label, type, file or content';
  FSearch.OnChange := @FilterChanged;

  FTabs := TTabStrip.Create(Self);
  FTabs.Parent := Self;
  FTabs.Top := Toolbar.Height;
  FTabs.Align := alTop;
  FTabs.OnSelect := @TabSelected;
end;

procedure TMainForm.BuildBody;
var
  Actions, Sidebar: TPanel;
  Splitter: TSplitter;
begin
  Actions := NewPanel(Self, alBottom, 44);
  FStatus := TLabel.Create(Self);
  FStatus.Parent := Actions;
  FStatus.Align := alRight;
  FStatus.Layout := tlCenter;
  FStatus.BorderSpacing.Right := 12;
  FStatus.Font.Color := TTheme.Muted;

  FArchiveButton := NewButton(Actions, 'Archive', @ArchiveClicked);
  NewButton(Actions, 'Copy text', @CopyClicked);
  NewButton(Actions, 'Clear tab', @ClearClicked);
  FContinueButton := NewButton(Actions, 'Continue', @ContinueClicked);
  FStopButton := NewButton(Actions, 'Stop script', @StopClicked);

  Sidebar := NewPanel(Self, alLeft, 390);
  FList := TEntryList.Create(Self);
  FList.Parent := Sidebar;
  FList.Align := alClient;
  FList.OnSelectionChange := @SelectionChanged;
  Splitter := TSplitter.Create(Self);
  Splitter.Parent := Self;
  Splitter.Left := Sidebar.Width + 1;
  Splitter.Align := alLeft;

  FViewer := TIpHtmlPanel.Create(Self);
  FViewer.Parent := Self;
  FViewer.Align := alClient;
end;

procedure TMainForm.Connect(AStore: TEntryStore; AQueue: TMessageQueue;
  AProcessor: TRequestProcessor; AServer: TServerThread; APort: Word);
begin
  FStore := AStore;
  FQueue := AQueue;
  FProcessor := AProcessor;
  FServer := AServer;
  FPort := APort;
  FSeenRevision := -1;
  FTimer.Enabled := True;
  RefreshView;
end;

procedure TMainForm.TimerTick(Sender: TObject);
var
  Body, Status: string;
  Handled: Integer;
begin
  Handled := 0;
  while (Handled < MessagesPerTick) and FQueue.TryPop(Body) do
  begin
    try
      FProcessor.Process(Body);
    except
      on Exception do ; // an unreadable request is dropped
    end;
    Inc(Handled);
  end;
  if FStore.Revision <> FSeenRevision then
    RefreshView;
  if FServer.Failure <> '' then
    Status := Format('Server error on port %d: %s', [FPort, FServer.Failure])
  else
    Status := Format('Listening on port %d   |   %d entries', [FPort, FStore.Count]);
  if FStatus.Caption <> Status then
    FStatus.Caption := Status;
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
  Html := TDetailPage.Build(Entry);
  { Reloading only on change keeps the scroll position while data arrives. }
  if Html <> FShownHtml then
  begin
    FShownHtml := Html;
    FViewer.SetHtmlFromStr(Html);
  end;
  FArchiveButton.Enabled := Entry <> nil;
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
  if AColor = '' then
    FTabs.Underline := TTheme.Accent
  else
    FTabs.Underline := TTheme.ByName(AColor);
end;

end.
