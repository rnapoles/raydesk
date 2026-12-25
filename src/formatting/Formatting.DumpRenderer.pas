unit Formatting.DumpRenderer;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Formatting.Html;

type
  { Converts Symfony VarDumper HTML into the markup the viewer can colour. }
  TDumpRenderer = class
  private
    class function ColorOf(const ATag: string): string;
    class procedure Convert(const ATag: string; AClosers: TStrings;
      AOutput: TStringBuilder);
  public
    class function Render(const ADump: string): string;
  end;

implementation

class function TDumpRenderer.ColorOf(const ATag: string): string;
begin
  Result := '';
  if Pos('sf-dump-str', ATag) > 0 then Result := '#15803d'
  else if Pos('sf-dump-num', ATag) > 0 then Result := '#1d4ed8'
  else if Pos('sf-dump-const', ATag) > 0 then Result := '#c2410c'
  else if Pos('sf-dump-key', ATag) > 0 then Result := '#7c3aed'
  else if Pos('sf-dump-note', ATag) > 0 then Result := '#0f766e';
end;

{ Spans become font tags; every other tag is dropped. }
class procedure TDumpRenderer.Convert(const ATag: string; AClosers: TStrings;
  AOutput: TStringBuilder);
var
  Color: string;
begin
  if Pos('<span', ATag) = 1 then
  begin
    Color := ColorOf(ATag);
    if Color = '' then
      AClosers.Add('')
    else
    begin
      AOutput.Append('<font color="' + Color + '">');
      AClosers.Add('</font>');
    end;
  end
  else if (ATag = '</span>') and (AClosers.Count > 0) then
  begin
    AOutput.Append(AClosers[AClosers.Count - 1]);
    AClosers.Delete(AClosers.Count - 1);
  end;
end;

class function TDumpRenderer.Render(const ADump: string): string;
var
  Source: string;
  Closers: TStringList;
  Output: TStringBuilder;
  I, Finish: SizeInt;
begin
  Source := Trim(THtml.Sanitize(ADump));
  Closers := TStringList.Create;
  Output := TStringBuilder.Create;
  try
    I := 1;
    while I <= Length(Source) do
    begin
      Finish := I;
      if Source[I] = '<' then
      begin
        while (Finish < Length(Source)) and (Source[Finish] <> '>') do
          Inc(Finish);
        Convert(Copy(Source, I, Finish - I + 1), Closers, Output);
      end
      else
        Output.Append(Source[I]);
      I := Finish + 1;
    end;
    Result := THtml.Code(Output.ToString);
  finally
    Output.Free;
    Closers.Free;
  end;
end;

end.
