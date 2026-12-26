unit Processing.ContentHandler;

{$mode objfpc}{$H+}

interface

uses
  Domain.EntryStore, Processing.EntryFactory, Processing.PayloadContext,
  Processing.PayloadHandler;

type
  { Fallback handler: every remaining payload becomes a visible entry. }
  TContentHandler = class(TInterfacedObject, IPayloadHandler)
  private
    FStore: TEntryStore;
    FFactory: TEntryFactory;
  public
    constructor Create(AStore: TEntryStore; AFactory: TEntryFactory);
    function Handle(const AContext: TPayloadContext): Boolean;
  end;

implementation

constructor TContentHandler.Create(AStore: TEntryStore; AFactory: TEntryFactory);
begin
  inherited Create;
  FStore := AStore;
  FFactory := AFactory;
end;

function TContentHandler.Handle(const AContext: TPayloadContext): Boolean;
begin
  FStore.Add(FFactory.CreateEntry(AContext));
  Result := True;
end;

end.
