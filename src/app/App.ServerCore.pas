unit App.ServerCore;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, DateUtils, App.Settings, Domain.EntryStore, Domain.LockRegistry,
  Domain.EntryQuery, Domain.EntryWriter, Domain.EntryHistory,
  Formatting.FormatterRegistry, Processing.RequestProcessor,
  Processing.UiSignals, Processing.EntryFactory, Server.MessageQueue, Server.MessageSink, Server.Router,
  Server.ServerThread;

type
  { The server pipeline without any user interface, shared by GUI and CLI. }
  TServerCore = class
  private
    FSettings: TAppSettings;
    FLocks: ILockRegistry;
    FSink: IMessageSink;
    FQueue: TMessageQueue;
    FStore: TEntryStore;
    FFormatters: TFormatterRegistry;
    FFactory: TEntryFactory;
    FProcessor: TRequestProcessor;
    FServer: TServerThread;
    FHistory: IEntryHistory;
    FStorageFailure: string;
    FNextPurge: TDateTime;
    procedure OpenHistory;
    procedure BuildFormatters;
    function BuildRouter: TRouter;
    procedure PurgeExpired;
    function GetFailure: string;
    function GetStorageFailure: string;
  public
    { The settings stay owned by the caller. }
    constructor Create(ASettings: TAppSettings);
    destructor Destroy; override;
    procedure Start(const ASignals: IUiSignals);
    { Queues a request body as if a client had sent it. }
    procedure Post(const ABody: string);
    { Processes queued requests on the calling thread; returns how many. }
    function Pump(ALimit: Integer = 50): Integer;
    property Store: TEntryStore read FStore;
    { nil when persistence is disabled or unavailable. }
    property History: IEntryHistory read FHistory;
    property Settings: TAppSettings read FSettings;
    { Why the server is not listening, or empty. }
    property Failure: string read GetFailure;
    property StorageFailure: string read GetStorageFailure;
  end;

implementation

uses
  Formatting.TextFormatter, Formatting.TableFormatter,
  Formatting.StackFormatter, Formatting.QueryFormatter,
  Formatting.MailFormatter, Formatting.TimingFormatter,
  Formatting.GenericFormatter, Processing.ModifierHandler,
  Processing.WindowHandler, Processing.ContentHandler, Processing.CountHandler, Server.LockTable,
  Server.IngestRoute, Server.LockRoute, Server.StaticRoute,
  Persistence.SqliteEntryRepository;

constructor TServerCore.Create(ASettings: TAppSettings);
begin
  inherited Create;
  FSettings := ASettings;
  FLocks := TLockTable.Create;
  FQueue := TMessageQueue.Create;
  FSink := FQueue;
  FStore := TEntryStore.Create(FLocks);
  FFormatters := TFormatterRegistry.Create;
  BuildFormatters;
  FFactory := TEntryFactory.Create(FFormatters);
  FProcessor := TRequestProcessor.Create;
  OpenHistory;
end;

destructor TServerCore.Destroy;
begin
  FServer.Free;
  FProcessor.Free;
  FFactory.Free;
  FFormatters.Free;
  FStore.Free;
  inherited Destroy;
end;

procedure TServerCore.OpenHistory;
var
  Repository: TSqliteEntryRepository;
begin
  if FSettings.DatabaseFile = '' then
    Exit;
  try
    Repository := TSqliteEntryRepository.Create(FSettings.DatabaseFile);
    FHistory := Repository;
    FStore.Writer := Repository;
  except
    on E: Exception do
      FStorageFailure := E.Message;
  end;
end;

procedure TServerCore.BuildFormatters;
begin
  FFormatters.Add(TTextFormatter.Create);
  FFormatters.Add(TTableFormatter.Create);
  FFormatters.Add(TStackFormatter.Create);
  FFormatters.Add(TQueryFormatter.Create);
  FFormatters.Add(TMailFormatter.Create);
  FFormatters.Add(TTimingFormatter.Create);
  FFormatters.Add(TGenericFormatter.Create); // fallback, keep last
end;

function TServerCore.BuildRouter: TRouter;
begin
  Result := TRouter.Create(FSettings.AllowRemote);
  Result.Add(TStaticRoute.Create('/_availability_check', '{}', 404));
  Result.Add(TIngestRoute.Create(FSink, FLocks));
  Result.Add(TLockRoute.Create(FLocks));
  Result.Add(TStaticRoute.Create('/windows', '[]'));
  Result.Add(TStaticRoute.Create('/theme', '{"name":"light"}'));
end;

procedure TServerCore.Start(const ASignals: IUiSignals);
begin
  FProcessor.Add(TModifierHandler.Create(FStore));
  FProcessor.Add(TWindowHandler.Create(FStore, ASignals));
  FProcessor.Add(TCountHandler.Create(FStore, FFactory));
  FProcessor.Add(TContentHandler.Create(FStore, FFactory)); // fallback
  FServer := TServerThread.Create(FSettings.Port, BuildRouter);
end;

{ Applies the retention period, at start and then hourly. Archived entries stay. }
procedure TServerCore.PurgeExpired;
var
  Query: TEntryQuery;
begin
  if (FHistory = nil) or (FSettings.RetentionDays <= 0) or (Now < FNextPurge) then
    Exit;
  FNextPurge := IncHour(Now);
  Query := TEntryQuery.Create;
  try
    Query.Before := IncDay(Now, -FSettings.RetentionDays);
    Query.KeepArchived := True;
    try
      FHistory.Delete(Query);
    except
      on E: Exception do
        FStorageFailure := E.Message;
    end;
  finally
    Query.Free;
  end;
end;

procedure TServerCore.Post(const ABody: string);
begin
  FSink.Push(ABody);
end;

function TServerCore.Pump(ALimit: Integer): Integer;
var
  Body: string;
begin
  PurgeExpired;
  Result := 0;
  while (Result < ALimit) and FQueue.TryPop(Body) do
  begin
    try
      FProcessor.Process(Body);
    except
      on Exception do ; // an unreadable request is dropped
    end;
    Inc(Result);
  end;
end;

function TServerCore.GetFailure: string;
begin
  Result := '';
  if FServer <> nil then
    Result := FServer.Failure;
end;

function TServerCore.GetStorageFailure: string;
begin
  Result := FStorageFailure;
  if Result = '' then
    Result := FStore.StorageError;
end;

end.
