unit Server.Router;

{$mode objfpc}{$H+}

interface

uses
  Classes, fphttpserver, Server.Route;

type
  TRouter = class
  private
    FRoutes: TInterfaceList;
    FAllowRemote: Boolean;
  public
    constructor Create(AAllowRemote: Boolean);
    destructor Destroy; override;
    procedure Add(const ARoute: IRoute);
    procedure Serve(ARequest: TFPHTTPConnectionRequest;
      AResponse: TFPHTTPConnectionResponse);
  end;

implementation

constructor TRouter.Create(AAllowRemote: Boolean);
begin
  inherited Create;
  FAllowRemote := AAllowRemote;
  FRoutes := TInterfaceList.Create;
end;

destructor TRouter.Destroy;
begin
  FRoutes.Free;
  inherited Destroy;
end;

procedure TRouter.Add(const ARoute: IRoute);
begin
  FRoutes.Add(ARoute);
end;

procedure TRouter.Serve(ARequest: TFPHTTPConnectionRequest;
  AResponse: TFPHTTPConnectionResponse);
var
  Path: string;
  Route: IRoute;
  I: Integer;
begin
  if (not FAllowRemote) and (Pos('127.', ARequest.RemoteAddress) <> 1) then
  begin
    AResponse.Code := 403;
    Exit;
  end;
  Path := ARequest.URI;
  if Pos('?', Path) > 0 then
    Path := Copy(Path, 1, Pos('?', Path) - 1);
  for I := 0 to FRoutes.Count - 1 do
  begin
    Route := FRoutes[I] as IRoute;
    if Route.Matches(ARequest.Method, Path) then
    begin
      Route.Handle(Path, ARequest, AResponse);
      Exit;
    end;
  end;
  AResponse.Code := 404;
end;

end.
