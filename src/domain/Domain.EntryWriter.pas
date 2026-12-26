unit Domain.EntryWriter;

{$mode objfpc}{$H+}

interface

uses
  Domain.Entry, Domain.EntryStyle;

type
  { What the live store needs from persistence. }
  IEntryWriter = interface
    ['{5C0E6B0A-3B51-4C43-9C55-0E9C36B4A010}']
    { Stores the entry and assigns its Id. }
    procedure Save(AEntry: TEntry);
    { Rewrites the content of an entry that already has an Id. }
    procedure Update(AEntry: TEntry);
    procedure UpdateStyle(const AUuid: string; AStyle: TEntryStyle);
    procedure SetArchived(AId: Int64; AValue: Boolean);
    procedure UnarchiveAll;
    procedure DeleteByUuid(const AUuid: string);
  end;

implementation

end.
