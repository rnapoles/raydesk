unit Server.StaticRoute;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, fphttpserver, Server.Route;

type
  TStaticRoute = class(TInterfacedObject, IRoute)
  private
    FPath: string;
    FBody: string;
    FCode: Integer;
  public
    constructor Create(const APath, ABody: string; ACode: Integer = 200);
    function Matches(const AMethod, APath: string): Boolean;
    procedure Handle(const APath: string; ARequest: TFPHTTPConnectionRequest;
      AResponse: TFPHTTPConnectionResponse);
  end;

implementation

constructor TStaticRoute.Create(const APath, ABody: string; ACode: Integer);
begin
  inherited Create;
  FPath := APath;
  FBody := ABody;
  FCode := ACode;
end;

function TStaticRoute.Matches(const AMethod, APath: string): Boolean;
begin
  Result := APath = FPath;
end;

procedure TStaticRoute.Handle(const APath: string; ARequest: TFPHTTPConnectionRequest;
  AResponse: TFPHTTPConnectionResponse);
begin
  AResponse.Code := FCode;
  AResponse.ContentType := 'application/json';
  AResponse.Content := FBody;
end;

end.
