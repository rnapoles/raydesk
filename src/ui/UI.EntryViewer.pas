unit UI.EntryViewer;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, StrUtils, ExtCtrls, LCLIntf, IpHtml, Images.Repository,
  UI.HtmlDataProvider;

type
  { HTML panel for entries: loads their images and opens links outside. }
  TEntryViewer = class(TIpHtmlPanel)
  private
    FImages: TImageRepository;
    FProvider: THtmlDataProvider;
    FPoll: TTimer;
    FShownHtml: string;
    FSeenImages: Integer;
    procedure Render;
    procedure PollImages(Sender: TObject);
    procedure LinkClicked(Sender: TObject);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    { ASourceFile is the PHP file; relative addresses start at its folder. }
    procedure Present(const AHtml: string; const ASourceFile: string = '');
  end;

implementation

uses
  Images.DataUriSource, Images.FileSource, Images.HttpSource;

constructor TEntryViewer.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FImages := TImageRepository.Create;
  FImages.Add(TDataUriSource.Create);
  FImages.Add(THttpSource.Create);
  FImages.Add(TFileSource.Create);
  FProvider := THtmlDataProvider.Create(Self, FImages);
  DataProvider := FProvider;
  OnHotClick := @LinkClicked;
  FPoll := TTimer.Create(Self);
  FPoll.Interval := 250;
  FPoll.OnTimer := @PollImages;
end;

destructor TEntryViewer.Destroy;
begin
  FPoll.Enabled := False;
  { The page refers to the provider, so it is cleared before the images go. }
  SetHtml(nil);
  DataProvider := nil;
  FImages.Free;
  inherited Destroy;
end;

procedure TEntryViewer.Present(const AHtml: string; const ASourceFile: string);
begin
  { Reloading only on change keeps the scroll position while data arrives. }
  if AHtml = FShownHtml then
    Exit;
  FShownHtml := AHtml;
  FProvider.BaseDirectory := ExtractFileDir(ASourceFile);
  Render;
end;

procedure TEntryViewer.Render;
begin
  FSeenImages := FImages.Revision;
  SetHtmlFromStr(FShownHtml);
end;

procedure TEntryViewer.PollImages(Sender: TObject);
begin
  if FImages.Revision <> FSeenImages then
    Render;
end;

{ Only web and mail links are opened: received data must not launch local files. }
procedure TEntryViewer.LinkClicked(Sender: TObject);
begin
  if AnsiStartsText('http://', HotURL) or AnsiStartsText('https://', HotURL) or
    AnsiStartsText('mailto:', HotURL) then
    LCLIntf.OpenURL(HotURL); // TIpHtmlPanel has its own OpenURL
end;

end.
