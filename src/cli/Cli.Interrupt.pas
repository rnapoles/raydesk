unit Cli.Interrupt;

{$mode objfpc}{$H+}

interface

{ Turns Ctrl+C and termination requests into a flag for a clean shutdown. }
function InterruptRequested: Boolean;
procedure WatchInterrupts;

implementation

uses
  {$IFDEF UNIX}BaseUnix{$ELSE}Windows{$ENDIF};

var
  Requested: Boolean = False;

{$IFDEF UNIX}
procedure HandleSignal(ASignal: LongInt); cdecl;
begin
  Requested := True;
end;
{$ELSE}
function HandleControl(AControl: DWORD): BOOL; stdcall;
begin
  Requested := True;
  Result := True;
end;
{$ENDIF}

function InterruptRequested: Boolean;
begin
  Result := Requested;
end;

procedure WatchInterrupts;
begin
  {$IFDEF UNIX}
  FpSignal(SIGINT, @HandleSignal);
  FpSignal(SIGTERM, @HandleSignal);
  {$ELSE}
  SetConsoleCtrlHandler(@HandleControl, True);
  {$ENDIF}
end;

end.
