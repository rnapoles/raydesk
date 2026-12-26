unit App.Settings;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, IniFiles, App.Paths;

type
  { Defaults, overridden by the ini file, then by command line arguments. }
  TAppSettings = class
  private
    FFileName: string;
  public
    Port: Word;
    AllowRemote: Boolean;
    DatabaseFile: string;  // empty disables persistence
    RetentionDays: Integer; // 0 keeps everything
    AllowMultiple: Boolean;
    DarkMode: Boolean;
    constructor Create(const AFileName: string);
    { Writes only this key, so command line overrides are never persisted. }
    procedure SaveAllowMultiple(AValue: Boolean);
    procedure SaveDarkMode(AValue: Boolean);
  private
    procedure SaveFlag(const ASection, AKey: string; AValue: Boolean);
  end;

implementation

constructor TAppSettings.Create(const AFileName: string);
var
  Ini: TIniFile;
  Value: Integer;
begin
  inherited Create;
  FFileName := AFileName;
  Ini := TIniFile.Create(AFileName);
  try
    Value := Ini.ReadInteger('server', 'port', 23517);
    if (Value < 1) or (Value > 65535) then
      Value := 23517;
    Port := Value;
    AllowRemote := Ini.ReadBool('server', 'allow_remote', False);
    DatabaseFile := Ini.ReadString('history', 'database', TAppPaths.DatabaseFile);
    RetentionDays := Ini.ReadInteger('history', 'retention_days', 0);
    AllowMultiple := Ini.ReadBool('app', 'allow_multiple', False);
    DarkMode := Ini.ReadBool('app', 'dark_mode', False);
  finally
    Ini.Free;
  end;
end;

procedure TAppSettings.SaveFlag(const ASection, AKey: string; AValue: Boolean);
var
  Ini: TIniFile;
begin
  ForceDirectories(ExtractFilePath(ExpandFileName(FFileName)));
  Ini := TIniFile.Create(FFileName);
  try
    Ini.WriteBool(ASection, AKey, AValue);
    Ini.UpdateFile;
  finally
    Ini.Free;
  end;
end;

procedure TAppSettings.SaveAllowMultiple(AValue: Boolean);
begin
  SaveFlag('app', 'allow_multiple', AValue);
  AllowMultiple := AValue;
end;

procedure TAppSettings.SaveDarkMode(AValue: Boolean);
begin
  SaveFlag('app', 'dark_mode', AValue);
  DarkMode := AValue;
end;

end.
