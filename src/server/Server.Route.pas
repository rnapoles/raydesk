unit Server.Route;

{$mode objfpc}{$H+}

interface

uses
  fphttpserver;

type
  IRoute = interface
    ['{5C0E6B0A-3B51-4C43-9C55-0E9C36B4A006}']
    function Matches(const AMethod, APath: string): Boolean;
    procedure Handle(const APath: string; ARequest: TFPHTTPConnectionRequest;
      AResponse: TFPHTTPConnectionResponse);
  end;

implementation

end.
