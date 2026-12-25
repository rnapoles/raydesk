unit App.ArgumentParser;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, LazUTF8, App.Settings, App.Paths, App.OptionError;

type
  { Parses "--name value" and "--name=value". It knows the server options that
    both programs accept; descendants add their own. }
  TArgumentParser = class
  private
    FSettings: TAppSettings;
    class function ConfigFile(const AArgs: array of string): string;
  protected
    function ToNumber(const AName, AValue: string; AMin, AMax: Int64): Int64;
    { True when the argument takes no value. }
    function IsFlag(const AName: string): Boolean; virtual;
    procedure ApplyFlag(const AName: string); virtual;
    procedure ApplyValue(const AName, AValue: string); virtual;
    { A first argument that is not an option. }
    procedure ApplyCommand(const AName: string); virtual;
  public
    ShowHelp: Boolean;
    ShowVersion: Boolean;
    constructor Create;
    destructor Destroy; override;
    procedure Parse(const AArgs: array of string);
    { The process arguments as UTF-8. }
    class function ProcessArguments: TStringArray;
    property Settings: TAppSettings read FSettings;
  end;

implementation

class function TArgumentParser.ProcessArguments: TStringArray;
var
  I: Integer;
begin
  Result := nil;
  SetLength(Result, ParamCount);
  for I := 1 to ParamCount do
    Result[I - 1] := ParamStrUTF8(I);
end;

{ --config must be known before the other arguments override the file. }
class function TArgumentParser.ConfigFile(const AArgs: array of string): string;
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

constructor TArgumentParser.Create;
begin
  inherited Create;
end;

destructor TArgumentParser.Destroy;
begin
  FSettings.Free;
  inherited Destroy;
end;

procedure TArgumentParser.Parse(const AArgs: array of string);
var
  I, Split: Integer;
  Name: string;
begin
  FreeAndNil(FSettings);
  FSettings := TAppSettings.Create(ConfigFile(AArgs));
  I := 0;
  while I <= High(AArgs) do
  begin
    Name := AArgs[I];
    Split := Pos('=', Name);
    if (I = 0) and (Pos('-', Name) <> 1) then
      ApplyCommand(Name)
    else if (Pos('--', Name) = 1) and (Split > 0) then
      ApplyValue(Copy(Name, 1, Split - 1), Copy(Name, Split + 1, MaxInt))
    else if IsFlag(Name) then
      ApplyFlag(Name)
    else
    begin
      if (Pos('-', Name) <> 1) or (I = High(AArgs)) then
        raise EOptionError.Create('Unknown argument or missing value: ' + Name);
      Inc(I);
      ApplyValue(Name, AArgs[I]);
    end;
    Inc(I);
  end;
end;

function TArgumentParser.IsFlag(const AName: string): Boolean;
begin
  case AName of
    '-h', '--help', '-v', '--version', '--allow-remote', '--no-db': Result := True;
  else
    Result := False;
  end;
end;

procedure TArgumentParser.ApplyFlag(const AName: string);
begin
  case AName of
    '-h', '--help': ShowHelp := True;
    '-v', '--version': ShowVersion := True;
    '--allow-remote': FSettings.AllowRemote := True;
    '--no-db': FSettings.DatabaseFile := '';
  end;
end;

function TArgumentParser.ToNumber(const AName, AValue: string;
  AMin, AMax: Int64): Int64;
begin
  if not TryStrToInt64(AValue, Result) or (Result < AMin) or (Result > AMax) then
    raise EOptionError.CreateFmt('%s expects a number from %d to %d', [AName, AMin, AMax]);
end;

procedure TArgumentParser.ApplyValue(const AName, AValue: string);
begin
  if AValue = '' then
    raise EOptionError.Create(AName + ' needs a value');
  case AName of
    '-p', '--port': FSettings.Port := ToNumber(AName, AValue, 1, 65535);
    '--db': FSettings.DatabaseFile := AValue;
    '--config': ; // already applied
    '--retention-days': FSettings.RetentionDays := ToNumber(AName, AValue, 0, 36500);
  else
    raise EOptionError.Create('Unknown option: ' + AName);
  end;
end;

procedure TArgumentParser.ApplyCommand(const AName: string);
begin
  raise EOptionError.Create('Unknown argument: ' + AName);
end;

end.
