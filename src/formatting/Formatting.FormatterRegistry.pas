unit Formatting.FormatterRegistry;

{$mode objfpc}{$H+}

interface

uses
  Classes, fpjson, Domain.Entry, Formatting.EntryFormatter;

type
  { The first registered formatter that supports a type wins. }
  TFormatterRegistry = class
  private
    FItems: TInterfaceList;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Add(const AFormatter: IEntryFormatter);
    procedure Apply(const AType: string; AContent: TJSONObject; AEntry: TEntry);
  end;

implementation

uses
  SysUtils, LazUTF8, Formatting.Html;

constructor TFormatterRegistry.Create;
begin
  inherited Create;
  FItems := TInterfaceList.Create;
end;

destructor TFormatterRegistry.Destroy;
begin
  FItems.Free;
  inherited Destroy;
end;

procedure TFormatterRegistry.Add(const AFormatter: IEntryFormatter);
begin
  FItems.Add(AFormatter);
end;

procedure TFormatterRegistry.Apply(const AType: string; AContent: TJSONObject;
  AEntry: TEntry);
var
  I: Integer;
  Formatter: IEntryFormatter;
begin
  for I := 0 to FItems.Count - 1 do
  begin
    Formatter := FItems[I] as IEntryFormatter;
    if not Formatter.Supports(AType) then
      Continue;
    Formatter.Apply(AType, AContent, AEntry);
    if AEntry.SearchText = '' then
      AEntry.SearchText := THtml.ToText(AEntry.BodyHtml);
    if AEntry.Summary = '' then
      AEntry.Summary := AEntry.SearchText;
    AEntry.Summary := UTF8Copy(Trim(StringReplace(StringReplace(AEntry.Summary,
      #13, '', [rfReplaceAll]), #10, ' ', [rfReplaceAll])), 1, 200);
    Exit;
  end;
end;

end.
