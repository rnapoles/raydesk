unit UI.HtmlScrollTarget;

{$mode objfpc}{$H+}

interface

uses
  Math, Controls, IpHtml, UI.ScrollTarget;

type
  { Scrolls the HTML viewer by pixels through its inner panel. }
  THtmlScrollTarget = class(TInterfacedObject, IScrollTarget)
  private
    FViewer: TIpHtmlPanel;
    function Inner: TIpHtmlInternalPanel;
  public
    constructor Create(AViewer: TIpHtmlPanel);
    function Control: TControl;
    function NativeSize(AAxis: TScrollAxis): Integer;
    procedure Metrics(AAxis: TScrollAxis; out ATotal, APage, APosition: Integer);
    procedure ScrollTo(AAxis: TScrollAxis; APosition: Integer);
  end;

implementation

type
  { The inner panel is a protected field of the frame. }
  TFrameAccess = class(TIpHtmlFrame);

constructor THtmlScrollTarget.Create(AViewer: TIpHtmlPanel);
begin
  inherited Create;
  FViewer := AViewer;
end;

function THtmlScrollTarget.Control: TControl;
begin
  Result := FViewer;
end;

{ Nil until a page has been loaded. }
function THtmlScrollTarget.Inner: TIpHtmlInternalPanel;
begin
  if FViewer.MasterFrame = nil then
    Result := nil
  else
    Result := TFrameAccess(FViewer.MasterFrame).HyperPanel;
end;

function THtmlScrollTarget.NativeSize(AAxis: TScrollAxis): Integer;
var
  Panel: TIpHtmlInternalPanel;
begin
  Result := 0;
  Panel := Inner;
  if (Panel = nil) or not Panel.HandleAllocated then
    Exit;
  if AAxis = saVertical then
    Result := Max(0, Panel.Width - Panel.ClientWidth)
  else
    Result := Max(0, Panel.Height - Panel.ClientHeight);
end;

procedure THtmlScrollTarget.Metrics(AAxis: TScrollAxis; out ATotal, APage,
  APosition: Integer);
var
  Panel: TIpHtmlInternalPanel;
begin
  ATotal := 0;
  APage := 0;
  APosition := 0;
  Panel := Inner;
  if Panel = nil then
    Exit;
  if AAxis = saVertical then
  begin
    ATotal := Panel.VScroll.Range;
    APage := Panel.ClientHeight;
    APosition := Panel.VScroll.Position;
  end
  else
  begin
    ATotal := Panel.HScroll.Range;
    APage := Panel.ClientWidth;
    APosition := Panel.HScroll.Position;
  end;
end;

procedure THtmlScrollTarget.ScrollTo(AAxis: TScrollAxis; APosition: Integer);
var
  Panel: TIpHtmlInternalPanel;
begin
  Panel := Inner;
  if Panel = nil then
    Exit;
  if AAxis = saVertical then
    Panel.VScroll.Position := APosition
  else
    Panel.HScroll.Position := APosition;
end;

end.
