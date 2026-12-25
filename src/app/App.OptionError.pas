unit App.OptionError;

{$mode objfpc}{$H+}

interface

uses
  SysUtils;

type
  { A command line argument that cannot be accepted. }
  EOptionError = class(Exception);

implementation

end.
