unit Images.FileSource;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, StrUtils, Images.Source;

type
  { Local paths and file:// addresses. Network shares are refused, because
    opening one from received data could send credentials to a remote host. }
  TFileSource = class(TInterfacedObject, IImageSource)
  private
    function ToPath(const AUrl: string): string;
  public
    function Accepts(const AUrl: string): Boolean;
    function TryLoad(const AUrl: string; out AData: TBytes): Boolean;
    function Revision: Integer;
  end;

implementation

function TFileSource.Accepts(const AUrl: string): Boolean;
begin
  { A colon after the second character means another scheme; "C:" is a drive. }
  Result := AnsiStartsText('file:', AUrl) or (Pos(':', AUrl) <= 2) or
    ((AUrl <> '') and (AUrl[1] in ['/', '\']));
end;

function TFileSource.ToPath(const AUrl: string): string;
begin
  Result := AUrl;
  if AnsiStartsText('file://', Result) then
    Delete(Result, 1, Length('file://'));
  { file:///C:/image.png }
  if (Length(Result) > 2) and (Result[1] = '/') and (Result[3] = ':') then
    Delete(Result, 1, 1);
end;

function TFileSource.TryLoad(const AUrl: string; out AData: TBytes): Boolean;
var
  Path: string;
  Stream: TFileStream;
begin
  AData := nil;
  Path := ToPath(AUrl);
  if (Length(Path) > 1) and (Path[1] in ['/', '\']) and (Path[2] in ['/', '\']) then
    Exit(False); // network share
  if not FileExists(Path) then
    Exit(False);
  try
    Stream := TFileStream.Create(Path, fmOpenRead or fmShareDenyNone);
    try
      if (Stream.Size = 0) or (Stream.Size > MaxImageBytes) then
        Exit(False);
      SetLength(AData, Stream.Size);
      Stream.ReadBuffer(AData[0], Length(AData));
      Result := True;
    finally
      Stream.Free;
    end;
  except
    on EStreamError do
      Result := False;
  end;
end;

function TFileSource.Revision: Integer;
begin
  Result := 0;
end;

end.
