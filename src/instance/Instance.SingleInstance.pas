unit Instance.SingleInstance;

{$mode objfpc}{$H+}

interface

uses
  Classes;

type
  TInstanceMessageEvent = procedure(const AMessage: string) of object;

  { One running copy of an application, and the way to talk to it. }
  ISingleInstance = interface
    ['{5C0E6B0A-3B51-4C43-9C55-0E9C36B4A010}']
    { True when another copy is running and this one should not start. }
    function IsRunning: Boolean;
    { Asks the running copy to restore its window. }
    function ShowRunning: Boolean;
    { Delivers a text to the running copy. }
    function SendMessage(const AMessage: string): Boolean;
    { Starts receiving requests; does nothing unless this is the primary copy. }
    procedure Listen(AOnShow: TNotifyEvent; AOnMessage: TInstanceMessageEvent);
  end;

implementation

end.
