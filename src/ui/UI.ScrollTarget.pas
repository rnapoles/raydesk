unit UI.ScrollTarget;

{$mode objfpc}{$H+}

interface

uses
  Controls;

type
  TScrollAxis = (saVertical, saHorizontal);

  { Something that scrolls and can have its native scrollbars replaced. }
  IScrollTarget = interface
    ['{5C0E6B0A-3B51-4C43-9C55-0E9C36B4A021}']
    function Control: TControl;
    { Space taken inside the control by a native scrollbar of that axis. }
    function NativeSize(AAxis: TScrollAxis): Integer;
    { APage units are visible out of ATotal, starting at APosition. }
    procedure Metrics(AAxis: TScrollAxis; out ATotal, APage, APosition: Integer);
    procedure ScrollTo(AAxis: TScrollAxis; APosition: Integer);
  end;

implementation

end.
