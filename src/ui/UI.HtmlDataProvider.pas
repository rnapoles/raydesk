unit UI.HtmlDataProvider;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, StrUtils, Graphics, IpHtml, ipmsg, Images.Repository;

type
  { Gives TIpHtmlPanel the images and stylesheets referenced by a page. }
  THtmlDataProvider = class(TIpAbstractHtmlDataProvider)
  private
    FImages: TImageRepository;
    FBaseDirectory: string;
  protected
    function DoGetHtmlStream(const URL: string;
      PostData: TIpFormDataEntity): TStream; override;
    function DoCheckURL(const URL: string; var ContentType: string): Boolean; override;
    procedure DoLeave(Html: TIpHtml); override;
    procedure DoReference(const URL: string); override;
    procedure DoGetImage(Sender: TIpHtmlNode; const URL: string;
      var Picture: TPicture); override;
    function CanHandle(const URL: string): Boolean; override;
  private
    procedure KeepBackground(APicture: TPicture);
  public
    constructor Create(AOwner: TComponent; AImages: TImageRepository); reintroduce;
    function BuildURL(const OldURL, NewURL: string): string; override;
    function DoGetStream(const URL: string): TStream; override;
    { Folder against which relative addresses are resolved. }
    property BaseDirectory: string write FBaseDirectory;
  end;

implementation

constructor THtmlDataProvider.Create(AOwner: TComponent; AImages: TImageRepository);
begin
  inherited Create(AOwner);
  FImages := AImages;
end;

function THtmlDataProvider.BuildURL(const OldURL, NewURL: string): string;
var
  Path: string;
begin
  if AnsiStartsStr('//', NewURL) then
    Exit('https:' + NewURL);
  Path := NewURL;
  if AnsiStartsText('file://', Path) then
    Delete(Path, 1, Length('file://'));
  { Anything with a scheme or a drive letter, and rooted paths, stay as sent. }
  if (Path = '') or (Pos(':', Path) > 0) or (Path[1] in ['/', '\', '#']) or
    (FBaseDirectory = '') then
    Result := NewURL
  else
    Result := IncludeTrailingPathDelimiter(FBaseDirectory) + Path;
end;

function THtmlDataProvider.DoGetStream(const URL: string): TStream;
var
  Data: TBytes;
begin
  if not FImages.TryLoad(BuildURL('', URL), Data) then
    Exit(nil);
  Result := TBytesStream.Create(Data);
end;

{ The panel switches Transparent on, which by default hides every pixel that has
  the corner colour. Keying on an improbable colour leaves the image whole. }
procedure THtmlDataProvider.KeepBackground(APicture: TPicture);
var
  Image: TRasterImage;
begin
  if not (APicture.Graphic is TRasterImage) then
    Exit;
  Image := TRasterImage(APicture.Graphic);
  Image.TransparentColor := TColor($00FE01FD);
  Image.TransparentMode := tmFixed;
end;

procedure THtmlDataProvider.DoGetImage(Sender: TIpHtmlNode; const URL: string;
  var Picture: TPicture);
var
  Stream: TStream;
begin
  { A nil picture makes the panel draw its placeholder. }
  Picture := nil;
  Stream := DoGetStream(URL);
  if Stream = nil then
    Exit;
  try
    Picture := TPicture.Create;
    try
      Picture.LoadFromStream(Stream);
      KeepBackground(Picture);
    except
      on Exception do
        FreeAndNil(Picture); // not a supported image format
    end;
  finally
    Stream.Free;
  end;
end;

function THtmlDataProvider.DoGetHtmlStream(const URL: string;
  PostData: TIpFormDataEntity): TStream;
begin
  Result := nil; // the viewer never navigates away from an entry
end;

function THtmlDataProvider.DoCheckURL(const URL: string;
  var ContentType: string): Boolean;
begin
  ContentType := '';
  Result := False;
end;

{ Declining every link routes clicks to the panel's OnHotClick. }
function THtmlDataProvider.CanHandle(const URL: string): Boolean;
begin
  Result := False;
end;

procedure THtmlDataProvider.DoLeave(Html: TIpHtml);
begin
end;

procedure THtmlDataProvider.DoReference(const URL: string);
begin
end;

end.
