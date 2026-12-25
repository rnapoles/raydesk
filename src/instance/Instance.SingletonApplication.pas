unit Instance.SingletonApplication;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, ExtCtrls, SimpleIPC, Instance.SingleInstance, Instance.Lock;

type
  { Single instance per user. A lock file decides who is primary; the primary
    receives requests through SimpleIPC (a FIFO on Unix, a pipe on Windows). }
  TSingletonApplication = class(TInterfacedObject, ISingleInstance)
  private
    FFolder: string;
    FAllowMultiple: Boolean;
    FLock: TInstanceLock;
    FServer: TSimpleIPCServer;
    FTimer: TTimer;
    FOnShow: TNotifyEvent;
    FOnMessage: TInstanceMessageEvent;
    function ChannelName: string;
    function Send(AKind: Integer; const AText: string): Boolean;
    procedure Poll(Sender: TObject);
  public
    { AFolder holds the lock; copies sharing it are the same application. }
    constructor Create(const AFolder: string; AAllowMultiple: Boolean);
    destructor Destroy; override;
    function IsRunning: Boolean;
    function ShowRunning: Boolean;
    function SendMessage(const AMessage: string): Boolean;
    procedure Listen(AOnShow: TNotifyEvent; AOnMessage: TInstanceMessageEvent);
  end;

implementation

{$IFDEF WINDOWS}
{ Only the process started by the user may hand over the foreground. }
function AllowSetForegroundWindow(AProcessId: LongWord): LongBool; stdcall;
  external 'user32.dll';
{$ENDIF}

const
  ShowKind = 1;
  TextKind = 2;
  PollInterval = 150;
  ConnectAttempts = 60;
  AttemptDelay = 50;

constructor TSingletonApplication.Create(const AFolder: string;
  AAllowMultiple: Boolean);
begin
  inherited Create;
  FFolder := IncludeTrailingPathDelimiter(ExpandFileName(AFolder));
  FAllowMultiple := AAllowMultiple;
  ForceDirectories(FFolder);
  FLock := TInstanceLock.Create(FFolder + 'instance.lock');
end;

destructor TSingletonApplication.Destroy;
begin
  FTimer.Free;
  FServer.Free; // closes the channel before the lock is released
  FLock.Free;
  inherited Destroy;
end;

function TSingletonApplication.ChannelName: string;
begin
  {$IFDEF UNIX}
  Result := FFolder + 'instance.pipe'; // inside the user's own folder
  {$ELSE}
  Result := 'RayDesk-' + GetEnvironmentVariable('USERNAME');
  {$ENDIF}
end;

function TSingletonApplication.IsRunning: Boolean;
begin
  Result := (not FAllowMultiple) and (not FLock.Owned);
end;

procedure TSingletonApplication.Listen(AOnShow: TNotifyEvent;
  AOnMessage: TInstanceMessageEvent);
begin
  if (not FLock.Owned) or (FServer <> nil) then
    Exit;
  FOnShow := AOnShow;
  FOnMessage := AOnMessage;
  {$IFDEF UNIX}
  DeleteFile(ChannelName); // left over by a crash
  {$ENDIF}
  FServer := TSimpleIPCServer.Create(nil);
  FServer.ServerID := ChannelName;
  FServer.Global := True;
  try
    FServer.StartServer;
  except
    on Exception do
    begin
      FreeAndNil(FServer); // the app still works, but cannot be restored remotely
      Exit;
    end;
  end;
  FTimer := TTimer.Create(nil);
  FTimer.Interval := PollInterval;
  FTimer.OnTimer := @Poll;
end;

procedure TSingletonApplication.Poll(Sender: TObject);
begin
  while FServer.PeekMessage(0, True) do
    case FServer.MsgType of
      ShowKind:
        if Assigned(FOnShow) then
          FOnShow(Self);
      TextKind:
        if Assigned(FOnMessage) then
          FOnMessage(FServer.StringMessage);
    end;
end;

function TSingletonApplication.Send(AKind: Integer; const AText: string): Boolean;
var
  Client: TSimpleIPCClient;
  Attempt: Integer;
begin
  Result := False;
  Client := TSimpleIPCClient.Create(nil);
  try
    Client.ServerID := ChannelName;
    try
      { The primary copy may still be starting. }
      Attempt := 0;
      while not Client.ServerRunning do
      begin
        Inc(Attempt);
        if Attempt > ConnectAttempts then
          Exit;
        Sleep(AttemptDelay);
      end;
      {$IFDEF WINDOWS}
      AllowSetForegroundWindow(LongWord(-1));
      {$ENDIF}
      Client.Connect;
      Client.SendStringMessage(AKind, AText);
      Client.Disconnect;
      Result := True;
    except
      on Exception do
        Result := False;
    end;
  finally
    Client.Free;
  end;
end;

function TSingletonApplication.ShowRunning: Boolean;
begin
  Result := Send(ShowKind, '');
end;

function TSingletonApplication.SendMessage(const AMessage: string): Boolean;
begin
  Result := Send(TextKind, AMessage);
end;

end.
