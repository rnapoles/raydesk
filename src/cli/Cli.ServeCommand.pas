unit Cli.ServeCommand;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, App.ServerCore, Cli.Command, Cli.Options;

type
  TServeCommand = class(TInterfacedObject, ICliCommand)
  private
    FOptions: TCliOptions;
  public
    constructor Create(AOptions: TCliOptions);
    function Execute: Integer;
  end;

implementation

uses
  Cli.EntryPrinter, Cli.Signals, Cli.Interrupt;

constructor TServeCommand.Create(AOptions: TCliOptions);
begin
  inherited Create;
  FOptions := AOptions;
end;

function TServeCommand.Execute: Integer;
var
  Core: TServerCore;
  Reported: string;
  Printer: TEntryPrinter;
  I: Integer;
begin
  Core := TServerCore.Create(FOptions.Settings);
  try
    { The store's interface reference keeps the printer alive. }
    Printer := TEntryPrinter.Create(FOptions, Core.Store);
    Core.Store.Listener := Printer;
    WatchInterrupts;
    Core.Start(TConsoleSignals.Create);
    { Give the server thread a moment to report a busy port. }
    for I := 1 to 10 do
      if (Core.Failure = '') and not InterruptRequested then
        Sleep(30);
    Reported := '';
    if Core.Failure = '' then
      WriteLn(StdErr, Format('Listening on port %d. History: %s. Ctrl+C stops.',
        [FOptions.Settings.Port, BoolToStr((Core.History <> nil),
        FOptions.Settings.DatabaseFile, 'off')]));
    while not InterruptRequested and (Core.Failure = '') do
    begin
      if Core.StorageFailure <> Reported then
      begin
        Reported := Core.StorageFailure;
        if Reported <> '' then
          WriteLn(StdErr, 'History not saved: ', Reported);
      end;
      if Core.Pump = 0 then
        Sleep(50);
      Printer.FlushCounts(False);
    end;
    Printer.FlushCounts(True);
    Result := 0;
    if Core.Failure <> '' then
    begin
      WriteLn(StdErr, 'Server error: ', Core.Failure);
      Result := 1;
    end;
  finally
    Core.Free;
  end;
end;

end.
