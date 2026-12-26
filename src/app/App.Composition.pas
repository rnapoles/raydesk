unit App.Composition;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Classes, Contnrs, Menus, fpjson, App.Settings, App.ServerCore,
  Instance.SingleInstance, Formatting.Html,
  Domain.Entry, Domain.EntryQuery, UI.MainForm, UI.HistoryForm, UI.Theme;

type
  { Composition root of the desktop application. }
  TApplicationComposition = class
  private
    FSettings: TAppSettings;
    FCore: TServerCore;
    FForm: TMainForm;
    FInstance: ISingleInstance;
    procedure ShowRequested(Sender: TObject);
    procedure MessageReceived(const AMessage: string);
    procedure PostMessageEntry(const AMessage: string);
    procedure MultipleToggled(Sender: TObject);
    procedure RestoreArchive;
    procedure ThemeChanged(Sender: TObject);
    procedure HistoryRequested(Sender: TObject);
  public
    { The settings stay owned by the caller. }
    constructor Create(ASettings: TAppSettings; const AInstance: ISingleInstance);
    destructor Destroy; override;
    { AStartMessage is shown when this copy was launched with --message. }
    procedure Attach(AForm: TMainForm; const AStartMessage: string);
  end;

implementation

constructor TApplicationComposition.Create(ASettings: TAppSettings;
  const AInstance: ISingleInstance);
begin
  inherited Create;
  FInstance := AInstance;
  FSettings := ASettings;
  FCore := TServerCore.Create(FSettings);
end;

destructor TApplicationComposition.Destroy;
begin
  TTheme.Unsubscribe(@ThemeChanged);
  FCore.Free;
  inherited Destroy;
end;

{ Remembers the choice; a read-only configuration only loses the preference. }
procedure TApplicationComposition.ThemeChanged(Sender: TObject);
begin
  if TTheme.IsDark = FSettings.DarkMode then
    Exit;
  try
    FSettings.SaveDarkMode(TTheme.IsDark);
  except
    on E: Exception do
    begin
      FSettings.DarkMode := TTheme.IsDark;
      FForm.Notify('Theme not saved: ' + E.Message);
    end;
  end;
end;

procedure TApplicationComposition.RestoreArchive;
var
  Query: TEntryQuery;
  Found: TFPObjectList;
  I: Integer;
begin
  if FCore.History = nil then
    Exit;
  Query := TEntryQuery.Create;
  try
    Query.ArchivedOnly := True;
    Query.Limit := 1000;
    try
      Found := FCore.History.Find(Query);
    except
      on Exception do
        Exit;
    end;
    try
      Found.OwnsObjects := False; // the store takes the entries over
      for I := Found.Count - 1 downto 0 do
        FCore.Store.Restore(TEntry(Found[I]));
    finally
      Found.Free;
    end;
  finally
    Query.Free;
  end;
end;

procedure TApplicationComposition.HistoryRequested(Sender: TObject);
var
  History: THistoryForm;
begin
  History := THistoryForm.CreateFor(FForm, FCore.History, FCore.Store);
  try
    History.ShowModal;
  finally
    History.Free;
  end;
end;

procedure TApplicationComposition.ShowRequested(Sender: TObject);
begin
  FForm.ShowApp;
end;

procedure TApplicationComposition.PostMessageEntry(const AMessage: string);
var
  Request: TJSONObject;
  Id: TGUID;
  Html: string;
begin
  CreateGUID(Id);
  Html := StringReplace(THtml.Escape(AMessage), #10, '<br>', [rfReplaceAll]);
  Request := TJSONObject.Create(['uuid', GUIDToString(Id), 'payloads',
    TJSONArray.Create([TJSONObject.Create(['type', 'custom', 'content',
    TJSONObject.Create(['label', 'Message', 'content', Html])])])]);
  try
    FCore.Post(Request.AsJSON);
  finally
    Request.Free;
  end;
end;

procedure TApplicationComposition.MessageReceived(const AMessage: string);
begin
  PostMessageEntry(AMessage);
  FForm.ShowApp;
end;

procedure TApplicationComposition.MultipleToggled(Sender: TObject);
var
  Item: TMenuItem;
begin
  Item := Sender as TMenuItem;
  try
    FSettings.SaveAllowMultiple(Item.Checked);
  except
    on E: Exception do
    begin
      Item.Checked := FSettings.AllowMultiple;
      FForm.Notify('Setting not saved: ' + E.Message);
    end;
  end;
end;

procedure TApplicationComposition.Attach(AForm: TMainForm;
  const AStartMessage: string);
begin
  FForm := AForm;
  TTheme.SetDark(FSettings.DarkMode, False);
  TTheme.Subscribe(@ThemeChanged);
  RestoreArchive;
  if FCore.History <> nil then
    AForm.OnHistory := @HistoryRequested;
  FCore.Start(AForm);
  AForm.BindMultipleSetting(FSettings.AllowMultiple, @MultipleToggled);
  AForm.Connect(FCore);
  if AStartMessage <> '' then
    PostMessageEntry(AStartMessage);
  FInstance.Listen(@ShowRequested, @MessageReceived);
end;

end.
