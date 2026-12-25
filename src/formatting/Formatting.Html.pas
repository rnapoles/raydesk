unit Formatting.Html;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, StrUtils;

type
  { Stateless helpers for building and reading HTML fragments. }
  THtml = class
  public
    class function Escape(const AText: string): string;
    class function Sanitize(const AHtml: string): string;
    class function DecodeEntities(const AText: string): string;
    class function ToText(const AHtml: string): string;
    { Keeps the layout of an HTML fragment in a monospaced font. }
    class function Code(const AFragment: string): string;
    class function Color(const AColor, AHtml: string): string;
    class function Pre(const AText: string): string;
    class function Row(const AName, AValueHtml: string): string;
    class function Table(const ARows: string): string;
  end;

implementation

class function THtml.Escape(const AText: string): string;
begin
  Result := StringReplace(AText, '&', '&amp;', [rfReplaceAll]);
  Result := StringReplace(Result, '<', '&lt;', [rfReplaceAll]);
  Result := StringReplace(Result, '>', '&gt;', [rfReplaceAll]);
  Result := StringReplace(Result, '"', '&quot;', [rfReplaceAll]);
end;

function RemoveBlocks(const AHtml, ATag: string): string;
var
  Start, Finish: SizeInt;
  Lower: string;
begin
  Result := AHtml;
  repeat
    Lower := LowerCase(Result);
    Start := Pos('<' + ATag, Lower);
    if Start = 0 then
      Exit;
    Finish := PosEx('</' + ATag + '>', Lower, Start);
    if Finish = 0 then
      Delete(Result, Start, MaxInt)
    else
      Delete(Result, Start, Finish + Length(ATag) + 3 - Start);
  until False;
end;

{ Removes scripts and styles; the viewer supplies its own stylesheet. }
class function THtml.Sanitize(const AHtml: string): string;
begin
  Result := RemoveBlocks(RemoveBlocks(AHtml, 'script'), 'style');
end;

class function THtml.ToText(const AHtml: string): string;
var
  Source: string;
  I: SizeInt;
  InTag: Boolean;
  Builder: TStringBuilder;
begin
  Source := Sanitize(AHtml);
  Source := StringReplace(Source, '<br />', LineEnding, [rfReplaceAll, rfIgnoreCase]);
  Source := StringReplace(Source, '<br>', LineEnding, [rfReplaceAll, rfIgnoreCase]);
  Source := StringReplace(Source, '</tr>', LineEnding, [rfReplaceAll, rfIgnoreCase]);
  Source := StringReplace(Source, '</td>', ' ', [rfReplaceAll, rfIgnoreCase]);
  Source := StringReplace(Source, '</p>', LineEnding, [rfReplaceAll, rfIgnoreCase]);
  Builder := TStringBuilder.Create;
  try
    InTag := False;
    for I := 1 to Length(Source) do
      if Source[I] = '<' then
        InTag := True
      else if InTag and (Source[I] = '>') then
        InTag := False
      else if not InTag then
        Builder.Append(Source[I]);
    Result := Builder.ToString;
  finally
    Builder.Free;
  end;
  Result := Trim(DecodeEntities(Result));
end;

class function THtml.DecodeEntities(const AText: string): string;
begin
  Result := StringReplace(AText, '&nbsp;', ' ', [rfReplaceAll]);
  Result := StringReplace(Result, '&lt;', '<', [rfReplaceAll]);
  Result := StringReplace(Result, '&gt;', '>', [rfReplaceAll]);
  Result := StringReplace(Result, '&quot;', '"', [rfReplaceAll]);
  Result := StringReplace(Result, '&#039;', '''', [rfReplaceAll]);
  Result := StringReplace(Result, '&apos;', '''', [rfReplaceAll]);
  Result := StringReplace(Result, '&amp;', '&', [rfReplaceAll]);
end;

{ The viewer does not decode entities inside <pre>, so layout is kept with
  non-breaking spaces and line breaks instead. }
class function THtml.Code(const AFragment: string): string;
var
  I: SizeInt;
  InTag: Boolean;
  Builder: TStringBuilder;
begin
  Builder := TStringBuilder.Create;
  try
    InTag := False;
    for I := 1 to Length(AFragment) do
    begin
      if AFragment[I] = '<' then
        InTag := True;
      if InTag then
        Builder.Append(AFragment[I])
      else
        case AFragment[I] of
          ' ': Builder.Append('&nbsp;');
          #10: Builder.Append('<br>');
          #13: ;
        else
          Builder.Append(AFragment[I]);
        end;
      if AFragment[I] = '>' then
        InTag := False;
    end;
    Result := '<p><tt>' + Builder.ToString + '</tt></p>';
  finally
    Builder.Free;
  end;
end;

class function THtml.Color(const AColor, AHtml: string): string;
begin
  Result := '<font color="' + AColor + '">' + AHtml + '</font>';
end;

class function THtml.Pre(const AText: string): string;
begin
  Result := Code(Escape(AText));
end;

class function THtml.Row(const AName, AValueHtml: string): string;
begin
  Result := '<tr><td>' + Color('#7c3aed', Escape(AName)) + '</td><td>' + AValueHtml +
    '</td></tr>';
end;

class function THtml.Table(const ARows: string): string;
begin
  Result := '<table border="1" cellspacing="0" cellpadding="5" width="100%">' +
    ARows + '</table>';
end;

end.
