unit App.Settings;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, IniFiles;

type
  { Read from raydesk.ini in the user configuration folder. }
  TAppSettings = class
  private
    FPort: Word;
    FAllowRemote: Boolean;
  public
    constructor Create(const AFileName: string);
    property Port: Word read FPort;
    property AllowRemote: Boolean read FAllowRemote;
  end;

implementation

constructor TAppSettings.Create(const AFileName: string);
var
  Ini: TIniFile;
begin
  inherited Create;
  Ini := TIniFile.Create(AFileName);
  try
    FPort := Ini.ReadInteger('server', 'port', 23517);
    FAllowRemote := Ini.ReadBool('server', 'allow_remote', False);
  finally
    Ini.Free;
  end;
end;

end.
