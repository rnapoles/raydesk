unit Images.HttpSource;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, StrUtils, Contnrs, Images.Source, Images.Download;

type
  { http and https addresses, downloaded in the background and cached.
    Use from the UI thread only. }
  THttpSource = class(TInterfacedObject, IImageSource)
  private
    FDownloads: TFPObjectList;
    FReported: Integer;
    function Find(const AUrl: string): TImageDownload;
    procedure Trim;
  public
    constructor Create;
    destructor Destroy; override;
    function Accepts(const AUrl: string): Boolean;
    function TryLoad(const AUrl: string; out AData: TBytes): Boolean;
    function Revision: Integer;
  end;

implementation

const
  CacheCapacity = 200;

constructor THttpSource.Create;
begin
  inherited Create;
  FDownloads := TFPObjectList.Create(True);
end;

destructor THttpSource.Destroy;
begin
  FDownloads.Free;
  inherited Destroy;
end;

function THttpSource.Accepts(const AUrl: string): Boolean;
begin
  Result := AnsiStartsText('http://', AUrl) or AnsiStartsText('https://', AUrl);
end;

function THttpSource.Find(const AUrl: string): TImageDownload;
var
  I: Integer;
begin
  for I := 0 to FDownloads.Count - 1 do
    if TImageDownload(FDownloads[I]).Url = AUrl then
      Exit(TImageDownload(FDownloads[I]));
  Result := nil;
end;

{ Running downloads are kept, so that closing one never blocks the window. }
procedure THttpSource.Trim;
var
  I: Integer;
begin
  I := 0;
  while (FDownloads.Count > CacheCapacity) and (I < FDownloads.Count) do
    if TImageDownload(FDownloads[I]).Finished then
      FDownloads.Delete(I)
    else
      Inc(I);
end;

function THttpSource.TryLoad(const AUrl: string; out AData: TBytes): Boolean;
var
  Download: TImageDownload;
begin
  AData := nil;
  Download := Find(AUrl);
  if Download = nil then
  begin
    Trim;
    FDownloads.Add(TImageDownload.Create(AUrl));
    Exit(False);
  end;
  if Download.Finished then
    AData := Download.Data;
  Result := Length(AData) > 0;
end;

function THttpSource.Revision: Integer;
var
  I: Integer;
begin
  for I := 0 to FDownloads.Count - 1 do
    if TImageDownload(FDownloads[I]).TakeCompletion then
      Inc(FReported);
  Result := FReported;
end;

end.
