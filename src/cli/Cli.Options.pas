unit Cli.Options;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, DateUtils, App.ArgumentParser, App.OptionError, Domain.EntryQuery;

type
  TPauseMode = (pmContinue, pmStop, pmAsk);

  { "command [options]": the server options plus output, pause and filters. }
  TCliOptions = class(TArgumentParser)
  private
    FQuery: TEntryQuery;
    function ToDate(const AName, AValue: string): TDateTime;
  protected
    function IsFlag(const AName: string): Boolean; override;
    procedure ApplyFlag(const AName: string); override;
    procedure ApplyValue(const AName, AValue: string); override;
    procedure ApplyCommand(const AName: string); override;
  public
    Command: string;
    Pause: TPauseMode;
    Quiet: Boolean;
    Json: Boolean;
    NoColor: Boolean;
    All: Boolean;
    Yes: Boolean;
    constructor Create;
    destructor Destroy; override;
    property Query: TEntryQuery read FQuery;
  end;

implementation

constructor TCliOptions.Create;
begin
  inherited Create;
  FQuery := TEntryQuery.Create;
  Command := 'serve';
end;

destructor TCliOptions.Destroy;
begin
  FQuery.Free;
  inherited Destroy;
end;

procedure TCliOptions.ApplyCommand(const AName: string);
begin
  Command := AName;
end;

function TCliOptions.IsFlag(const AName: string): Boolean;
begin
  case AName of
    '--quiet', '--json', '--no-color', '--all', '--yes', '--archived',
    '--keep-archived':
      Result := True;
  else
    Result := inherited IsFlag(AName);
  end;
end;

procedure TCliOptions.ApplyFlag(const AName: string);
begin
  case AName of
    '--quiet': Quiet := True;
    '--json': Json := True;
    '--no-color': NoColor := True;
    '--all': All := True;
    '--yes': Yes := True;
    '--archived': FQuery.ArchivedOnly := True;
    '--keep-archived': FQuery.KeepArchived := True;
  else
    inherited ApplyFlag(AName);
  end;
end;

function TCliOptions.ToDate(const AName, AValue: string): TDateTime;
begin
  if (Length(AValue) <> 10) or not TryEncodeDate(StrToIntDef(Copy(AValue, 1, 4), 0),
    StrToIntDef(Copy(AValue, 6, 2), 0), StrToIntDef(Copy(AValue, 9, 2), 0), Result) then
    raise EOptionError.Create(AName + ' expects a date as YYYY-MM-DD');
end;

procedure TCliOptions.ApplyValue(const AName, AValue: string);
var
  Part: string;
begin
  { An empty filter would widen a delete, so it is rejected. }
  if AValue = '' then
    raise EOptionError.Create(AName + ' needs a value');
  case AName of
    '--pause':
      case AValue of
        'continue': Pause := pmContinue;
        'stop': Pause := pmStop;
        'ask': Pause := pmAsk;
      else
        raise EOptionError.Create('--pause expects continue, stop or ask');
      end;
    '--search': FQuery.Text := AValue;
    '--type': FQuery.Kind := AValue;
    '--project': FQuery.Project := AValue;
    '--screen': FQuery.Screen := AValue;
    '--color': FQuery.Color := AValue;
    '--since': FQuery.Since := ToDate(AName, AValue);
    '--before': FQuery.Before := ToDate(AName, AValue);
    '--older-than': FQuery.Before := IncDay(Now, -ToNumber(AName, AValue, 0, 36500));
    '--limit': FQuery.Limit := ToNumber(AName, AValue, 1, 1000000);
    '--id':
      for Part in AValue.Split([',']) do
        FQuery.AddId(ToNumber(AName, Part, 1, High(Int64)));
  else
    inherited ApplyValue(AName, AValue);
  end;
end;

end.
