program RayDesk;

{$mode objfpc}{$H+}

uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  Interfaces, SysUtils, Forms, App.ArgumentParser, App.GuiArgumentParser,
  App.OptionError, App.Composition, Instance.SingleInstance,
  Instance.SingletonApplication, UI.MainForm, UI.StartupReport;

const
  Version = '1.4.0';
  Usage =
    'Usage: RayDesk [options]' + LineEnding +
    LineEnding +
    '  -p, --port N          listening port (23517)' + LineEnding +
    '  --allow-remote        accept non-loopback clients (no authentication)' + LineEnding +
    '  --db FILE             SQLite database' + LineEnding +
    '  --no-db               do not store anything' + LineEnding +
    '  --retention-days N    delete unarchived entries older than N days' + LineEnding +
    '  --config FILE         ini file read before the arguments' + LineEnding +
    '  -m, --multiple        start even if RayDesk is already running' + LineEnding +
    '  --message TEXT        show TEXT in the running window' + LineEnding +
    '  -h, --help, -v, --version';

{ Hands this launch over to the copy that is already running. }
procedure ForwardToRunning(const AApp: ISingleInstance; const AMessage: string);
var
  Delivered: Boolean;
begin
  if AMessage <> '' then
    Delivered := AApp.SendMessage(AMessage)
  else
    Delivered := AApp.ShowRunning;
  if not Delivered then
  begin
    TStartupReport.Show('RayDesk is running but did not answer.', True);
    ExitCode := 1;
  end;
end;

procedure RunDesktop(AOptions: TGuiArgumentParser);
var
  App: ISingleInstance;
  Composition: TApplicationComposition;
  MainForm: TMainForm;
begin
  App := TSingletonApplication.Create(GetAppConfigDir(False),
    AOptions.Multiple or AOptions.Settings.AllowMultiple);
  if App.IsRunning then
  begin
    ForwardToRunning(App, AOptions.MessageText);
    Exit;
  end;
  Composition := TApplicationComposition.Create(AOptions.Settings, App);
  try
    Application.CreateForm(TMainForm, MainForm);
    Composition.Attach(MainForm, AOptions.MessageText);
    Application.Run;
  finally
    Composition.Free;
  end;
end;

var
  Options: TGuiArgumentParser;

begin
  Application.Title := 'RayDesk';
  Application.Scaled := True;
  Application.Initialize;
  Options := TGuiArgumentParser.Create;
  try
    try
      Options.Parse(TArgumentParser.ProcessArguments);
      if Options.ShowHelp then
        TStartupReport.Show(Usage, False)
      else if Options.ShowVersion then
        TStartupReport.Show('RayDesk ' + Version, False)
      else
        RunDesktop(Options);
    except
      on E: EOptionError do
      begin
        TStartupReport.Show(E.Message + LineEnding + 'See RayDesk --help', True);
        ExitCode := 2;
      end;
    end;
  finally
    Options.Free;
  end;
end.
