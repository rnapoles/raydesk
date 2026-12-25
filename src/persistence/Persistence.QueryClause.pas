unit Persistence.QueryClause;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, LazUTF8, Domain.EntryQuery, Persistence.SqliteStatement;

type
  { Translates a TEntryQuery into a WHERE clause and binds its parameters. }
  TQueryClause = class
  public
    class function Build(AQuery: TEntryQuery): string;
    class procedure Bind(AQuery: TEntryQuery; AStatement: TSqliteStatement);
    class function Stamp(AValue: TDateTime): string;
  end;

implementation

class function TQueryClause.Stamp(AValue: TDateTime): string;
begin
  Result := FormatDateTime('yyyy"-"mm"-"dd hh":"nn":"ss"."zzz', AValue);
end;

class function TQueryClause.Build(AQuery: TEntryQuery): string;
var
  I: Integer;
  List: string;

  procedure Need(AUsed: Boolean; const ACondition: string);
  begin
    if AUsed then
      Result := Result + ' AND ' + ACondition;
  end;

begin
  Result := ' WHERE 1=1';
  Need(AQuery.Text <> '', '(instr(haystack, ?) > 0 OR instr(caption_fold, ?) > 0)');
  Need(AQuery.Kind <> '', 'kind = ? COLLATE NOCASE');
  Need(AQuery.Project <> '', 'project = ?');
  Need(AQuery.Screen <> '', 'screen = ?');
  Need(AQuery.Color <> '', 'color = ?');
  Need(AQuery.Since <> 0, 'received_at >= ?');
  Need(AQuery.Before <> 0, 'received_at < ?');
  Need(AQuery.ArchivedOnly, 'archived = 1');
  Need(AQuery.KeepArchived, 'archived = 0');
  List := '';
  for I := 0 to High(AQuery.Ids) do
    List := List + ',' + IntToStr(AQuery.Ids[I]); // integers only, safe to inline
  Need(List <> '', 'id IN (' + Copy(List, 2, MaxInt) + ')');
end;

{ The order here must match the placeholders written by Build. }
class procedure TQueryClause.Bind(AQuery: TEntryQuery; AStatement: TSqliteStatement);
begin
  if AQuery.Text <> '' then
  begin
    AStatement.BindText(UTF8LowerCase(AQuery.Text));
    AStatement.BindText(UTF8LowerCase(AQuery.Text));
  end;
  if AQuery.Kind <> '' then AStatement.BindText(AQuery.Kind);
  if AQuery.Project <> '' then AStatement.BindText(AQuery.Project);
  if AQuery.Screen <> '' then AStatement.BindText(AQuery.Screen);
  if AQuery.Color <> '' then AStatement.BindText(AQuery.Color);
  if AQuery.Since <> 0 then AStatement.BindText(Stamp(AQuery.Since));
  if AQuery.Before <> 0 then AStatement.BindText(Stamp(AQuery.Before));
end;

end.
