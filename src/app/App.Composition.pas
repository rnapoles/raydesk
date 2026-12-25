unit App.Composition;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Classes, Contnrs, App.Settings, App.ServerCore,
  Domain.Entry, Domain.EntryQuery, UI.MainForm, UI.HistoryForm;

type
  { Composition root of the desktop application. }
  TApplicationComposition = class
  private
    FSettings: TAppSettings;
    FCore: TServerCore;
    FForm: TMainForm;
    procedure RestoreArchive;
    procedure HistoryRequested(Sender: TObject);
  public
    { The settings stay owned by the caller. }
    constructor Create(ASettings: TAppSettings);
    destructor Destroy; override;
    procedure Attach(AForm: TMainForm);
  end;

implementation

constructor TApplicationComposition.Create(ASettings: TAppSettings);
begin
  inherited Create;
  FSettings := ASettings;
  FCore := TServerCore.Create(FSettings);
end;

destructor TApplicationComposition.Destroy;
begin
  FCore.Free;
  inherited Destroy;
end;

procedure TApplicationComposition.RestoreArchive;
var
  Query: TEntryQuery;
  Found: TFPObjectList;
  I: Integer;
begin
  if FCore.History = nil then
    Exit;
  Query := TEntryQuery.Create;
  try
    Query.ArchivedOnly := True;
    Query.Limit := 1000;
    try
      Found := FCore.History.Find(Query);
    except
      on Exception do
        Exit;
    end;
    try
      Found.OwnsObjects := False; // the store takes the entries over
      for I := Found.Count - 1 downto 0 do
        FCore.Store.Restore(TEntry(Found[I]));
    finally
      Found.Free;
    end;
  finally
    Query.Free;
  end;
end;

procedure TApplicationComposition.HistoryRequested(Sender: TObject);
var
  History: THistoryForm;
begin
  History := THistoryForm.CreateFor(FForm, FCore.History, FCore.Store);
  try
    History.ShowModal;
  finally
    History.Free;
  end;
end;

procedure TApplicationComposition.Attach(AForm: TMainForm);
begin
  FForm := AForm;
  RestoreArchive;
  if FCore.History <> nil then
    AForm.OnHistory := @HistoryRequested;
  FCore.Start(AForm);
  AForm.Connect(FCore);
end;

end.
