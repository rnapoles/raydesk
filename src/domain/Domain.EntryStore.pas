unit Domain.EntryStore;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Contnrs, Domain.Entry, Domain.EntryStyle,
  Domain.LockRegistry, Domain.EntryWriter, Domain.StoreListener;

const
  DefaultScreen = 'Main';

type
  TEntryStore = class
  private
    FEntries: TFPObjectList;
    FStyles: TFPHashObjectList;
    FScreens: TStringList;
    FLocks: ILockRegistry;
    FCurrentScreen: string;
    FRevision: Integer;
    FCapacity: Integer;
    FWriter: IEntryWriter;
    FListener: IStoreListener;
    FStorageError: string;
    function GetCount: Integer;
    function GetEntry(AIndex: Integer): TEntry;
    procedure Delete(AIndex: Integer);
    procedure Trim;
  public
    constructor Create(const ALocks: ILockRegistry; ACapacity: Integer = 2000);
    destructor Destroy; override;
    function StyleFor(const AUuid: string): TEntryStyle;
    { Takes ownership of the entry. }
    procedure Add(AEntry: TEntry);
    { Brings back a stored entry without saving or announcing it. }
    procedure Restore(AEntry: TEntry);
    procedure StyleChanged(const AUuid: string);
    { Forgets persisted entries whose Id is listed, e.g. after a history delete. }
    procedure Forget(const AIds: array of Int64);
    property Writer: IEntryWriter write FWriter;
    property Listener: IStoreListener write FListener;
    { The latest persistence failure; empty while saving works. }
    property StorageError: string read FStorageError;
    procedure RemoveByUuid(const AUuid: string);
    procedure ClearLive;
    procedure ClearScreen(const AName: string);
    procedure ClearArchive;
    procedure SelectScreen(const AName: string);
    procedure ToggleArchived(AEntry: TEntry);
    procedure ReleaseLock(AEntry: TEntry; AStop: Boolean);
    procedure Touch;
    property Count: Integer read GetCount;
    property Entries[AIndex: Integer]: TEntry read GetEntry; default;
    property Screens: TStringList read FScreens;
    property CurrentScreen: string read FCurrentScreen;
    { Increases on every change so views know when to redraw. }
    property Revision: Integer read FRevision;
  end;

implementation

constructor TEntryStore.Create(const ALocks: ILockRegistry; ACapacity: Integer);
begin
  inherited Create;
  FLocks := ALocks;
  FCapacity := ACapacity;
  FEntries := TFPObjectList.Create(True);
  FStyles := TFPHashObjectList.Create(True);
  FScreens := TStringList.Create;
  SelectScreen(DefaultScreen);
end;

destructor TEntryStore.Destroy;
begin
  FEntries.Free;
  FStyles.Free;
  FScreens.Free;
  inherited Destroy;
end;

function TEntryStore.GetCount: Integer;
begin
  Result := FEntries.Count;
end;

function TEntryStore.GetEntry(AIndex: Integer): TEntry;
begin
  Result := TEntry(FEntries[AIndex]);
end;

function TEntryStore.StyleFor(const AUuid: string): TEntryStyle;
var
  Key: ShortString;
begin
  Key := Copy(AUuid, 1, 255);
  Result := TEntryStyle(FStyles.Find(Key));
  if Result = nil then
  begin
    Result := TEntryStyle.Create;
    FStyles.Add(Key, Result);
  end;
end;

procedure TEntryStore.Add(AEntry: TEntry);
begin
  AEntry.Screen := FCurrentScreen;
  AEntry.Style := StyleFor(AEntry.Uuid);
  FEntries.Add(AEntry);
  { A storage failure must not stop entries from being shown. }
  if FWriter <> nil then
    try
      FWriter.Save(AEntry);
      FStorageError := '';
    except
      on E: Exception do
        FStorageError := E.Message;
    end;
  if FListener <> nil then
    FListener.EntryAdded(AEntry);
  Trim;
  Touch;
end;

procedure TEntryStore.Restore(AEntry: TEntry);
var
  Style: TEntryStyle;
begin
  Style := StyleFor(AEntry.Uuid);
  Style.Color := AEntry.Style.Color;
  Style.Caption := AEntry.Style.Caption;
  Style.Size := AEntry.Style.Size;
  Style.Collapsed := AEntry.Style.Collapsed;
  if AEntry.OwnsStyle then
    AEntry.Style.Free;
  AEntry.OwnsStyle := False;
  AEntry.Style := Style;
  FEntries.Add(AEntry);
  Touch;
end;

procedure TEntryStore.StyleChanged(const AUuid: string);
begin
  if FWriter <> nil then
    try
      FWriter.UpdateStyle(AUuid, StyleFor(AUuid));
    except
      on E: Exception do
        FStorageError := E.Message;
    end;
  if FListener <> nil then
    FListener.StyleChanged(AUuid, StyleFor(AUuid));
  Touch;
end;

procedure TEntryStore.Forget(const AIds: array of Int64);
var
  I: Integer;
  Id: Int64;
begin
  for I := FEntries.Count - 1 downto 0 do
    for Id in AIds do
      if Entries[I].Id = Id then
      begin
        Delete(I);
        Break;
      end;
  Touch;
end;

procedure TEntryStore.Delete(AIndex: Integer);
begin
  ReleaseLock(Entries[AIndex], False);
  FEntries.Delete(AIndex);
end;

{ Drops the oldest unarchived entries once the capacity is exceeded. }
procedure TEntryStore.Trim;
var
  I: Integer;
begin
  I := 0;
  while (FEntries.Count > FCapacity) and (I < FEntries.Count) do
    if Entries[I].Archived then
      Inc(I)
    else
      Delete(I);
end;

procedure TEntryStore.RemoveByUuid(const AUuid: string);
var
  I: Integer;
begin
  for I := FEntries.Count - 1 downto 0 do
    if Entries[I].Uuid = AUuid then
      Delete(I);
  if FWriter <> nil then
    try
      FWriter.DeleteByUuid(AUuid);
    except
      on E: Exception do
        FStorageError := E.Message;
    end;
  Touch;
end;

procedure TEntryStore.ClearLive;
var
  I: Integer;
begin
  for I := FEntries.Count - 1 downto 0 do
    if not Entries[I].Archived then
      Delete(I);
  FScreens.Clear;
  SelectScreen(DefaultScreen);
end;

procedure TEntryStore.ClearScreen(const AName: string);
var
  I: Integer;
begin
  for I := FEntries.Count - 1 downto 0 do
    if (not Entries[I].Archived) and (Entries[I].Screen = AName) then
      Delete(I);
  Touch;
end;

procedure TEntryStore.ClearArchive;
var
  I: Integer;
begin
  for I := FEntries.Count - 1 downto 0 do
    if Entries[I].Archived then
      Delete(I);
  if FWriter <> nil then
    try
      FWriter.UnarchiveAll;
    except
      on E: Exception do
        FStorageError := E.Message;
    end;
  Touch;
end;

procedure TEntryStore.SelectScreen(const AName: string);
begin
  FCurrentScreen := AName;
  if FCurrentScreen = '' then
    FCurrentScreen := Format('Screen %d', [FScreens.Count + 1]);
  if FScreens.IndexOf(FCurrentScreen) < 0 then
    FScreens.Add(FCurrentScreen);
  Touch;
end;

procedure TEntryStore.ToggleArchived(AEntry: TEntry);
begin
  AEntry.Archived := not AEntry.Archived;
  if (not AEntry.Archived) and (FScreens.IndexOf(AEntry.Screen) < 0) then
    FScreens.Add(AEntry.Screen);
  if (FWriter <> nil) and (AEntry.Id > 0) then
    try
      FWriter.SetArchived(AEntry.Id, AEntry.Archived);
    except
      on E: Exception do
        FStorageError := E.Message;
    end;
  Touch;
end;

procedure TEntryStore.ReleaseLock(AEntry: TEntry; AStop: Boolean);
begin
  if AEntry.LockName = '' then
    Exit;
  if AStop then
    FLocks.Abort(AEntry.LockName)
  else
    FLocks.Resume(AEntry.LockName);
  AEntry.LockName := '';
  Touch;
end;

procedure TEntryStore.Touch;
begin
  Inc(FRevision);
end;

end.
