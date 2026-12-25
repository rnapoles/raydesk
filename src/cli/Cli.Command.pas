unit Cli.Command;

{$mode objfpc}{$H+}

interface

type
  ICliCommand = interface
    ['{5C0E6B0A-3B51-4C43-9C55-0E9C36B4A020}']
    { Returns the process exit code. }
    function Execute: Integer;
  end;

implementation

end.
