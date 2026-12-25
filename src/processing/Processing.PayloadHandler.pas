unit Processing.PayloadHandler;

{$mode objfpc}{$H+}

interface

uses
  Processing.PayloadContext;

type
  IPayloadHandler = interface
    ['{5C0E6B0A-3B51-4C43-9C55-0E9C36B4A004}']
    { Returns True when the payload was consumed. }
    function Handle(const AContext: TPayloadContext): Boolean;
  end;

implementation

end.
