unit Images.DataUriSource;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, StrUtils, base64, Images.Source;

type
  { data:image/...;base64,... addresses. }
  TDataUriSource = class(TInterfacedObject, IImageSource)
  public
    function Accepts(const AUrl: string): Boolean;
    function TryLoad(const AUrl: string; out AData: TBytes): Boolean;
    function Revision: Integer;
  end;

implementation

function TDataUriSource.Accepts(const AUrl: string): Boolean;
begin
  Result := AnsiStartsText('data:', AUrl);
end;

function TDataUriSource.TryLoad(const AUrl: string; out AData: TBytes): Boolean;
var
  Start: SizeInt;
  Decoded: string;
begin
  AData := nil;
  Start := Pos(';base64,', AUrl);
  if (Start = 0) or (Length(AUrl) > MaxImageBytes * 2) then
    Exit(False);
  try
    Decoded := DecodeStringBase64(Copy(AUrl, Start + Length(';base64,'), MaxInt));
  except
    on Exception do
      Exit(False);
  end;
  SetLength(AData, Length(Decoded));
  if Decoded <> '' then
    Move(Decoded[1], AData[0], Length(Decoded));
  Result := Decoded <> '';
end;

function TDataUriSource.Revision: Integer;
begin
  Result := 0;
end;

end.
