program RayDeskCli;

{$mode objfpc}{$H+}

uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  {$IFDEF WINDOWS}Windows,{$ENDIF}
  SysUtils, LazUTF8, Cli.Command, Cli.Options, Cli.ServeCommand,
  Cli.ListCommand, Cli.DeleteCommand;

const
  Version = '1.1.0';
  Usage =
    'Usage: raydesk-cli [command] [options]' + LineEnding +
    LineEnding +
    'Commands:' + LineEnding +
    '  serve (default)  receive ray() data and print it' + LineEnding +
    '  list             list stored entries (--limit, default 50)' + LineEnding +
    '  show             print stored entries in full, e.g. show --id 12' + LineEnding +
    '  delete           delete stored entries' + LineEnding +
    LineEnding +
    'Server:' + LineEnding +
    '  -p, --port N          listening port (23517)' + LineEnding +
    '  --allow-remote        accept non-loopback clients (no authentication)' + LineEnding +
    '  --pause MODE          continue (default), stop or ask' + LineEnding +
    '  --quiet               print one line per entry' + LineEnding +
    '  --retention-days N    delete unarchived entries older than N days' + LineEnding +
    '  --no-db               do not store anything' + LineEnding +
    LineEnding +
    'General:' + LineEnding +
    '  --db FILE             SQLite database' + LineEnding +
    '  --config FILE         ini file read before the arguments' + LineEnding +
    '  --json                one JSON object per line' + LineEnding +
    '  --no-color            plain output' + LineEnding +
    '  -h, --help, -v, --version' + LineEnding +
    LineEnding +
    'Filters (list, show, delete):' + LineEnding +
    '  --search TEXT  --type NAME  --project NAME  --screen NAME  --color NAME' + LineEnding +
    '  --since YYYY-MM-DD  --before YYYY-MM-DD  --older-than DAYS' + LineEnding +
    '  --id N[,N]  --archived  --keep-archived' + LineEnding +
    'Delete only:' + LineEnding +
    '  --yes (required unless --id)  --all';

function Arguments: TStringArray;
var
  I: Integer;
begin
  Result := nil;
  SetLength(Result, ParamCount);
  for I := 1 to ParamCount do
    Result[I - 1] := ParamStrUTF8(I);
end;

function CreateCommand(AOptions: TCliOptions): ICliCommand;
var
  List: TListCommand;
begin
  case AOptions.Command of
    'serve': Result := TServeCommand.Create(AOptions);
    'delete': Result := TDeleteCommand.Create(AOptions);
    'list', 'show':
      begin
        List := TListCommand.Create(AOptions);
        List.Detailed := AOptions.Command = 'show';
        Result := List;
      end;
  else
    raise EOptionError.Create('Unknown command: ' + AOptions.Command);
  end;
end;

function Run: Integer;
var
  Options: TCliOptions;
begin
  Options := TCliOptions.Create(Arguments);
  try
    Result := 0;
    if Options.ShowHelp then
      WriteLn(Usage)
    else if Options.ShowVersion then
      WriteLn('raydesk-cli ', Version)
    else
      Result := CreateCommand(Options).Execute;
  finally
    Options.Free;
  end;
end;

begin
  {$IFDEF WINDOWS}
  SetConsoleOutputCP(CP_UTF8);
  {$ENDIF}
  SetTextCodePage(Output, CP_UTF8);
  SetTextCodePage(StdErr, CP_UTF8);
  try
    ExitCode := Run;
  except
    on E: EOptionError do
    begin
      WriteLn(StdErr, E.Message, LineEnding, 'See raydesk-cli --help');
      ExitCode := 2;
    end;
    on E: Exception do
    begin
      WriteLn(StdErr, 'Error: ', E.Message);
      ExitCode := 1;
    end;
  end;
end.
