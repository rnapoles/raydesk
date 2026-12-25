unit Cli.DeleteCommand;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Domain.EntryHistory, Cli.HistoryCommand, Cli.Options, App.OptionError;

type
  TDeleteCommand = class(THistoryCommand)
  protected
    function Run(const AHistory: IEntryHistory): Integer; override;
  end;

implementation

function TDeleteCommand.Run(const AHistory: IEntryHistory): Integer;
var
  Total: Integer;
begin
  if not (FOptions.All or FOptions.Query.HasCriteria) then
    raise EOptionError.Create('Give a filter, --id, --older-than or --all');
  if FOptions.Query.Limit > 0 then
    raise EOptionError.Create('--limit does not apply to delete');
  Total := AHistory.Count(FOptions.Query);
  { Without --yes this is a preview, except for entries named by id. }
  if not FOptions.Yes and (Length(FOptions.Query.Ids) = 0) then
  begin
    WriteLn(Format('%d entries match. Add --yes to delete them.', [Total]));
    Exit(0);
  end;
  WriteLn(Format('Deleted %d entries', [AHistory.Delete(FOptions.Query)]));
  Result := 0;
end;

end.
