unit Domain.LockRegistry;

{$mode objfpc}{$H+}

interface

type
  { Execution locks created by ray()->pause(). Implementations are thread-safe. }
  ILockRegistry = interface
    ['{5C0E6B0A-3B51-4C43-9C55-0E9C36B4A001}']
    procedure Open(const AName: string);
    procedure Resume(const AName: string);
    procedure Abort(const AName: string);
    procedure State(const AName: string; out AActive, AStop: Boolean);
  end;

implementation

end.
