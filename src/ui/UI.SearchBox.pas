unit UI.SearchBox;

{$mode objfpc}{$H+}

interface

uses
  Classes, Controls, Graphics, StdCtrls, LCLType, UI.Theme, UI.Palette,
  UI.ShapePainter, UI.ThemedControl;

type
  { Rounded search field with a magnifier and a clear button. Esc also clears. }
  TSearchBox = class(TThemedControl)
  private
    FEdit: TEdit;
    FOnChange: TNotifyEvent;
    function GetText: string;
    procedure EditChanged(Sender: TObject);
    procedure EditFocusChanged(Sender: TObject);
    procedure EditKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
  protected
    procedure Paint; override;
    procedure Resize; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure Activate;
    procedure ApplyTheme; override;
    property Text: string read GetText;
    property OnChange: TNotifyEvent write FOnChange;
  end;

implementation

const
  IconSpace = 38;
  ClearSpace = 34;

constructor TSearchBox.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FEdit := TEdit.Create(Self);
  FEdit.BorderStyle := bsNone;
  FEdit.TextHint := 'Search label, type, file or content  (Ctrl+F)';
  FEdit.OnChange := @EditChanged;
  FEdit.OnEnter := @EditFocusChanged;
  FEdit.OnExit := @EditFocusChanged;
  FEdit.OnKeyDown := @EditKeyDown;
  FEdit.Parent := Self;
  Height := 36;
  Cursor := crIBeam;
  ApplyTheme;
end;

procedure TSearchBox.ApplyTheme;
begin
  FEdit.Color := TTheme.Colors.Raised;
  FEdit.Font.Color := TTheme.Colors.Ink;
  Invalidate;
end;

function TSearchBox.GetText: string;
begin
  Result := FEdit.Text;
end;

procedure TSearchBox.Activate;
begin
  if FEdit.CanFocus then
    FEdit.SetFocus;
  FEdit.SelectAll;
end;

procedure TSearchBox.Resize;
var
  EditHeight: Integer;
begin
  inherited Resize;
  if FEdit = nil then
    Exit;
  EditHeight := FEdit.Height;
  FEdit.SetBounds(IconSpace, (Height - EditHeight) div 2,
    Width - IconSpace - ClearSpace, EditHeight);
end;

procedure TSearchBox.Paint;
var
  Colors: TPalette;
  Line: TColor;
  Middle, Cross: Integer;
begin
  Colors := TTheme.Colors;
  Line := Colors.ControlBorder;
  if Hovered then
    Line := Colors.Muted;
  if FEdit.Focused then
    Line := Colors.Accent;
  Canvas.Brush.Color := Colors.Surface;
  Canvas.FillRect(ClientRect);
  TShapePainter.RoundRect(Canvas, ClientRect, 10, Colors.Raised, Line, Colors.Surface);
  if FEdit.Focused then
    TShapePainter.RoundRect(Canvas, Classes.Rect(1, 1, Width - 1, Height - 1), 9,
      Colors.Raised, Line, Line);
  Middle := Height div 2;
  { Magnifier. }
  TShapePainter.RoundRect(Canvas, Classes.Rect(14, Middle - 7, 26, Middle + 5), 6,
    Colors.Raised, Colors.Muted, Colors.Raised);
  Canvas.Pen.Color := Colors.Muted;
  Canvas.Pen.Width := 2;
  Canvas.Line(24, Middle + 3, 29, Middle + 8);
  if FEdit.Text <> '' then
  begin
    Cross := Width - 17;
    Canvas.Line(Cross - 4, Middle - 4, Cross + 4, Middle + 4);
    Canvas.Line(Cross + 4, Middle - 4, Cross - 4, Middle + 4);
  end;
  Canvas.Pen.Width := 1;
end;

procedure TSearchBox.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  if X >= Width - ClearSpace then
    FEdit.Text := '';
  if FEdit.CanFocus then
    FEdit.SetFocus;
end;

procedure TSearchBox.MouseMove(Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseMove(Shift, X, Y);
  if (X >= Width - ClearSpace) and (FEdit.Text <> '') then
    Cursor := crHandPoint
  else
    Cursor := crIBeam;
end;

procedure TSearchBox.EditChanged(Sender: TObject);
begin
  Invalidate;
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TSearchBox.EditFocusChanged(Sender: TObject);
begin
  Invalidate;
end;

procedure TSearchBox.EditKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key <> VK_ESCAPE then
    Exit;
  FEdit.Text := '';
  Key := 0;
end;

end.
