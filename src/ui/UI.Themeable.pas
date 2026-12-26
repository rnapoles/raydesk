unit UI.Themeable;

{$mode objfpc}{$H+}

interface

type
  { A control that must refresh cached colours when the theme changes. }
  IThemeable = interface
    ['{5C0E6B0A-3B51-4C43-9C55-0E9C36B4A020}']
    procedure ApplyTheme;
  end;

implementation

end.
