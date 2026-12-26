unit Images.Source;

{$mode objfpc}{$H+}

interface

uses
  SysUtils;

const
  MaxImageBytes = 10 * 1024 * 1024;

type
  { Supplies the raw bytes behind one kind of image address. }
  IImageSource = interface
    ['{5C0E6B0A-3B51-4C43-9C55-0E9C36B4A010}']
    function Accepts(const AUrl: string): Boolean;
    { Returns False while the data is unavailable, including still loading. }
    function TryLoad(const AUrl: string; out AData: TBytes): Boolean;
    { Increases when data that was unavailable arrives. }
    function Revision: Integer;
  end;

implementation

end.
