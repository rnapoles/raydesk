unit Instance.Lock;

{$mode objfpc}{$H+}

interface

uses
  SysUtils;

type
  { An exclusively opened file. The system releases it even after a crash, so
    no stale state can block the next start. }
  TInstanceLock = class
  private
    FHandle: THandle;
    FOwned: Boolean;
  public
    constructor Create(const AFileName: string);
    destructor Destroy; override;
    property Owned: Boolean read FOwned;
  end;

implementation

constructor TInstanceLock.Create(const AFileName: string);
var
  Created: THandle;
begin
  inherited Create;
  if not FileExists(AFileName) then
  begin
    Created := FileCreate(AFileName);
    if Created <> THandle(-1) then
      FileClose(Created);
  end;
  FHandle := FileOpen(AFileName, fmOpenReadWrite or fmShareExclusive);
  { If the file cannot even be created, do not keep the application from starting. }
  FOwned := (FHandle <> THandle(-1)) or not FileExists(AFileName);
end;

destructor TInstanceLock.Destroy;
begin
  if FHandle <> THandle(-1) then
    FileClose(FHandle);
  inherited Destroy;
end;

end.
