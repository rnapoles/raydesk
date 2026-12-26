unit UI.GridScrollTarget;

{$mode objfpc}{$H+}

interface

uses
  Controls, Grids, UI.ScrollTarget;

type
  { Scrolls a grid by rows and columns. The grid should have ScrollBars = ssNone. }
  TGridScrollTarget = class(TInterfacedObject, IScrollTarget)
  private
    FGrid: TCustomGrid;
  public
    constructor Create(AGrid: TCustomGrid);
    function Control: TControl;
    function NativeSize(AAxis: TScrollAxis): Integer;
    procedure Metrics(AAxis: TScrollAxis; out ATotal, APage, APosition: Integer);
    procedure ScrollTo(AAxis: TScrollAxis; APosition: Integer);
  end;

implementation

type
  TGridAccess = class(TCustomGrid);

constructor TGridScrollTarget.Create(AGrid: TCustomGrid);
begin
  inherited Create;
  FGrid := AGrid;
end;

function TGridScrollTarget.Control: TControl;
begin
  Result := FGrid;
end;

function TGridScrollTarget.NativeSize(AAxis: TScrollAxis): Integer;
begin
  Result := 0;
end;

procedure TGridScrollTarget.Metrics(AAxis: TScrollAxis; out ATotal, APage,
  APosition: Integer);
var
  Grid: TGridAccess;
  Last: Integer;
begin
  Grid := TGridAccess(FGrid);
  if AAxis = saVertical then
  begin
    ATotal := Grid.RowCount - Grid.FixedRows;
    Last := Grid.GCache.MaxTopLeft.Y - Grid.FixedRows;
    APosition := Grid.TopRow - Grid.FixedRows;
  end
  else
  begin
    ATotal := Grid.ColCount - Grid.FixedCols;
    Last := Grid.GCache.MaxTopLeft.X - Grid.FixedCols;
    APosition := Grid.LeftCol - Grid.FixedCols;
  end;
  APage := ATotal - Last;
end;

procedure TGridScrollTarget.ScrollTo(AAxis: TScrollAxis; APosition: Integer);
var
  Grid: TGridAccess;
begin
  Grid := TGridAccess(FGrid);
  if AAxis = saVertical then
    Grid.TopRow := APosition + Grid.FixedRows
  else
    Grid.LeftCol := APosition + Grid.FixedCols;
end;

end.
