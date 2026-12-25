unit Cli.Signals;

{$mode objfpc}{$H+}

interface

uses
  Processing.UiSignals, Cli.Console;

type
  { There is no window: only notifications have something to show. }
  TConsoleSignals = class(TInterfacedObject, IUiSignals)
  public
    procedure ShowApp;
    procedure HideApp;
    procedure Notify(const AText: string);
    procedure ScreenColor(const AColor: string);
  end;

implementation

procedure TConsoleSignals.ShowApp;
begin
end;

procedure TConsoleSignals.HideApp;
begin
end;

procedure TConsoleSignals.Notify(const AText: string);
begin
  WriteLn(StdErr, 'Notification: ', TConsole.Safe(AText));
end;

procedure TConsoleSignals.ScreenColor(const AColor: string);
begin
end;

end.
