unit Domain.Entry;

{$mode objfpc}{$H+}

interface

uses
  Domain.EntryStyle;

type
  TEntry = class
  public
    Id: Int64;          // 0 until persisted
    OwnsStyle: Boolean; // True for entries read from the history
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
    OriginKey: string;  // non-empty when one entry per origin is kept
    ReceivedAt: TDateTime;
    Archived: Boolean;
    Style: TEntryStyle; // owned by the store unless OwnsStyle
    destructor Destroy; override;
  end;

implementation

destructor TEntry.Destroy;
begin
  if OwnsStyle then
    Style.Free;
  inherited Destroy;
end;

end.
