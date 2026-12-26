unit Cli.PendingCounts;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  { A terminal cannot update a printed line, so each counter is held back until
    it stops changing. Entries keep the order in which counters first appeared. }
  TPendingCounts = class
  private
    FKeys: TStringList;
    FTexts: TStringList;
    FChangedAt: QWord;
    FQuietMs: QWord;
  public
    constructor Create(AQuietMs: QWord = 1000);
    destructor Destroy; override;
    procedure Put(const AKey, AText: string);
    { Returns the held texts once quiet, or immediately when forced. }
    function TryTake(AForce: Boolean; out AText: string): Boolean;
  end;

implementation

constructor TPendingCounts.Create(AQuietMs: QWord);
begin
  inherited Create;
  FQuietMs := AQuietMs;
  FKeys := TStringList.Create;
  FKeys.CaseSensitive := True;
  FTexts := TStringList.Create;
end;

destructor TPendingCounts.Destroy;
begin
  FTexts.Free;
  FKeys.Free;
  inherited Destroy;
end;

procedure TPendingCounts.Put(const AKey, AText: string);
var
  Index: Integer;
begin
  Index := FKeys.IndexOf(AKey);
  if Index < 0 then
  begin
    FKeys.Add(AKey);
    FTexts.Add(AText);
  end
  else
    FTexts[Index] := AText;
  FChangedAt := GetTickCount64;
end;

function TPendingCounts.TryTake(AForce: Boolean; out AText: string): Boolean;
var
  I: Integer;
begin
  AText := '';
  Result := (FKeys.Count > 0) and
    (AForce or (GetTickCount64 - FChangedAt >= FQuietMs));
  if not Result then
    Exit;
  for I := 0 to FTexts.Count - 1 do
    AText := AText + FTexts[I];
  FKeys.Clear;
  FTexts.Clear;
end;

end.
