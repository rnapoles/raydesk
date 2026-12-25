unit App.Composition;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Forms, App.Settings, Domain.EntryStore, Domain.LockRegistry,
  Formatting.FormatterRegistry, Processing.RequestProcessor,
  Server.MessageQueue, Server.MessageSink, Server.Router, Server.ServerThread,
  UI.MainForm;

type
  { Composition root: the only place that knows the concrete classes. }
  TApplicationComposition = class
  private
    FSettings: TAppSettings;
    FLocks: ILockRegistry;
    FSink: IMessageSink;
    FQueue: TMessageQueue;
    FStore: TEntryStore;
    FFormatters: TFormatterRegistry;
    FProcessor: TRequestProcessor;
    FServer: TServerThread;
    procedure BuildFormatters;
    function BuildRouter: TRouter;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Attach(AForm: TMainForm);
  end;

implementation

uses
  Formatting.TextFormatter, Formatting.TableFormatter,
  Formatting.StackFormatter, Formatting.QueryFormatter,
  Formatting.MailFormatter, Formatting.TimingFormatter,
  Formatting.GenericFormatter, Processing.ModifierHandler,
  Processing.WindowHandler, Processing.ContentHandler, Server.LockTable,
  Server.IngestRoute, Server.LockRoute, Server.StaticRoute;

constructor TApplicationComposition.Create;
begin
  inherited Create;
  FSettings := TAppSettings.Create(GetAppConfigDir(False) + 'raydesk.ini');
  FLocks := TLockTable.Create;
  FQueue := TMessageQueue.Create;
  FSink := FQueue;
  FStore := TEntryStore.Create(FLocks);
  FFormatters := TFormatterRegistry.Create;
  BuildFormatters;
  FProcessor := TRequestProcessor.Create;
end;

destructor TApplicationComposition.Destroy;
begin
  FServer.Free;
  FProcessor.Free;
  FFormatters.Free;
  FStore.Free;
  FSettings.Free;
  inherited Destroy;
end;

procedure TApplicationComposition.BuildFormatters;
begin
  FFormatters.Add(TTextFormatter.Create);
  FFormatters.Add(TTableFormatter.Create);
  FFormatters.Add(TStackFormatter.Create);
  FFormatters.Add(TQueryFormatter.Create);
  FFormatters.Add(TMailFormatter.Create);
  FFormatters.Add(TTimingFormatter.Create);
  FFormatters.Add(TGenericFormatter.Create); // fallback, keep last
end;

function TApplicationComposition.BuildRouter: TRouter;
begin
  Result := TRouter.Create(FSettings.AllowRemote);
  Result.Add(TStaticRoute.Create('/_availability_check', '{}', 404));
  Result.Add(TIngestRoute.Create(FSink, FLocks));
  Result.Add(TLockRoute.Create(FLocks));
  Result.Add(TStaticRoute.Create('/windows', '[]'));
  Result.Add(TStaticRoute.Create('/theme', '{"name":"light"}'));
end;

procedure TApplicationComposition.Attach(AForm: TMainForm);
begin
  FProcessor.Add(TModifierHandler.Create(FStore));
  FProcessor.Add(TWindowHandler.Create(FStore, AForm));
  FProcessor.Add(TContentHandler.Create(FStore, FFormatters)); // fallback
  FServer := TServerThread.Create(FSettings.Port, BuildRouter);
  AForm.Connect(FStore, FQueue, FProcessor, FServer, FSettings.Port);
end;

end.
