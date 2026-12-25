unit Processing.RequestProcessor;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser, Formatting.JsonText,
  Processing.PayloadContext,
  Processing.PayloadHandler;

type
  { Decodes a request body and offers each payload to the handler chain. }
  TRequestProcessor = class
  private
    FHandlers: TInterfaceList;
    procedure Deliver(const AContext: TPayloadContext);
    function ChildObject(AParent: TJSONObject; const AName: string;
      AFallback: TJSONObject): TJSONObject;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Add(const AHandler: IPayloadHandler);
    procedure Process(const ABody: string);
  end;

implementation

constructor TRequestProcessor.Create;
begin
  inherited Create;
  FHandlers := TInterfaceList.Create;
end;

destructor TRequestProcessor.Destroy;
begin
  FHandlers.Free;
  inherited Destroy;
end;

procedure TRequestProcessor.Add(const AHandler: IPayloadHandler);
begin
  FHandlers.Add(AHandler);
end;

procedure TRequestProcessor.Deliver(const AContext: TPayloadContext);
var
  I: Integer;
begin
  for I := 0 to FHandlers.Count - 1 do
    if (FHandlers[I] as IPayloadHandler).Handle(AContext) then
      Exit;
end;

{ PHP encodes an empty array as [], so anything but an object is replaced. }
function TRequestProcessor.ChildObject(AParent: TJSONObject; const AName: string;
  AFallback: TJSONObject): TJSONObject;
begin
  if AParent.Find(AName) is TJSONObject then
    Result := TJSONObject(AParent.Find(AName))
  else
    Result := AFallback;
end;

procedure TRequestProcessor.Process(const ABody: string);
var
  Root, Payloads: TJSONData;
  Empty, Item: TJSONObject;
  Context: TPayloadContext;
  I: Integer;
begin
  Empty := TJSONObject.Create;
  Root := nil;
  try
    Root := GetJSON(TJsonText.DecodeEscapes(ABody));
    if not (Root is TJSONObject) then
      Exit;
    Payloads := TJSONObject(Root).Find('payloads');
    if not (Payloads is TJSONArray) then
      Exit;
    Context.Uuid := TJSONObject(Root).Get('uuid', '');
    Context.Project := ChildObject(TJSONObject(Root), 'meta', Empty).Get('project_name', '');
    for I := 0 to Payloads.Count - 1 do
      if Payloads.Items[I] is TJSONObject then
      begin
        Item := TJSONObject(Payloads.Items[I]);
        Context.PayloadType := Item.Get('type', '');
        Context.Content := ChildObject(Item, 'content', Empty);
        Context.Origin := ChildObject(Item, 'origin', Empty);
        try
          Deliver(Context);
        except
          { One malformed payload must not discard the rest of the request. }
          on Exception do ;
        end;
      end;
  finally
    Root.Free;
    Empty.Free;
  end;
end;

end.
