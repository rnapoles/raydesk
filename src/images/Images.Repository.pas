unit Images.Repository;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Images.Source;

type
  { Asks the first source that accepts an address. }
  TImageRepository = class
  private
    FSources: TInterfaceList;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Add(const ASource: IImageSource);
    function TryLoad(const AUrl: string; out AData: TBytes): Boolean;
    function Revision: Integer;
  end;

implementation

constructor TImageRepository.Create;
begin
  inherited Create;
  FSources := TInterfaceList.Create;
end;

destructor TImageRepository.Destroy;
begin
  FSources.Free;
  inherited Destroy;
end;

procedure TImageRepository.Add(const ASource: IImageSource);
begin
  FSources.Add(ASource);
end;

function TImageRepository.TryLoad(const AUrl: string; out AData: TBytes): Boolean;
var
  I: Integer;
  Source: IImageSource;
begin
  AData := nil;
  for I := 0 to FSources.Count - 1 do
  begin
    Source := FSources[I] as IImageSource;
    if Source.Accepts(AUrl) then
      Exit(Source.TryLoad(AUrl, AData));
  end;
  Result := False;
end;

function TImageRepository.Revision: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to FSources.Count - 1 do
    Inc(Result, (FSources[I] as IImageSource).Revision);
end;

end.
