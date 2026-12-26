unit UI.DetailHeader;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Types, Controls, Graphics, Domain.Entry, UI.Theme, UI.Palette,
  UI.ShapePainter, UI.ThemedControl;

type
  { Title block of the selected entry. }
  TDetailHeader = class(TThemedControl)
  private
    FTitle, FSubtitle, FColorName: string;
  protected
    procedure Paint; override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure Describe(AEntry: TEntry);
  end;

implementation

constructor TDetailHeader.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Height := 62;
end;

procedure TDetailHeader.Describe(AEntry: TEntry);
var
  Title, Subtitle, ColorName: string;
begin
  Title := 'No entry selected';
  Subtitle := 'Choose an entry from the timeline';
  ColorName := '';
  if AEntry <> nil then
  begin
    Title := AEntry.Kind;
    if AEntry.Style.Caption <> '' then
      Title := AEntry.Style.Caption;
    Subtitle := AEntry.Kind + ' on ' + AEntry.Screen + ', received ' +
      FormatDateTime('hh:nn:ss', AEntry.ReceivedAt);
    ColorName := AEntry.Style.Color;
  end;
  if (Title = FTitle) and (Subtitle = FSubtitle) and (ColorName = FColorName) then
    Exit;
  FTitle := Title;
  FSubtitle := Subtitle;
  FColorName := ColorName;
  Invalidate;
end;

procedure TDetailHeader.Paint;
var
  Colors: TPalette;
  Start: Integer;
  Mark: TColor;
begin
  Colors := TTheme.Colors;
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := Colors.Surface;
  Canvas.FillRect(ClientRect);
  Start := 16;
  if FColorName <> '' then
  begin
    Mark := TTheme.ByName(FColorName);
    TShapePainter.RoundRect(Canvas, Rect(16, 14, 22, Height - 8), 3, Mark, Mark, Colors.Surface);
    Start := 34;
  end;
  Canvas.Brush.Style := bsClear;
  Canvas.Font := Font;
  Canvas.Font.Size := 14;
  Canvas.Font.Style := [fsBold];
  Canvas.Font.Color := Colors.Ink;
  Canvas.TextOut(Start, 12, FTitle);
  Canvas.Font := Font;
  Canvas.Font.Color := Colors.Muted;
  Canvas.TextOut(Start, 39, FSubtitle);
end;

end.
