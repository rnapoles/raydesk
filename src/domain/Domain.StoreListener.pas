unit Domain.StoreListener;

{$mode objfpc}{$H+}

interface

uses
  Domain.Entry, Domain.EntryStyle;

type
  IStoreListener = interface
    ['{5C0E6B0A-3B51-4C43-9C55-0E9C36B4A012}']
    procedure EntryAdded(AEntry: TEntry);
    procedure StyleChanged(const AUuid: string; AStyle: TEntryStyle);
  end;

implementation

end.
