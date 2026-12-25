unit Processing.WindowHandler;

{$mode objfpc}{$H+}

interface

uses
  fpjson, Domain.EntryStore, Processing.PayloadContext,
  Processing.PayloadHandler, Processing.UiSignals;

type
  { Payloads that act on screens or on the window. }
  TWindowHandler = class(TInterfacedObject, IPayloadHandler)
  private
    FStore: TEntryStore;
    FSignals: IUiSignals;
  public
    constructor Create(AStore: TEntryStore; const ASignals: IUiSignals);
    function Handle(const AContext: TPayloadContext): Boolean;
  end;

implementation

constructor TWindowHandler.Create(AStore: TEntryStore; const ASignals: IUiSignals);
begin
  inherited Create;
  FStore := AStore;
  FSignals := ASignals;
end;

function TWindowHandler.Handle(const AContext: TPayloadContext): Boolean;
begin
  Result := True;
  case AContext.PayloadType of
    'new_screen': FStore.SelectScreen(AContext.Content.Get('name', ''));
    'clear_all': FStore.ClearLive;
    'screen_color': FSignals.ScreenColor(AContext.Content.Get('color', ''));
    'show_app': FSignals.ShowApp;
    'hide_app': FSignals.HideApp;
    'notify': FSignals.Notify(AContext.Content.Get('value', ''));
  else
    Result := False;
  end;
end;

end.
