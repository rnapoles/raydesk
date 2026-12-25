unit App.GuiArgumentParser;

{$mode objfpc}{$H+}

interface

uses
  App.ArgumentParser;

type
  { The desktop app also has to let through what the platform passes to it. }
  TGuiArgumentParser = class(TArgumentParser)
  public
    Multiple: Boolean;
    MessageText: string;
  protected
    function IsFlag(const AName: string): Boolean; override;
    procedure ApplyFlag(const AName: string); override;
    procedure ApplyValue(const AName, AValue: string); override;
  end;

implementation

function TGuiArgumentParser.IsFlag(const AName: string): Boolean;
begin
  { macOS Finder adds a process serial number. }
  Result := (Pos('-psn_', AName) = 1) or (AName = '-m') or (AName = '--multiple')
    or inherited IsFlag(AName);
end;

procedure TGuiArgumentParser.ApplyFlag(const AName: string);
begin
  if (AName = '-m') or (AName = '--multiple') then
    Multiple := True
  else
    inherited ApplyFlag(AName);
end;

procedure TGuiArgumentParser.ApplyValue(const AName, AValue: string);
begin
  { The X display is consumed by the GTK widget set. }
  if (AName = '--display') or (AName = '-display') then
    Exit;
  if (AName = '--message') and (AValue <> '') then
    MessageText := AValue
  else
    inherited ApplyValue(AName, AValue);
end;

end.
