program RayDesk;

{$mode objfpc}{$H+}

uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  Interfaces, Forms, App.Composition, UI.MainForm;

var
  Composition: TApplicationComposition;
  MainForm: TMainForm;

begin
  Application.Title := 'RayDesk';
  Application.Scaled := True;
  Application.Initialize;
  Composition := TApplicationComposition.Create;
  try
    Application.CreateForm(TMainForm, MainForm);
    Composition.Attach(MainForm);
    Application.Run;
  finally
    Composition.Free;
  end;
end.
