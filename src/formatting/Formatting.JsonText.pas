unit Formatting.JsonText;

{$mode objfpc}{$H+}

interface

uses
  SysUtils;

type
  { The fpjson scanner of FPC 3.2.2 corrupts consecutive \u escapes, so they are
    decoded to UTF-8 before parsing. }
  TJsonText = class
  private
    class function ReadCode(const AText: string; AStart: SizeInt; out ACode: Cardinal): Boolean;
    class function ToUtf8(ACode: Cardinal): string;
  public
    class function DecodeEscapes(const AJson: string): string;
  end;

implementation

{ Reads "\uXXXX" at AStart. }
class function TJsonText.ReadCode(const AText: string; AStart: SizeInt;
  out ACode: Cardinal): Boolean;
var
  Value: LongInt;
begin
  Result := (Copy(AText, AStart, 2) = '\u') and (AStart + 5 <= Length(AText))
    and TryStrToInt('$' + Copy(AText, AStart + 2, 4), Value);
  if Result then
    ACode := Value;
end;

class function TJsonText.ToUtf8(ACode: Cardinal): string;
begin
  if ACode < $80 then
    Result := Chr(ACode)
  else if ACode < $800 then
    Result := Chr($C0 or (ACode shr 6)) + Chr($80 or (ACode and $3F))
  else if ACode < $10000 then
    Result := Chr($E0 or (ACode shr 12)) + Chr($80 or ((ACode shr 6) and $3F)) +
      Chr($80 or (ACode and $3F))
  else
    Result := Chr($F0 or (ACode shr 18)) + Chr($80 or ((ACode shr 12) and $3F)) +
      Chr($80 or ((ACode shr 6) and $3F)) + Chr($80 or (ACode and $3F));
end;

class function TJsonText.DecodeEscapes(const AJson: string): string;
var
  I, Size: SizeInt;
  Code, Low_: Cardinal;
  Output: TStringBuilder;
begin
  if Pos('\u', AJson) = 0 then
    Exit(AJson);
  Output := TStringBuilder.Create;
  try
    I := 1;
    while I <= Length(AJson) do
    begin
      if AJson[I] <> '\' then
      begin
        Output.Append(AJson[I]);
        Inc(I);
        Continue;
      end;
      Size := 2; // any other escape, including an escaped backslash
      if ReadCode(AJson, I, Code) then
      begin
        Size := 6;
        if (Code >= $D800) and (Code <= $DBFF) and ReadCode(AJson, I + 6, Low_)
          and (Low_ >= $DC00) and (Low_ <= $DFFF) then
        begin
          Code := $10000 + ((Code - $D800) shl 10) + (Low_ - $DC00);
          Size := 12;
        end;
        { Characters that JSON requires to stay escaped are left alone. }
        if (Code >= $20) and (Code <> Ord('"')) and (Code <> Ord('\'))
          and ((Code < $D800) or (Code > $DFFF)) then
          Output.Append(ToUtf8(Code))
        else
          Output.Append(Copy(AJson, I, Size));
      end
      else
        Output.Append(Copy(AJson, I, Size));
      Inc(I, Size);
    end;
    Result := Output.ToString;
  finally
    Output.Free;
  end;
end;

end.
