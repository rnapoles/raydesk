unit Server.MessageQueue;

{$mode objfpc}{$H+}

interface

uses
  Classes, SyncObjs, Server.MessageSink;

type
  { Hands request bodies from server threads to the UI thread without blocking. }
  TMessageQueue = class(TInterfacedObject, IMessageSink)
  private
    FLock: TCriticalSection;
    FItems: TStringList;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Push(const AMessage: string);
    function TryPop(out AMessage: string): Boolean;
  end;

implementation

constructor TMessageQueue.Create;
begin
  inherited Create;
  FLock := TCriticalSection.Create;
  FItems := TStringList.Create;
end;

destructor TMessageQueue.Destroy;
begin
  FItems.Free;
  FLock.Free;
  inherited Destroy;
end;

procedure TMessageQueue.Push(const AMessage: string);
begin
  FLock.Acquire;
  try
    FItems.Add(AMessage);
  finally
    FLock.Release;
  end;
end;

function TMessageQueue.TryPop(out AMessage: string): Boolean;
begin
  FLock.Acquire;
  try
    Result := FItems.Count > 0;
    if Result then
    begin
      AMessage := FItems[0];
      FItems.Delete(0);
    end;
  finally
    FLock.Release;
  end;
end;

end.
