unit Cli.Console;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, fpjson, Domain.Entry;

type
  { Terminal output helpers. }
  TConsole = class
  public
    { Drops control characters so received data cannot drive the terminal. }
    class function Safe(const AText: string): string;
    class function Header(AEntry: TEntry; AColored: Boolean): string;
    class function Json(AEntry: TEntry): string;
    class function SupportsColor: Boolean;
  end;

implementation

{$IFDEF UNIX}
uses
  termio;
{$ENDIF}

class function TConsole.SupportsColor: Boolean;
begin
  {$IFDEF UNIX}
  Result := IsATTY(1) = 1;
  {$ELSE}
  Result := False;
  {$ENDIF}
end;

class function TConsole.Safe(const AText: string): string;
var
  I: Integer;
begin
  Result := AText;
  for I := 1 to Length(Result) do
    if (Result[I] < ' ') and not (Result[I] in [#9, #10, #13]) or (Result[I] = #127) then
      Result[I] := '?';
  { UTF-8 encoded C1 controls (U+0080..U+009F) }
  for I := 1 to Length(Result) - 1 do
    if (Result[I] = #$C2) and (Result[I + 1] in [#$80..#$9F]) then
    begin
      Result[I] := '?';
      Result[I + 1] := '?';
    end;
end;

class function TConsole.Header(AEntry: TEntry; AColored: Boolean): string;
var
  Kind, Code: string;
begin
  Kind := Safe(AEntry.Kind);
  if AColored then
  begin
    case AEntry.Style.Color of
      'green': Code := '32';
      'orange': Code := '33';
      'red': Code := '31';
      'purple': Code := '35';
      'blue': Code := '34';
      'gray': Code := '90';
    else
      Code := '1';
    end;
    Kind := #27'[' + Code + 'm' + Kind + #27'[0m';
  end;
  Result := Format('#%d %s [%s] %s', [AEntry.Id,
    FormatDateTime('yyyy-mm-dd hh":"nn":"ss', AEntry.ReceivedAt), Kind,
    Safe(AEntry.Style.Caption)]);
  if AEntry.Style.Color <> '' then
    Result := Result + ' (' + Safe(AEntry.Style.Color) + ')';
end;

class function TConsole.Json(AEntry: TEntry): string;
var
  Item: TJSONObject;
begin
  Item := TJSONObject.Create;
  try
    Item.Add('event', 'entry');
    Item.Add('id', AEntry.Id);
    Item.Add('uuid', AEntry.Uuid);
    Item.Add('received_at', FormatDateTime('yyyy-mm-dd"T"hh":"nn":"ss', AEntry.ReceivedAt));
    Item.Add('type', AEntry.Kind);
    Item.Add('label', AEntry.Style.Caption);
    Item.Add('color', AEntry.Style.Color);
    Item.Add('screen', AEntry.Screen);
    Item.Add('project', AEntry.Project);
    Item.Add('file', AEntry.SourceFile);
    Item.Add('line', AEntry.SourceLine);
    Item.Add('text', AEntry.SearchText);
    Result := Item.AsJSON;
  finally
    Item.Free;
  end;
end;

end.
