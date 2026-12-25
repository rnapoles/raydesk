unit Processing.ModifierHandler;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, fpjson, Domain.EntryStore, Processing.PayloadContext,
  Processing.PayloadHandler;

type
  { Payloads that change entries already received under the same uuid. }
  TModifierHandler = class(TInterfacedObject, IPayloadHandler)
  private
    FStore: TEntryStore;
  public
    constructor Create(AStore: TEntryStore);
    function Handle(const AContext: TPayloadContext): Boolean;
  end;

implementation

constructor TModifierHandler.Create(AStore: TEntryStore);
begin
  inherited Create;
  FStore := AStore;
end;

function TModifierHandler.Handle(const AContext: TPayloadContext): Boolean;
begin
  Result := True;
  case AContext.PayloadType of
    'color': FStore.StyleFor(AContext.Uuid).Color := AContext.Content.Get('color', '');
    'label': FStore.StyleFor(AContext.Uuid).Caption := AContext.Content.Get('label', '');
    'size': FStore.StyleFor(AContext.Uuid).Size := AContext.Content.Get('size', '');
    'hide': FStore.StyleFor(AContext.Uuid).Collapsed := True;
    'remove': FStore.RemoveByUuid(AContext.Uuid);
    'expand', 'confetti': Exit; // presentation hints with no equivalent here
  else
    Exit(False);
  end;
  if AContext.PayloadType <> 'remove' then
    FStore.StyleChanged(AContext.Uuid);
end;

end.
