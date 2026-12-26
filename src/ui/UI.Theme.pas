unit UI.Theme;

{$mode objfpc}{$H+}

interface

uses
  Classes, Graphics, ExtCtrls, UI.Palette, UI.Palettes;

type
  { The active appearance. Views subscribe to redraw while it changes. }
  TTheme = class
  private
    class var FColors, FFrom, FTo: TPalette;
    class var FDark: Boolean;
    class var FProgress: Single;
    class var FTimer: TTimer;
    class var FListeners: array of TNotifyEvent;
    class procedure Step(Sender: TObject);
    class procedure Publish;
  public
    const
      ColorNames: array[0..5] of string = ('green', 'orange', 'red', 'purple', 'blue', 'gray');
    class procedure Initialize;
    class procedure Finalize;
    class procedure SetDark(AValue, AAnimate: Boolean);
    class procedure Toggle;
    class procedure Subscribe(AListener: TNotifyEvent);
    class procedure Unsubscribe(AListener: TNotifyEvent);
    class function ByName(const AName: string): TColor;
    { 0 is fully light, 1 fully dark, and between while the colours fade. }
    class function Darkness: Single;
    class function Animating: Boolean;
    class property Colors: TPalette read FColors;
    class property IsDark: Boolean read FDark;
  end;

implementation

const
  FrameStep = 0.125;

type
  { TTimer needs a method of an instance. }
  TTicker = class(TComponent)
    procedure Tick(Sender: TObject);
  end;

var
  Ticker: TTicker;

procedure TTicker.Tick(Sender: TObject);
begin
  TTheme.Step(Sender);
end;

class procedure TTheme.Initialize;
begin
  FColors := TPalettes.Light;
  FTo := FColors;
  FProgress := 1;
end;

class procedure TTheme.Finalize;
begin
  FListeners := nil;
end;

class procedure TTheme.SetDark(AValue, AAnimate: Boolean);
begin
  if AValue = FDark then
    Exit;
  FDark := AValue;
  FFrom := FColors;
  if AValue then
    FTo := TPalettes.Dark
  else
    FTo := TPalettes.Light;
  if not AAnimate then
  begin
    FProgress := 1;
    FColors := FTo;
    Publish;
    Exit;
  end;
  if FTimer = nil then
  begin
    FTimer := TTimer.Create(Ticker);
    FTimer.Interval := 16;
    FTimer.OnTimer := @Ticker.Tick;
  end;
  FProgress := 0;
  FTimer.Enabled := True;
end;

class procedure TTheme.Toggle;
begin
  SetDark(not FDark, True);
end;

class procedure TTheme.Step(Sender: TObject);
begin
  FProgress := FProgress + FrameStep;
  if FProgress >= 1 then
  begin
    FProgress := 1;
    FTimer.Enabled := False;
  end;
  { Ease out: fast at first, settling gently. }
  FColors := TPalettes.Blend(FFrom, FTo, 1 - Sqr(1 - FProgress));
  Publish;
end;

class procedure TTheme.Publish;
var
  Listener: TNotifyEvent;
begin
  for Listener in FListeners do
    Listener(nil);
end;

class procedure TTheme.Subscribe(AListener: TNotifyEvent);
begin
  SetLength(FListeners, Length(FListeners) + 1);
  FListeners[High(FListeners)] := AListener;
end;

class procedure TTheme.Unsubscribe(AListener: TNotifyEvent);
var
  I, J: Integer;
begin
  for I := High(FListeners) downto 0 do
    if (TMethod(FListeners[I]).Code = TMethod(AListener).Code) and
      (TMethod(FListeners[I]).Data = TMethod(AListener).Data) then
    begin
      for J := I to High(FListeners) - 1 do
        FListeners[J] := FListeners[J + 1];
      SetLength(FListeners, Length(FListeners) - 1);
    end;
end;

class function TTheme.ByName(const AName: string): TColor;
begin
  case AName of
    'green': Result := FColors.Green;
    'orange': Result := FColors.Orange;
    'red': Result := FColors.Red;
    'purple': Result := FColors.Purple;
    'blue': Result := FColors.Blue;
    'gray': Result := FColors.Gray;
  else
    Result := FColors.Border;
  end;
end;

class function TTheme.Darkness: Single;
begin
  if FDark then
    Result := FProgress
  else
    Result := 1 - FProgress;
end;

class function TTheme.Animating: Boolean;
begin
  Result := FProgress < 1;
end;

initialization
  Ticker := TTicker.Create(nil);
  TTheme.Initialize;

finalization
  TTheme.Finalize;
  Ticker.Free;

end.
