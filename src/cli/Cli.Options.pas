unit Cli.Options;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, DateUtils, App.Settings, Domain.EntryQuery;

type
  EOptionError = class(Exception);

  TPauseMode = (pmContinue, pmStop, pmAsk);

  { Parses "command --name value" or "--name=value" arguments. }
  TCliOptions = class
  private
    FSettings: TAppSettings;
    FQuery: TEntryQuery;
    function ToNumber(const AName, AValue: string; AMin, AMax: Int64): Int64;
    function ToDate(const AName, AValue: string): TDateTime;
    procedure ApplyFlag(const AName: string);
    procedure ApplyValue(const AName, AValue: string);
    function IsFlag(const AName: string): Boolean;
    class function ConfigFile(const AArgs: array of string): string;
  public
    Command: string;
    Pause: TPauseMode;
    Quiet: Boolean;
    Json: Boolean;
    NoColor: Boolean;
    All: Boolean;
    Yes: Boolean;
    ShowHelp: Boolean;
    ShowVersion: Boolean;
    constructor Create(const AArgs: array of string);
    destructor Destroy; override;
    property Settings: TAppSettings read FSettings;
    property Query: TEntryQuery read FQuery;
  end;

implementation

uses
  App.Paths;

{ --config must be known before the other arguments override the file. }
class function TCliOptions.ConfigFile(const AArgs: array of string): string;
var
  I: Integer;
begin
  Result := TAppPaths.SettingsFile;
  for I := 0 to High(AArgs) do
    if Pos('--config=', AArgs[I]) = 1 then
      Result := Copy(AArgs[I], 10, MaxInt)
    else if (AArgs[I] = '--config') and (I < High(AArgs)) then
      Result := AArgs[I + 1];
end;

constructor TCliOptions.Create(const AArgs: array of string);
var
  I, Split: Integer;
  Name, Value: string;
begin
  inherited Create;
  FSettings := TAppSettings.Create(ConfigFile(AArgs));
  FQuery := TEntryQuery.Create;
  Command := 'serve';
  I := 0;
  while I <= High(AArgs) do
  begin
    Name := AArgs[I];
    Split := Pos('=', Name);
    if (I = 0) and (Pos('-', Name) <> 1) then
      Command := Name
    else if (Pos('--', Name) = 1) and (Split > 0) then
      ApplyValue(Copy(Name, 1, Split - 1), Copy(Name, Split + 1, MaxInt))
    else if IsFlag(Name) then
      ApplyFlag(Name)
    else
    begin
      if (Pos('-', Name) <> 1) or (I = High(AArgs)) then
        raise EOptionError.Create('Unexpected argument or missing value: ' + Name);
      Inc(I);
      Value := AArgs[I];
      ApplyValue(Name, Value);
    end;
    Inc(I);
  end;
end;

destructor TCliOptions.Destroy;
begin
  FQuery.Free;
  FSettings.Free;
  inherited Destroy;
end;

function TCliOptions.IsFlag(const AName: string): Boolean;
begin
  case AName of
    '-h', '--help', '-v', '--version', '--allow-remote', '--no-db', '--quiet',
    '--json', '--no-color', '--all', '--yes', '--archived', '--keep-archived':
      Result := True;
  else
    Result := False;
  end;
end;

procedure TCliOptions.ApplyFlag(const AName: string);
begin
  case AName of
    '-h', '--help': ShowHelp := True;
    '-v', '--version': ShowVersion := True;
    '--allow-remote': FSettings.AllowRemote := True;
    '--no-db': FSettings.DatabaseFile := '';
    '--quiet': Quiet := True;
    '--json': Json := True;
    '--no-color': NoColor := True;
    '--all': All := True;
    '--yes': Yes := True;
    '--archived': FQuery.ArchivedOnly := True;
    '--keep-archived': FQuery.KeepArchived := True;
  end;
end;

function TCliOptions.ToNumber(const AName, AValue: string; AMin, AMax: Int64): Int64;
begin
  if not TryStrToInt64(AValue, Result) or (Result < AMin) or (Result > AMax) then
    raise EOptionError.CreateFmt('%s expects a number from %d to %d', [AName, AMin, AMax]);
end;

function TCliOptions.ToDate(const AName, AValue: string): TDateTime;
begin
  if (Length(AValue) <> 10) or not TryEncodeDate(StrToIntDef(Copy(AValue, 1, 4), 0),
    StrToIntDef(Copy(AValue, 6, 2), 0), StrToIntDef(Copy(AValue, 9, 2), 0), Result) then
    raise EOptionError.Create(AName + ' expects a date as YYYY-MM-DD');
end;

procedure TCliOptions.ApplyValue(const AName, AValue: string);
var
  Part: string;
begin
  { An empty filter would widen a delete, so it is rejected. }
  if AValue = '' then
    raise EOptionError.Create(AName + ' needs a value');
  case AName of
    '-p', '--port': FSettings.Port := ToNumber(AName, AValue, 1, 65535);
    '--db': FSettings.DatabaseFile := AValue;
    '--config': ; // already applied
    '--retention-days': FSettings.RetentionDays := ToNumber(AName, AValue, 0, 36500);
    '--pause':
      case AValue of
        'continue': Pause := pmContinue;
        'stop': Pause := pmStop;
        'ask': Pause := pmAsk;
      else
        raise EOptionError.Create('--pause expects continue, stop or ask');
      end;
    '--search': FQuery.Text := AValue;
    '--type': FQuery.Kind := AValue;
    '--project': FQuery.Project := AValue;
    '--screen': FQuery.Screen := AValue;
    '--color': FQuery.Color := AValue;
    '--since': FQuery.Since := ToDate(AName, AValue);
    '--before': FQuery.Before := ToDate(AName, AValue);
    '--older-than': FQuery.Before := IncDay(Now, -ToNumber(AName, AValue, 0, 36500));
    '--limit': FQuery.Limit := ToNumber(AName, AValue, 1, 1000000);
    '--id':
      for Part in AValue.Split([',']) do
        FQuery.AddId(ToNumber(AName, Part, 1, High(Int64)));
  else
    raise EOptionError.Create('Unknown option: ' + AName);
  end;
end;

end.
