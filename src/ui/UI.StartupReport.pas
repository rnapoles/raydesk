unit UI.StartupReport;

{$mode objfpc}{$H+}

interface

uses
  Forms, LCLType;

type
  { Messages shown before there is a main window. }
  TStartupReport = class
  public
    class procedure Show(const AText: string; AIsError: Boolean);
  end;

implementation

{ Windows GUI programs have no console, so a dialog is used there. }
class procedure TStartupReport.Show(const AText: string; AIsError: Boolean);
{$IFDEF WINDOWS}
var
  Icon: LongInt;
begin
  if AIsError then
    Icon := MB_ICONERROR
  else
    Icon := MB_ICONINFORMATION;
  Application.MessageBox(PChar(AText), 'RayDesk', MB_OK or Icon);
end;
{$ELSE}
begin
  if AIsError then
    WriteLn(StdErr, AText)
  else
    WriteLn(AText);
end;
{$ENDIF}

end.
