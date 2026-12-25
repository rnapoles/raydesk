unit App.Settings;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, IniFiles, App.Paths;

type
  { Defaults, overridden by the ini file, then by command line arguments. }
  TAppSettings = class
  public
    Port: Word;
    AllowRemote: Boolean;
    DatabaseFile: string;  // empty disables persistence
    RetentionDays: Integer; // 0 keeps everything
    constructor Create(const AFileName: string);
  end;

implementation

constructor TAppSettings.Create(const AFileName: string);
var
  Ini: TIniFile;
  Value: Integer;
begin
  inherited Create;
  Ini := TIniFile.Create(AFileName);
  try
    Value := Ini.ReadInteger('server', 'port', 23517);
    if (Value < 1) or (Value > 65535) then
      Value := 23517;
    Port := Value;
    AllowRemote := Ini.ReadBool('server', 'allow_remote', False);
    DatabaseFile := Ini.ReadString('history', 'database', TAppPaths.DatabaseFile);
    RetentionDays := Ini.ReadInteger('history', 'retention_days', 0);
  finally
    Ini.Free;
  end;
end;

end.
