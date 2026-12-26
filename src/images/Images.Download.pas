unit Images.Download;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fphttpclient, opensslsockets, openssl, Images.Source;

type
  { Downloads one image off the UI thread. Read Data only once Finished. }
  TImageDownload = class(TThread)
  private
    FUrl: string;
    FData: TBytes;
    FClient: TFPHTTPClient;
    FReported: Boolean;
    procedure LimitSize(Sender: TObject; const AContentLength, ACurrentPos: Int64);
  protected
    procedure Execute; override;
  public
    constructor Create(const AUrl: string);
    destructor Destroy; override;
    { True the first time it is called after the download has ended. }
    function TakeCompletion: Boolean;
    property Url: string read FUrl;
    { Empty when the download failed. }
    property Data: TBytes read FData;
  end;

implementation

constructor TImageDownload.Create(const AUrl: string);
begin
  inherited Create(True);
  FUrl := AUrl;
  FClient := TFPHTTPClient.Create(nil);
  FClient.AllowRedirect := True;
  FClient.ConnectTimeout := 5000;
  FClient.IOTimeout := 10000;
  FClient.AddHeader('User-Agent', 'RayDesk');
  FClient.OnDataReceived := @LimitSize;
  Start;
end;

destructor TImageDownload.Destroy;
begin
  Terminate;
  FClient.Terminate;
  WaitFor;
  FClient.Free;
  inherited Destroy;
end;

procedure TImageDownload.LimitSize(Sender: TObject; const AContentLength,
  ACurrentPos: Int64);
begin
  if (AContentLength > MaxImageBytes) or (ACurrentPos > MaxImageBytes) then
    Abort;
end;

function TImageDownload.TakeCompletion: Boolean;
begin
  Result := Finished and not FReported;
  if Result then
    FReported := True;
end;

procedure TImageDownload.Execute;
var
  Body: TMemoryStream;
begin
  Body := TMemoryStream.Create;
  try
    try
      FClient.Get(FUrl, Body);
      if (Body.Size > 0) and not Terminated then
      begin
        SetLength(FData, Body.Size);
        Move(Body.Memory^, FData[0], Body.Size);
      end;
    except
      on Exception do
        FData := nil;
    end;
  finally
    Body.Free;
  end;
end;

{$IF DEFINED(UNIX) AND NOT DEFINED(DARWIN)}
initialization
  { FPC 3.2.2 does not look for OpenSSL 3 by itself. }
  DLLVersions[2] := '.3';
{$ENDIF}

end.
