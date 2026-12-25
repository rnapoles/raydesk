unit Domain.EntryQuery;

{$mode objfpc}{$H+}

interface

type
  { Criteria for searching the history. Empty fields do not restrict. }
  TEntryQuery = class
  public
    Text: string;
    Kind: string;
    Project: string;
    Screen: string;
    Color: string;
    Since: TDateTime;   // inclusive, 0 = open
    Before: TDateTime;  // exclusive, 0 = open
    Ids: array of Int64;
    ArchivedOnly: Boolean;
    KeepArchived: Boolean;
    Limit: Integer;     // 0 = all
    procedure AddId(AId: Int64);
    { True when something narrows the result; guards bulk deletion. }
    function HasCriteria: Boolean;
  end;

implementation

procedure TEntryQuery.AddId(AId: Int64);
begin
  SetLength(Ids, Length(Ids) + 1);
  Ids[High(Ids)] := AId;
end;

function TEntryQuery.HasCriteria: Boolean;
begin
  Result := (Text <> '') or (Kind <> '') or (Project <> '') or (Screen <> '') or
    (Color <> '') or (Since <> 0) or (Before <> 0) or (Length(Ids) > 0) or ArchivedOnly;
end;

end.
