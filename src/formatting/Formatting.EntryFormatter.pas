unit Formatting.EntryFormatter;

{$mode objfpc}{$H+}

interface

uses
  fpjson, Domain.Entry;

type
  { Turns one payload type into the Kind, Summary, BodyHtml and SearchText of an entry. }
  IEntryFormatter = interface
    ['{5C0E6B0A-3B51-4C43-9C55-0E9C36B4A002}']
    function Supports(const AType: string): Boolean;
    procedure Apply(const AType: string; AContent: TJSONObject; AEntry: TEntry);
  end;

implementation

end.
