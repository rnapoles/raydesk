unit Domain.Entry;

{$mode objfpc}{$H+}

interface

uses
  Domain.EntryStyle;

type
  TEntry = class
  public
    Uuid: string;
    Screen: string;
    Kind: string;
    Summary: string;
    BodyHtml: string;
    SearchText: string;
    SourceFile: string;
    SourceLine: Integer;
    Host: string;
    Project: string;
    LockName: string;
    ReceivedAt: TDateTime;
    Archived: Boolean;
    Style: TEntryStyle; // owned by the store
  end;

implementation

end.
