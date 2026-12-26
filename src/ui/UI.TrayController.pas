unit UI.TrayController;

{$mode objfpc}{$H+}

interface

uses
  Classes, Forms, Menus, ExtCtrls, Graphics, UI.Theme;

type
  { Owns the tray icon and decides how the main window hides and returns. }
  TTrayController = class(TComponent)
  private
    FForm: TCustomForm;
    FIcon: TTrayIcon;
    FQuitting: Boolean;
    procedure BuildIcon;
    procedure BuildMenu;
    procedure AddItem(const ACaption: string; AHandler: TNotifyEvent);
    procedure ShowClicked(Sender: TObject);
    procedure QuitClicked(Sender: TObject);
  public
    constructor Create(AForm: TCustomForm); reintroduce;
    procedure Restore;
    { Returns False when no tray is available, leaving the window as it is. }
    function HideToTray: Boolean;
    procedure Balloon(const AText: string);
    property Quitting: Boolean read FQuitting;
  end;

implementation

constructor TTrayController.Create(AForm: TCustomForm);
begin
  inherited Create(AForm);
  FForm := AForm;
  FIcon := TTrayIcon.Create(Self);
  FIcon.Hint := 'RayDesk';
  FIcon.OnClick := @ShowClicked;
  BuildIcon;
  BuildMenu;
  FIcon.Show;
end;

procedure TTrayController.BuildIcon;
var
  Bitmap: TBitmap;
begin
  Bitmap := TBitmap.Create;
  try
    Bitmap.SetSize(24, 24);
    Bitmap.Canvas.Brush.Color := TTheme.Colors.Accent;
    Bitmap.Canvas.FillRect(0, 0, 24, 24);
    Bitmap.Canvas.Brush.Color := clWhite;
    Bitmap.Canvas.Ellipse(7, 7, 17, 17);
    FIcon.Icon.Assign(Bitmap);
    Application.Icon.Assign(FIcon.Icon);
  finally
    Bitmap.Free;
  end;
end;

procedure TTrayController.AddItem(const ACaption: string; AHandler: TNotifyEvent);
var
  Item: TMenuItem;
begin
  Item := TMenuItem.Create(FIcon.PopUpMenu);
  Item.Caption := ACaption;
  Item.OnClick := AHandler;
  FIcon.PopUpMenu.Items.Add(Item);
end;

procedure TTrayController.BuildMenu;
begin
  FIcon.PopUpMenu := TPopupMenu.Create(Self);
  AddItem('Show RayDesk', @ShowClicked);
  AddItem('Quit', @QuitClicked);
end;

procedure TTrayController.ShowClicked(Sender: TObject);
begin
  Restore;
end;

procedure TTrayController.QuitClicked(Sender: TObject);
begin
  FQuitting := True;
  FForm.Close;
end;

procedure TTrayController.Restore;
begin
  FForm.Show;
  FForm.WindowState := wsNormal;
  Application.Restore;
  FForm.BringToFront;
end;

function TTrayController.HideToTray: Boolean;
begin
  Result := FIcon.Visible;
  if Result then
    FForm.Hide;
end;

procedure TTrayController.Balloon(const AText: string);
begin
  FIcon.BalloonTitle := 'RayDesk';
  FIcon.BalloonHint := AText;
  FIcon.ShowBalloonHint;
end;

end.
