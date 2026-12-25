unit Server.IngestRoute;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, fphttpserver, Server.Route, fpjson, jsonparser, Server.MessageSink,
  Domain.LockRegistry;

type
  TIngestRoute = class(TInterfacedObject, IRoute)
  private
    FSink: IMessageSink;
    FLocks: ILockRegistry;
    procedure OpenLocks(ARoot: TJSONData);
  public
    constructor Create(const ASink: IMessageSink; const ALocks: ILockRegistry);
    function Matches(const AMethod, APath: string): Boolean;
    procedure Handle(const APath: string; ARequest: TFPHTTPConnectionRequest;
      AResponse: TFPHTTPConnectionResponse);
  end;

implementation

constructor TIngestRoute.Create(const ASink: IMessageSink;
  const ALocks: ILockRegistry);
begin
  inherited Create;
  FSink := ASink;
  FLocks := ALocks;
end;

function TIngestRoute.Matches(const AMethod, APath: string): Boolean;
begin
  Result := (AMethod = 'POST') and (APath = '/');
end;

{ Locks are opened before replying, so the first poll of the client sees them. }
procedure TIngestRoute.OpenLocks(ARoot: TJSONData);
var
  Payloads, Item, Content: TJSONData;
  I: Integer;
begin
  if not (ARoot is TJSONObject) then
    Exit;
  Payloads := TJSONObject(ARoot).Find('payloads');
  if not (Payloads is TJSONArray) then
    Exit;
  for I := 0 to Payloads.Count - 1 do
  begin
    Item := Payloads.Items[I];
    if not (Item is TJSONObject) or (TJSONObject(Item).Get('type', '') <> 'create_lock') then
      Continue;
    Content := TJSONObject(Item).Find('content');
    if Content is TJSONObject then
      FLocks.Open(TJSONObject(Content).Get('name', ''));
  end;
end;

procedure TIngestRoute.Handle(const APath: string; ARequest: TFPHTTPConnectionRequest;
  AResponse: TFPHTTPConnectionResponse);
var
  Root: TJSONData;
begin
  { Requiring JSON stops web pages from posting here without a CORS preflight. }
  if Pos('application/json', LowerCase(ARequest.ContentType)) <> 1 then
  begin
    AResponse.Code := 415;
    Exit;
  end;
  try
    Root := GetJSON(ARequest.Content);
  except
    on Exception do
    begin
      AResponse.Code := 400;
      Exit;
    end;
  end;
  try
    OpenLocks(Root);
  finally
    Root.Free;
  end;
  FSink.Push(ARequest.Content);
  AResponse.Code := 200;
end;

end.
