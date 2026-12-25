unit Server.MessageSink;

{$mode objfpc}{$H+}

interface

type
  IMessageSink = interface
    ['{5C0E6B0A-3B51-4C43-9C55-0E9C36B4A005}']
    procedure Push(const AMessage: string);
  end;

implementation

end.
