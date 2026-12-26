unit UI.ThinSplitter;

{$mode objfpc}{$H+}

interface

uses
  ExtCtrls, Graphics, UI.Theme;

type
  { Splitter drawn as a hairline instead of the native grip. }
  TThinSplitter = class(TSplitter)
  protected
    procedure Paint; override;
  end;

implementation

procedure TThinSplitter.Paint;
var
  Middle: Integer;
begin
  Canvas.Brush.Color := TTheme.Colors.Surface;
  Canvas.FillRect(ClientRect);
  Middle := Width div 2;
  Canvas.Brush.Color := TTheme.Colors.Border;
  Canvas.FillRect(Middle, 0, Middle + 1, Height);
end;

end.
