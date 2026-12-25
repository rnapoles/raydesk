unit Cli.HistoryCommand;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Domain.EntryHistory, Cli.Command, Cli.Options, App.OptionError;

type
  { Base of the commands that work on the stored history. }
  THistoryCommand = class(TInterfacedObject, ICliCommand)
  private
    function Open: IEntryHistory;
  protected
    FOptions: TCliOptions;
    function Run(const AHistory: IEntryHistory): Integer; virtual; abstract;
  public
    constructor Create(AOptions: TCliOptions);
    function Execute: Integer;
  end;

implementation

uses
  Persistence.SqliteEntryRepository;

constructor THistoryCommand.Create(AOptions: TCliOptions);
begin
  inherited Create;
  FOptions := AOptions;
end;

function THistoryCommand.Open: IEntryHistory;
begin
  if FOptions.Settings.DatabaseFile = '' then
    raise EOptionError.Create('This command needs a database');
  if not FileExists(FOptions.Settings.DatabaseFile) then
    raise EOptionError.Create('No history at ' + FOptions.Settings.DatabaseFile);
  Result := TSqliteEntryRepository.Create(FOptions.Settings.DatabaseFile);
end;

function THistoryCommand.Execute: Integer;
begin
  Result := Run(Open);
end;

end.
