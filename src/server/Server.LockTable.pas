unit Server.LockTable;

{$mode objfpc}{$H+}

interface

uses
  Classes, SyncObjs, Domain.LockRegistry;

type
  TLockTable = class(TInterfacedObject, ILockRegistry)
  private
    FGuard: TCriticalSection;
    FActive: TStringList;
    FStopped: TStringList;
    procedure Release(const AName: string; AStop: Boolean);
    procedure Discard(AList: TStringList; const AName: string);
  public
    constructor Create;
    destructor Destroy; override;
    procedure Open(const AName: string);
    procedure Resume(const AName: string);
    procedure Abort(const AName: string);
    procedure State(const AName: string; out AActive, AStop: Boolean);
  end;

implementation

constructor TLockTable.Create;
begin
  inherited Create;
  FGuard := TCriticalSection.Create;
  FActive := TStringList.Create;
  FStopped := TStringList.Create;
end;

destructor TLockTable.Destroy;
begin
  FStopped.Free;
  FActive.Free;
  FGuard.Free;
  inherited Destroy;
end;

procedure TLockTable.Discard(AList: TStringList; const AName: string);
var
  Index: Integer;
begin
  Index := AList.IndexOf(AName);
  if Index >= 0 then
    AList.Delete(Index);
end;

procedure TLockTable.Open(const AName: string);
begin
  FGuard.Acquire;
  try
    Discard(FStopped, AName);
    if FActive.IndexOf(AName) < 0 then
      FActive.Add(AName);
  finally
    FGuard.Release;
  end;
end;

procedure TLockTable.Release(const AName: string; AStop: Boolean);
begin
  FGuard.Acquire;
  try
    Discard(FActive, AName);
    if AStop then
      FStopped.Add(AName);
  finally
    FGuard.Release;
  end;
end;

procedure TLockTable.Resume(const AName: string);
begin
  Release(AName, False);
end;

procedure TLockTable.Abort(const AName: string);
begin
  Release(AName, True);
end;

procedure TLockTable.State(const AName: string; out AActive, AStop: Boolean);
begin
  FGuard.Acquire;
  try
    AActive := FActive.IndexOf(AName) >= 0;
    AStop := FStopped.IndexOf(AName) >= 0;
  finally
    FGuard.Release;
  end;
end;

end.
