unit UI.SearchBox;

{$mode objfpc}{$H+}

interface

uses
  Classes, Controls, Graphics, StdCtrls, LCLType, UI.Theme, UI.ShapePainter;

type
  { Rounded search field with a magnifier and a clear button. Esc also clears. }
  TSearchBox = class(TCustomControl)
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
  FEdit.Color := TTheme.Field;
  FEdit.Font.Color := TTheme.Ink;
  FEdit.TextHint := 'Search label, type, file or content  (Ctrl+F)';
  FEdit.OnChange := @EditChanged;
  FEdit.OnEnter := @EditFocusChanged;
  FEdit.OnExit := @EditFocusChanged;
  FEdit.OnKeyDown := @EditKeyDown;
  FEdit.Parent := Self;
  Height := 36;
  Cursor := crIBeam;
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
  Line: TColor;
  Middle, Right_: Integer;
begin
  Line := TTheme.Border;
  if FEdit.Focused then
    Line := TTheme.Accent;
  Canvas.Brush.Color := TTheme.Surface;
  Canvas.FillRect(ClientRect);
  TShapePainter.RoundRect(Canvas, ClientRect, 10, TTheme.Field, Line, TTheme.Surface);
  Middle := Height div 2;
  { Magnifier. }
  TShapePainter.RoundRect(Canvas, Classes.Rect(14, Middle - 7, 26, Middle + 5), 6,
    TTheme.Field, TTheme.Muted, TTheme.Field);
  Canvas.Pen.Color := TTheme.Muted;
  Canvas.Pen.Width := 2;
  Canvas.Line(24, Middle + 3, 29, Middle + 8);
  if FEdit.Text <> '' then
  begin
    Right_ := Width - 17;
    Canvas.Line(Right_ - 4, Middle - 4, Right_ + 4, Middle + 4);
    Canvas.Line(Right_ + 4, Middle - 4, Right_ - 4, Middle + 4);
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
