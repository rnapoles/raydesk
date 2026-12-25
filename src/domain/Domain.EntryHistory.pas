unit Domain.EntryHistory;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Contnrs, Domain.EntryQuery;

type
  { Browsing and pruning of stored entries. }
  IEntryHistory = interface
    ['{5C0E6B0A-3B51-4C43-9C55-0E9C36B4A011}']
    { Newest first. The caller owns the list and its TEntry items. }
    function Find(AQuery: TEntryQuery): TFPObjectList;
    function Count(AQuery: TEntryQuery): Integer;
    function Delete(AQuery: TEntryQuery): Integer;
    function Kinds: TStringArray;
    function Projects: TStringArray;
  end;

implementation

end.
