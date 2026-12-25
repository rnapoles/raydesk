unit Persistence.SqliteDatabase;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, sqlite3dyn, Persistence.SqliteStatement;

type
  { An open SQLite file. Use it from one thread. }
  TSqliteDatabase = class
  private
    FHandle: Psqlite3;
    procedure LoadEngine;
  public
    constructor Create(const AFileName: string);
    destructor Destroy; override;
    function Prepare(const ASql: string): TSqliteStatement;
    procedure Execute(const ASql: string);
    function LastInsertId: Int64;
    function Changes: Integer;
  end;

implementation

{$IFDEF UNIX}
uses
  BaseUnix;
{$ENDIF}

const
  EngineName = {$IFDEF WINDOWS}'sqlite3.dll'{$ELSE}
    {$IFDEF DARWIN}'libsqlite3.dylib'{$ELSE}'libsqlite3.so.0'{$ENDIF}{$ENDIF};

procedure TSqliteDatabase.LoadEngine;
begin
  if TryInitializeSqlite(EngineName) < 0 then
    raise ESqliteError.Create('SQLite library not found: ' + EngineName);
end;

constructor TSqliteDatabase.Create(const AFileName: string);
begin
  inherited Create;
  LoadEngine;
  ForceDirectories(ExtractFilePath(ExpandFileName(AFileName)));
  if sqlite3_open(PAnsiChar(AFileName), @FHandle) <> SQLITE_OK then
    raise ESqliteError.Create('Cannot open database ' + AFileName);
  { The GUI and the CLI may share the file, so wait for the other writer. }
  sqlite3_busy_timeout(FHandle, 3000);
  Execute('PRAGMA journal_mode=WAL');
  Execute('PRAGMA synchronous=NORMAL');
  {$IFDEF UNIX}
  { Debug output can hold private data: keep it readable by the owner only. }
  FpChmod(AFileName, &600);
  {$ENDIF}
end;

destructor TSqliteDatabase.Destroy;
begin
  if FHandle <> nil then
    sqlite3_close(FHandle);
  inherited Destroy;
end;

function TSqliteDatabase.Prepare(const ASql: string): TSqliteStatement;
begin
  Result := TSqliteStatement.Create(FHandle, ASql);
end;

procedure TSqliteDatabase.Execute(const ASql: string);
var
  Statement: TSqliteStatement;
begin
  Statement := Prepare(ASql);
  try
    while Statement.Step do ;
  finally
    Statement.Free;
  end;
end;

function TSqliteDatabase.LastInsertId: Int64;
begin
  Result := sqlite3_last_insert_rowid(FHandle);
end;

function TSqliteDatabase.Changes: Integer;
begin
  Result := sqlite3_changes(FHandle);
end;

end.
