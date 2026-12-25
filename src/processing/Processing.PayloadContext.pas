unit Processing.PayloadContext;

{$mode objfpc}{$H+}

interface

uses
  fpjson;

type
  { One payload of a request. The JSON objects are owned by the processor. }
  TPayloadContext = record
    Uuid: string;
    PayloadType: string;
    Project: string;
    Content: TJSONObject;
    Origin: TJSONObject;
  end;

implementation

end.
