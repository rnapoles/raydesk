unit Server.ServerThread;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fphttpserver, Server.Router;

type
  { Runs TFPHTTPServer off the UI thread. }
  TServerThread = class(TThread)
  private
    FServer: TFPHTTPServer;
    FRouter: TRouter;
    FFailure: string;
    procedure HandleRequest(Sender: TObject;
      var ARequest: TFPHTTPConnectionRequest;
      var AResponse: TFPHTTPConnectionResponse);
    procedure HandleIdle(Sender: TObject);
  protected
    procedure Execute; override;
  public
    { Takes ownership of the router. }
    constructor Create(APort: Word; ARouter: TRouter);
    destructor Destroy; override;
    { Empty while the server is healthy. }
    property Failure: string read FFailure;
  end;

implementation

constructor TServerThread.Create(APort: Word; ARouter: TRouter);
begin
  inherited Create(True);
  FRouter := ARouter;
  FServer := TFPHTTPServer.Create(nil);
  FServer.Port := APort;
  FServer.Threaded := True;
  FServer.OnRequest := @HandleRequest;
  FServer.AcceptIdleTimeout := 200;
  FServer.OnAcceptIdle := @HandleIdle;
  Start;
end;

destructor TServerThread.Destroy;
begin
  Terminate;
  WaitFor;
  FServer.Free;
  FRouter.Free;
  inherited Destroy;
end;

procedure TServerThread.HandleRequest(Sender: TObject;
  var ARequest: TFPHTTPConnectionRequest;
  var AResponse: TFPHTTPConnectionResponse);
begin
  FRouter.Serve(ARequest, AResponse);
end;

{ Closing from inside the accept loop is the portable way to stop the server. }
procedure TServerThread.HandleIdle(Sender: TObject);
begin
  if Terminated then
    FServer.Active := False;
end;

procedure TServerThread.Execute;
begin
  try
    if not Terminated then
      FServer.Active := True;
  except
    on E: Exception do
      FFailure := E.Message;
  end;
end;

end.
