unit UI.ListScrollTarget;

{$mode objfpc}{$H+}

interface

uses
  Math, Controls, StdCtrls, UI.ScrollTarget;

type
  { Scrolls an owner-drawn list by items. }
  TListScrollTarget = class(TInterfacedObject, IScrollTarget)
  private
    FList: TCustomListBox;
  public
    constructor Create(AList: TCustomListBox);
    function Control: TControl;
    function NativeSize(AAxis: TScrollAxis): Integer;
    procedure Metrics(AAxis: TScrollAxis; out ATotal, APage, APosition: Integer);
    procedure ScrollTo(AAxis: TScrollAxis; APosition: Integer);
  end;

implementation

type
  TListAccess = class(TCustomListBox);

constructor TListScrollTarget.Create(AList: TCustomListBox);
begin
  inherited Create;
  FList := AList;
end;

function TListScrollTarget.Control: TControl;
begin
  Result := FList;
end;

function TListScrollTarget.NativeSize(AAxis: TScrollAxis): Integer;
begin
  Result := 0;
  if (AAxis = saVertical) and FList.HandleAllocated then
    Result := Max(0, FList.Width - FList.ClientWidth);
end;

procedure TListScrollTarget.Metrics(AAxis: TScrollAxis; out ATotal, APage,
  APosition: Integer);
begin
  ATotal := 0;
  APage := 0;
  APosition := 0;
  if AAxis <> saVertical then
    Exit;
  ATotal := FList.Items.Count;
  APage := Max(1, FList.ClientHeight div TListAccess(FList).ItemHeight);
  APosition := FList.TopIndex;
end;

procedure TListScrollTarget.ScrollTo(AAxis: TScrollAxis; APosition: Integer);
begin
  if AAxis = saVertical then
    FList.TopIndex := APosition;
end;

end.
