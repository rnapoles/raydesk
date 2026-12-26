unit Persistence.SqliteEntryRepository;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Contnrs, LazUTF8, Domain.Entry, Domain.EntryStyle, Domain.EntryQuery,
  Domain.EntryWriter, Domain.EntryHistory, Persistence.SqliteDatabase,
  Persistence.SqliteStatement, Persistence.QueryClause;

type
  TSqliteEntryRepository = class(TInterfacedObject, IEntryWriter, IEntryHistory)
  private
    FDatabase: TSqliteDatabase;
    procedure CreateSchema;
    function Haystack(AEntry: TEntry): string;
    function Read(ARow: TSqliteStatement): TEntry;
    function Distinct_(const AColumn: string): TStringArray;
  public
    constructor Create(const AFileName: string);
    destructor Destroy; override;
    procedure Save(AEntry: TEntry);
    procedure Update(AEntry: TEntry);
    procedure UpdateStyle(const AUuid: string; AStyle: TEntryStyle);
    procedure SetArchived(AId: Int64; AValue: Boolean);
    procedure UnarchiveAll;
    procedure DeleteByUuid(const AUuid: string);
    function Find(AQuery: TEntryQuery): TFPObjectList;
    function Count(AQuery: TEntryQuery): Integer;
    function Delete(AQuery: TEntryQuery): Integer;
    function Kinds: TStringArray;
    function Projects: TStringArray;
  end;

implementation

const
  Columns = 'id, uuid, screen, kind, summary, body, search_text, source_file,' +
    ' source_line, host, project, received_at, archived, color, caption, size,' +
    ' collapsed';

constructor TSqliteEntryRepository.Create(const AFileName: string);
begin
  inherited Create;
  FDatabase := TSqliteDatabase.Create(AFileName);
  CreateSchema;
end;

destructor TSqliteEntryRepository.Destroy;
begin
  FDatabase.Free;
  inherited Destroy;
end;

procedure TSqliteEntryRepository.CreateSchema;
begin
  FDatabase.Execute('CREATE TABLE IF NOT EXISTS entries (' +
    'id INTEGER PRIMARY KEY AUTOINCREMENT, uuid TEXT, screen TEXT, kind TEXT,' +
    ' summary TEXT, body TEXT, search_text TEXT, haystack TEXT, source_file TEXT,' +
    ' source_line INTEGER, host TEXT, project TEXT, received_at TEXT,' +
    ' archived INTEGER, color TEXT, caption TEXT, caption_fold TEXT, size TEXT,' +
    ' collapsed INTEGER)');
  FDatabase.Execute('CREATE INDEX IF NOT EXISTS entries_uuid ON entries(uuid)');
  FDatabase.Execute('CREATE INDEX IF NOT EXISTS entries_time ON entries(received_at)');
end;

function TSqliteEntryRepository.Haystack(AEntry: TEntry): string;
begin
  Result := UTF8LowerCase(AEntry.Kind + ' ' + AEntry.Project + ' ' +
    AEntry.SourceFile + ' ' + AEntry.SearchText);
end;

procedure TSqliteEntryRepository.Update(AEntry: TEntry);
var
  Statement: TSqliteStatement;
begin
  Statement := FDatabase.Prepare('UPDATE entries SET uuid=?, screen=?, kind=?,' +
    ' summary=?, body=?, search_text=?, haystack=?, project=?, received_at=?,' +
    ' color=?, caption=?, caption_fold=?, size=?, collapsed=? WHERE id=?');
  try
    Statement.BindText(AEntry.Uuid);
    Statement.BindText(AEntry.Screen);
    Statement.BindText(AEntry.Kind);
    Statement.BindText(AEntry.Summary);
    Statement.BindText(AEntry.BodyHtml);
    Statement.BindText(AEntry.SearchText);
    Statement.BindText(Haystack(AEntry));
    Statement.BindText(AEntry.Project);
    Statement.BindText(TQueryClause.Stamp(AEntry.ReceivedAt));
    Statement.BindText(AEntry.Style.Color);
    Statement.BindText(AEntry.Style.Caption);
    Statement.BindText(UTF8LowerCase(AEntry.Style.Caption));
    Statement.BindText(AEntry.Style.Size);
    Statement.BindInt(Ord(AEntry.Style.Collapsed));
    Statement.BindInt(AEntry.Id);
    Statement.Step;
  finally
    Statement.Free;
  end;
end;

procedure TSqliteEntryRepository.Save(AEntry: TEntry);
var
  Statement: TSqliteStatement;
begin
  Statement := FDatabase.Prepare('INSERT INTO entries (uuid, screen, kind, summary,' +
    ' body, search_text, haystack, source_file, source_line, host, project,' +
    ' received_at, archived, color, caption, caption_fold, size, collapsed)' +
    ' VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)');
  try
    Statement.BindText(AEntry.Uuid);
    Statement.BindText(AEntry.Screen);
    Statement.BindText(AEntry.Kind);
    Statement.BindText(AEntry.Summary);
    Statement.BindText(AEntry.BodyHtml);
    Statement.BindText(AEntry.SearchText);
    Statement.BindText(Haystack(AEntry));
    Statement.BindText(AEntry.SourceFile);
    Statement.BindInt(AEntry.SourceLine);
    Statement.BindText(AEntry.Host);
    Statement.BindText(AEntry.Project);
    Statement.BindText(TQueryClause.Stamp(AEntry.ReceivedAt));
    Statement.BindInt(Ord(AEntry.Archived));
    Statement.BindText(AEntry.Style.Color);
    Statement.BindText(AEntry.Style.Caption);
    Statement.BindText(UTF8LowerCase(AEntry.Style.Caption));
    Statement.BindText(AEntry.Style.Size);
    Statement.BindInt(Ord(AEntry.Style.Collapsed));
    Statement.Step;
    AEntry.Id := FDatabase.LastInsertId;
  finally
    Statement.Free;
  end;
end;

procedure TSqliteEntryRepository.UpdateStyle(const AUuid: string; AStyle: TEntryStyle);
var
  Statement: TSqliteStatement;
begin
  Statement := FDatabase.Prepare('UPDATE entries SET color=?, caption=?,' +
    ' caption_fold=?, size=?, collapsed=? WHERE uuid=?');
  try
    Statement.BindText(AStyle.Color);
    Statement.BindText(AStyle.Caption);
    Statement.BindText(UTF8LowerCase(AStyle.Caption));
    Statement.BindText(AStyle.Size);
    Statement.BindInt(Ord(AStyle.Collapsed));
    Statement.BindText(AUuid);
    Statement.Step;
  finally
    Statement.Free;
  end;
end;

procedure TSqliteEntryRepository.SetArchived(AId: Int64; AValue: Boolean);
begin
  FDatabase.Execute(Format('UPDATE entries SET archived=%d WHERE id=%d',
    [Ord(AValue), AId]));
end;

procedure TSqliteEntryRepository.UnarchiveAll;
begin
  FDatabase.Execute('UPDATE entries SET archived=0 WHERE archived=1');
end;

procedure TSqliteEntryRepository.DeleteByUuid(const AUuid: string);
var
  Statement: TSqliteStatement;
begin
  Statement := FDatabase.Prepare('DELETE FROM entries WHERE uuid=?');
  try
    Statement.BindText(AUuid);
    Statement.Step;
  finally
    Statement.Free;
  end;
end;

{ Column order follows the Columns constant. }
function TSqliteEntryRepository.Read(ARow: TSqliteStatement): TEntry;
var
  Stamp: string;
begin
  Result := TEntry.Create;
  Result.Id := ARow.Int(0);
  Result.Uuid := ARow.Text(1);
  Result.Screen := ARow.Text(2);
  Result.Kind := ARow.Text(3);
  Result.Summary := ARow.Text(4);
  Result.BodyHtml := ARow.Text(5);
  Result.SearchText := ARow.Text(6);
  Result.SourceFile := ARow.Text(7);
  Result.SourceLine := ARow.Int(8);
  Result.Host := ARow.Text(9);
  Result.Project := ARow.Text(10);
  Stamp := ARow.Text(11);
  Result.ReceivedAt :=
    EncodeDate(StrToIntDef(Copy(Stamp, 1, 4), 2000), StrToIntDef(Copy(Stamp, 6, 2), 1),
      StrToIntDef(Copy(Stamp, 9, 2), 1)) +
    EncodeTime(StrToIntDef(Copy(Stamp, 12, 2), 0), StrToIntDef(Copy(Stamp, 15, 2), 0),
      StrToIntDef(Copy(Stamp, 18, 2), 0), StrToIntDef(Copy(Stamp, 21, 3), 0));
  Result.Archived := ARow.Int(12) <> 0;
  Result.Style := TEntryStyle.Create;
  Result.OwnsStyle := True;
  Result.Style.Color := ARow.Text(13);
  Result.Style.Caption := ARow.Text(14);
  Result.Style.Size := ARow.Text(15);
  Result.Style.Collapsed := ARow.Int(16) <> 0;
end;

function TSqliteEntryRepository.Find(AQuery: TEntryQuery): TFPObjectList;
var
  Statement: TSqliteStatement;
  Sql: string;
begin
  Sql := 'SELECT ' + Columns + ' FROM entries' + TQueryClause.Build(AQuery) +
    ' ORDER BY id DESC';
  if AQuery.Limit > 0 then
    Sql := Sql + ' LIMIT ' + IntToStr(AQuery.Limit);
  Result := TFPObjectList.Create(True);
  Statement := FDatabase.Prepare(Sql);
  try
    TQueryClause.Bind(AQuery, Statement);
    while Statement.Step do
      Result.Add(Read(Statement));
  finally
    Statement.Free;
  end;
end;

function TSqliteEntryRepository.Count(AQuery: TEntryQuery): Integer;
var
  Statement: TSqliteStatement;
begin
  Result := 0;
  Statement := FDatabase.Prepare('SELECT COUNT(*) FROM entries' + TQueryClause.Build(AQuery));
  try
    TQueryClause.Bind(AQuery, Statement);
    if Statement.Step then
      Result := Statement.Int(0);
  finally
    Statement.Free;
  end;
end;

function TSqliteEntryRepository.Delete(AQuery: TEntryQuery): Integer;
var
  Statement: TSqliteStatement;
begin
  Statement := FDatabase.Prepare('DELETE FROM entries' + TQueryClause.Build(AQuery));
  try
    TQueryClause.Bind(AQuery, Statement);
    Statement.Step;
    Result := FDatabase.Changes;
  finally
    Statement.Free;
  end;
end;

function TSqliteEntryRepository.Distinct_(const AColumn: string): TStringArray;
var
  Statement: TSqliteStatement;
begin
  Result := nil;
  Statement := FDatabase.Prepare(Format(
    'SELECT DISTINCT %0:s FROM entries WHERE %0:s <> '''' ORDER BY %0:s', [AColumn]));
  try
    while Statement.Step do
    begin
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := Statement.Text(0);
    end;
  finally
    Statement.Free;
  end;
end;

function TSqliteEntryRepository.Kinds: TStringArray;
begin
  Result := Distinct_('kind');
end;

function TSqliteEntryRepository.Projects: TStringArray;
begin
  Result := Distinct_('project');
end;

end.
