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
    FByOrigin: TStringList; // sorted by origin; references entries only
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
    procedure Persist(AEntry: TEntry);
    procedure Remember(AEntry: TEntry);
    function Remembered(const AKey: string): TEntry;
    procedure Trim;
  public
    constructor Create(const ALocks: ILockRegistry; ACapacity: Integer = 2000);
    destructor Destroy; override;
    function StyleFor(const AUuid: string): TEntryStyle;
    { Takes ownership of the entry. }
    procedure Add(AEntry: TEntry);
    { Takes ownership. Updates the live entry that has the same OriginKey,
      keeping its place in the list, or adds the entry if there is none. }
    procedure AddOrReplace(AEntry: TEntry);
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
  FByOrigin := TStringList.Create;
  FByOrigin.Sorted := True;
  FByOrigin.CaseSensitive := True;
  SelectScreen(DefaultScreen);
end;

destructor TEntryStore.Destroy;
begin
  FEntries.Free;
  FStyles.Free;
  FScreens.Free;
  FByOrigin.Free;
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
  Persist(AEntry);
  if AEntry.OriginKey <> '' then
    Remember(AEntry);
  if FListener <> nil then
    FListener.EntryAdded(AEntry);
  Trim;
  Touch;
end;

{ A storage failure must not stop entries from being shown. }
procedure TEntryStore.Persist(AEntry: TEntry);
begin
  if FWriter = nil then
    Exit;
  try
    if AEntry.Id = 0 then
      FWriter.Save(AEntry)
    else
      FWriter.Update(AEntry);
    FStorageError := '';
  except
    on E: Exception do
      FStorageError := E.Message;
  end;
end;

procedure TEntryStore.AddOrReplace(AEntry: TEntry);
var
  Current: TEntry;
begin
  { An archived entry is a snapshot the user kept, so it is never overwritten. }
  Current := Remembered(AEntry.OriginKey);
  if (Current = nil) or Current.Archived then
  begin
    Add(AEntry);
    Exit;
  end;
  try
    Current.Uuid := AEntry.Uuid;
    Current.Style := StyleFor(AEntry.Uuid);
    Current.Screen := FCurrentScreen;
    Current.Project := AEntry.Project;
    Current.Kind := AEntry.Kind;
    Current.Summary := AEntry.Summary;
    Current.BodyHtml := AEntry.BodyHtml;
    Current.SearchText := AEntry.SearchText;
    Current.ReceivedAt := AEntry.ReceivedAt;
  finally
    AEntry.Free;
  end;
  Persist(Current);
  if FListener <> nil then
    FListener.EntryAdded(Current);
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

procedure TEntryStore.Remember(AEntry: TEntry);
var
  Index: Integer;
begin
  if FByOrigin.Find(AEntry.OriginKey, Index) then
    FByOrigin.Objects[Index] := AEntry
  else
    FByOrigin.AddObject(AEntry.OriginKey, AEntry);
end;

function TEntryStore.Remembered(const AKey: string): TEntry;
var
  Index: Integer;
begin
  Result := nil;
  if FByOrigin.Find(AKey, Index) then
    Result := TEntry(FByOrigin.Objects[Index]);
end;

procedure TEntryStore.Delete(AIndex: Integer);
var
  Index: Integer;
begin
  ReleaseLock(Entries[AIndex], False);
  if FByOrigin.Find(Entries[AIndex].OriginKey, Index) and
    (FByOrigin.Objects[Index] = Entries[AIndex]) then
    FByOrigin.Delete(Index);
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
