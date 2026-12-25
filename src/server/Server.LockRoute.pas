unit Server.LockRoute;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, fphttpserver, Server.Route, fpjson, Domain.LockRegistry;

type
  TLockRoute = class(TInterfacedObject, IRoute)
  private
    FLocks: ILockRegistry;
  public
    constructor Create(const ALocks: ILockRegistry);
    function Matches(const AMethod, APath: string): Boolean;
    procedure Handle(const APath: string; ARequest: TFPHTTPConnectionRequest;
      AResponse: TFPHTTPConnectionResponse);
  end;

implementation

const
  Prefix = '/locks/';

constructor TLockRoute.Create(const ALocks: ILockRegistry);
begin
  inherited Create;
  FLocks := ALocks;
end;

function TLockRoute.Matches(const AMethod, APath: string): Boolean;
begin
  Result := (AMethod = 'GET') and (Pos(Prefix, APath) = 1);
end;

procedure TLockRoute.Handle(const APath: string; ARequest: TFPHTTPConnectionRequest;
  AResponse: TFPHTTPConnectionResponse);
var
  Active, Stop: Boolean;
  Reply: TJSONObject;
begin
  FLocks.State(Copy(APath, Length(Prefix) + 1, MaxInt), Active, Stop);
  Reply := TJSONObject.Create(['active', Active, 'stop_execution', Stop]);
  try
    AResponse.ContentType := 'application/json';
    AResponse.Content := Reply.AsJSON;
  finally
    Reply.Free;
  end;
end;

end.
