unit App.Paths;

{$mode objfpc}{$H+}

interface

uses
  SysUtils;

type
  { Locations shared by the GUI and the CLI, whatever the executable is called. }
  TAppPaths = class
  public
    class function SettingsFile: string;
    class function DatabaseFile: string;
  end;

implementation

function ProductName: string;
begin
  Result := 'RayDesk';
end;

class function TAppPaths.SettingsFile: string;
begin
  Result := GetAppConfigDir(False) + 'raydesk.ini';
end;

class function TAppPaths.DatabaseFile: string;
begin
  Result := GetAppConfigDir(False) + 'history.sqlite';
end;

initialization
  OnGetApplicationName := @ProductName;

end.
