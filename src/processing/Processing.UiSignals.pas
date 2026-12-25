unit Processing.UiSignals;

{$mode objfpc}{$H+}

interface

type
  { Window-level requests coming from the client library. }
  IUiSignals = interface
    ['{5C0E6B0A-3B51-4C43-9C55-0E9C36B4A003}']
    procedure ShowApp;
    procedure HideApp;
    procedure Notify(const AText: string);
    procedure ScreenColor(const AColor: string);
  end;

implementation

end.
