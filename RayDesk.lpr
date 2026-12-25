program RayDesk;

{$mode objfpc}{$H+}

uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  Interfaces, SysUtils, Forms, App.ArgumentParser, App.GuiArgumentParser,
  App.OptionError, App.Composition, UI.MainForm, UI.StartupReport;

const
  Version = '1.2.0';
  Usage =
    'Usage: RayDesk [options]' + LineEnding +
    LineEnding +
    '  -p, --port N          listening port (23517)' + LineEnding +
    '  --allow-remote        accept non-loopback clients (no authentication)' + LineEnding +
    '  --db FILE             SQLite database' + LineEnding +
    '  --no-db               do not store anything' + LineEnding +
    '  --retention-days N    delete unarchived entries older than N days' + LineEnding +
    '  --config FILE         ini file read before the arguments' + LineEnding +
    '  -h, --help, -v, --version';

procedure RunDesktop(AOptions: TArgumentParser);
var
  Composition: TApplicationComposition;
  MainForm: TMainForm;
begin
  Composition := TApplicationComposition.Create(AOptions.Settings);
  try
    Application.CreateForm(TMainForm, MainForm);
    Composition.Attach(MainForm);
    Application.Run;
  finally
    Composition.Free;
  end;
end;

var
  Options: TArgumentParser;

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
