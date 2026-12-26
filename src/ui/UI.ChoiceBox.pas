unit UI.ChoiceBox;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Types, Controls, Graphics, Menus, LCLType, UI.Theme,
  UI.Palette, UI.Palettes, UI.ShapePainter, UI.ThemedControl;

type
  { Themed drop-down. Up and Down step through the values; Enter or Space opens
    the list. }
  TChoiceBox = class(TThemedControl)
  private
    FItems: TStringList;
    FItemIndex: Integer;
    FMenu: TPopupMenu;
    FOnChange: TNotifyEvent;
    procedure Choose(AIndex: Integer);
    procedure ItemClicked(Sender: TObject);
    procedure OpenList;
    function GetText: string;
    procedure SetItemIndex(AValue: Integer);
  protected
    procedure Paint; override;
    procedure Click; override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    property Items: TStringList read FItems;
    { Assigning does not raise OnChange. }
    property ItemIndex: Integer read FItemIndex write SetItemIndex;
    property Text: string read GetText;
    property OnChange: TNotifyEvent write FOnChange;
  end;

implementation

constructor TChoiceBox.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FItems := TStringList.Create;
  FItemIndex := -1;
  FMenu := TPopupMenu.Create(Self);
  Width := 170;
  Height := 36;
  TabStop := True;
  Cursor := crHandPoint;
end;

destructor TChoiceBox.Destroy;
begin
  FItems.Free;
  inherited Destroy;
end;

function TChoiceBox.GetText: string;
begin
  if (FItemIndex >= 0) and (FItemIndex < FItems.Count) then
    Result := FItems[FItemIndex]
  else
    Result := '';
end;

procedure TChoiceBox.SetItemIndex(AValue: Integer);
begin
  FItemIndex := AValue;
  Invalidate;
end;

procedure TChoiceBox.Choose(AIndex: Integer);
begin
  if (AIndex < 0) or (AIndex >= FItems.Count) or (AIndex = FItemIndex) then
    Exit;
  SetItemIndex(AIndex);
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TChoiceBox.ItemClicked(Sender: TObject);
begin
  Choose((Sender as TMenuItem).Tag);
end;

procedure TChoiceBox.OpenList;
var
  I: Integer;
  Item: TMenuItem;
  Origin: TPoint;
begin
  FMenu.Items.Clear;
  for I := 0 to FItems.Count - 1 do
  begin
    Item := TMenuItem.Create(FMenu);
    Item.Caption := FItems[I];
    Item.Tag := I;
    Item.Checked := I = FItemIndex;
    Item.OnClick := @ItemClicked;
    FMenu.Items.Add(Item);
  end;
  Origin := ClientToScreen(Point(0, Height));
  FMenu.PopUp(Origin.X, Origin.Y);
end;

procedure TChoiceBox.Click;
begin
  inherited Click;
  if CanFocus then
    SetFocus;
  OpenList;
end;

procedure TChoiceBox.Paint;
var
  Colors: TPalette;
  Line, Fill: TColor;
  Middle: Integer;
begin
  Colors := TTheme.Colors;
  Canvas.Brush.Color := Colors.Surface;
  Canvas.FillRect(ClientRect);
  Line := Colors.ControlBorder;
  if Focused then
    Line := Colors.Accent;
  Fill := TPalettes.Mix(Colors.Raised, Colors.Hover, Glow);
  TShapePainter.RoundRect(Canvas, ClientRect, 9, Fill, Line, Colors.Surface);
  if Focused then
    TShapePainter.RoundRect(Canvas, Classes.Rect(1, 1, Width - 1, Height - 1), 8, Fill,
      Line, Line);
  Canvas.Font := Font;
  Canvas.Font.Color := Colors.Ink;
  Canvas.Brush.Style := bsClear;
  Canvas.TextRect(Classes.Rect(12, 0, Width - 30, Height), 12,
    (Height - Canvas.TextHeight('A')) div 2, Text);
  Middle := Height div 2;
  Canvas.Pen.Color := Colors.Muted;
  Canvas.Pen.Width := 2;
  Canvas.Line(Width - 21, Middle - 2, Width - 17, Middle + 2);
  Canvas.Line(Width - 17, Middle + 2, Width - 13, Middle - 2);
  Canvas.Pen.Width := 1;
end;

procedure TChoiceBox.KeyDown(var Key: Word; Shift: TShiftState);
begin
  inherited KeyDown(Key, Shift);
  case Key of
    VK_UP: Choose(FItemIndex - 1);
    VK_DOWN: Choose(FItemIndex + 1);
    VK_SPACE, VK_RETURN: OpenList;
  else
    Exit;
  end;
  Key := 0;
end;

end.
