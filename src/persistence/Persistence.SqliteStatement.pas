unit Persistence.SqliteStatement;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, ctypes, sqlite3dyn;

type
  ESqliteError = class(Exception);

  { A prepared statement. Parameters are bound in order of the placeholders. }
  TSqliteStatement = class
  private
    FDatabase: Psqlite3;
    FHandle: psqlite3_stmt;
    FIndex: cint;
    procedure Check(ACode: cint);
  public
    constructor Create(ADatabase: Psqlite3; const ASql: string);
    destructor Destroy; override;
    procedure BindText(const AValue: string);
    procedure BindInt(AValue: Int64);
    { True while a row is available. }
    function Step: Boolean;
    function Text(AColumn: Integer): string;
    function Int(AColumn: Integer): Int64;
  end;

implementation

constructor TSqliteStatement.Create(ADatabase: Psqlite3; const ASql: string);
begin
  inherited Create;
  FDatabase := ADatabase;
  Check(sqlite3_prepare_v2(FDatabase, PAnsiChar(ASql), -1, @FHandle, nil));
end;

destructor TSqliteStatement.Destroy;
begin
  if FHandle <> nil then
    sqlite3_finalize(FHandle);
  inherited Destroy;
end;

procedure TSqliteStatement.Check(ACode: cint);
begin
  if ACode <> SQLITE_OK then
    raise ESqliteError.Create(string(sqlite3_errmsg(FDatabase)));
end;

procedure TSqliteStatement.BindText(const AValue: string);
begin
  Inc(FIndex);
  Check(sqlite3_bind_text(FHandle, FIndex, PAnsiChar(AValue), Length(AValue),
    sqlite3_destructor_type(SQLITE_TRANSIENT)));
end;

procedure TSqliteStatement.BindInt(AValue: Int64);
begin
  Inc(FIndex);
  Check(sqlite3_bind_int64(FHandle, FIndex, AValue));
end;

function TSqliteStatement.Step: Boolean;
var
  Code: cint;
begin
  Code := sqlite3_step(FHandle);
  Result := Code = SQLITE_ROW;
  if not Result and (Code <> SQLITE_DONE) then
    raise ESqliteError.Create(string(sqlite3_errmsg(FDatabase)));
end;

function TSqliteStatement.Text(AColumn: Integer): string;
var
  Data: PAnsiChar;
begin
  Data := PAnsiChar(sqlite3_column_text(FHandle, AColumn));
  Result := '';
  if Data <> nil then
    SetString(Result, Data, sqlite3_column_bytes(FHandle, AColumn));
end;

function TSqliteStatement.Int(AColumn: Integer): Int64;
begin
  Result := sqlite3_column_int64(FHandle, AColumn);
end;

end.
