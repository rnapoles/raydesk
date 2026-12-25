unit Domain.EntryStore;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Contnrs, Domain.Entry, Domain.EntryStyle,
  Domain.LockRegistry;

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
  Trim;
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
