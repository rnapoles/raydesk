unit UI.TabStrip;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, Graphics, UI.Theme;

type
  { Flat tab bar: one tab per screen plus the archive. }
  TTabStrip = class(TCustomControl)
  private
    FTabs: TStringList;
    FActive: Integer;
    FUnderline: TColor;
    FOnSelect: TNotifyEvent;
    function TabWidth(AIndex: Integer): Integer;
    procedure SetUnderline(AValue: TColor);
  protected
    procedure Paint; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure SetTabs(ATabs: TStrings; AActive: Integer);
    property Active: Integer read FActive;
    property Underline: TColor write SetUnderline;
    property OnSelect: TNotifyEvent write FOnSelect;
  end;

implementation

constructor TTabStrip.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FTabs := TStringList.Create;
  FUnderline := TTheme.Accent;
  Height := 38;
end;

destructor TTabStrip.Destroy;
begin
  FTabs.Free;
  inherited Destroy;
end;

procedure TTabStrip.SetUnderline(AValue: TColor);
begin
  FUnderline := AValue;
  Invalidate;
end;

procedure TTabStrip.SetTabs(ATabs: TStrings; AActive: Integer);
begin
  if (FActive = AActive) and FTabs.Equals(ATabs) then
    Exit;
  FTabs.Assign(ATabs);
  FActive := AActive;
  Invalidate;
end;

function TTabStrip.TabWidth(AIndex: Integer): Integer;
begin
  Result := Canvas.TextWidth(FTabs[AIndex]) + 32;
end;

procedure TTabStrip.Paint;
var
  I, Offset, Size: Integer;
begin
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := TTheme.Surface;
  Canvas.FillRect(ClientRect);
  Offset := 8;
  for I := 0 to FTabs.Count - 1 do
  begin
    Size := TabWidth(I);
    Canvas.Brush.Style := bsClear;
    if I = FActive then
      Canvas.Font.Color := TTheme.Ink
    else
      Canvas.Font.Color := TTheme.Muted;
    Canvas.TextOut(Offset + 16, (Height - Canvas.TextHeight('A')) div 2, FTabs[I]);
    Canvas.Brush.Style := bsSolid;
    if I = FActive then
    begin
      Canvas.Brush.Color := FUnderline;
      Canvas.FillRect(Offset + 8, Height - 3, Offset + Size - 8, Height);
    end;
    Inc(Offset, Size);
  end;
end;

procedure TTabStrip.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  I, Offset: Integer;
begin
  inherited MouseDown(Button, Shift, X, Y);
  Offset := 8;
  for I := 0 to FTabs.Count - 1 do
  begin
    if (X >= Offset) and (X < Offset + TabWidth(I)) then
    begin
      FActive := I;
      Invalidate;
      if Assigned(FOnSelect) then
        FOnSelect(Self);
      Exit;
    end;
    Inc(Offset, TabWidth(I));
  end;
end;

end.
