unit ZToolBox.Grid;

{ Z-Studio 2.15 Flux Workbench tool card grid.
  All visible structure lives in ztoolbox.lfm; this control only paints the
  dynamic tool collection cards with the shared 2.15 render layer. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Types, Controls, Graphics, Windows, LMessages, LCLType, Math,
  ZStudio.Render, ZStudio.Theme, ZStudio.UiKit;

type
  TZToolState = (ztsMissing, ztsReady, ztsActive);

  TZEnvBind = class
  public
    Name: string;
    Literal: string;
    ToolId: string;
    Base: string;      // root | dir
    Rel: string;
  end;

  TZToolItem = class
  public
    Id, Name, Version, Category, Role, Glyph, ExePath, WorkDir, Args, DownloadUrl: string;
    DownloadKind: string;
    DownloadCpu, DownloadCuda: string;
    RootDir: string;
    RootMarker: string;
    Processes: TStringList;
    Deps: TStringList;
    Chains: TStringList;
    Bindings: TList;
    Port: Integer;
    Installed: Boolean;
    State: TZToolState;
    constructor Create;
    destructor Destroy; override;
  end;

  TZToolGrid = class(TCustomControl)
  private
    FSurface: TZSurface;
    FItems: TList;
    FSelected: Integer;
    FHover: Integer;
    FScrollY: Integer;
    FOnSelect: TNotifyEvent;
    FOnActivate: TNotifyEvent;
    function CardRect(Index: Integer; out R: TRect): Boolean;
    function ContentHeight: Integer;
    function IndexAt(X, Y: Integer): Integer;
    procedure ClampScroll;
    procedure CMMouseLeave(var Msg: TLMessage); message CM_MOUSELEAVE;
  protected
    procedure Paint; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure DblClick; override;
    function DoMouseWheel(Shift: TShiftState; WheelDelta: Integer; MousePos: TPoint): Boolean; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure SetItems(AItems: TList);
    procedure SetSelected(AIndex: Integer; Notify: Boolean = False);
    function SelectedIndex: Integer;
    procedure Refresh;
    property OnSelect: TNotifyEvent read FOnSelect write FOnSelect;
    property OnActivate: TNotifyEvent read FOnActivate write FOnActivate;
  published
    property Align;
    property Anchors;
    property TabOrder;
    property Visible;
    property Enabled;
  end;

procedure Register;

implementation

constructor TZToolItem.Create;
begin
  inherited Create;
  Processes := TStringList.Create;
  Deps := TStringList.Create;
  Chains := TStringList.Create;
  Bindings := TList.Create;
  Processes.CaseSensitive := False;
  Deps.Delimiter := ',';
  Port := 0;
  Installed := False;
  State := ztsMissing;
end;

destructor TZToolItem.Destroy;
var
  I: Integer;
begin
  for I := 0 to Bindings.Count - 1 do
    TZEnvBind(Bindings[I]).Free;
  Bindings.Free;
  Chains.Free;
  Processes.Free;
  Deps.Free;
  inherited Destroy;
end;

constructor TZToolGrid.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FSurface := TZSurface.Create;
  FItems := nil;
  FSelected := -1;
  FHover := -1;
  FScrollY := 0;
  DoubleBuffered := True;
  Color := clDefault;
  ControlStyle := ControlStyle + [csOpaque];
  Cursor := crHandPoint;
end;

destructor TZToolGrid.Destroy;
begin
  FSurface.Free;
  inherited Destroy;
end;

procedure TZToolGrid.SetItems(AItems: TList);
begin
  FItems := AItems;
  FScrollY := 0;
  if (FSelected >= 0) and ((FItems = nil) or (FSelected >= FItems.Count)) then
    FSelected := -1;
  Invalidate;
end;

function TZToolGrid.ContentHeight: Integer;
var
  Padding, Gap, CardH, Rows: Integer;
begin
  Result := 0;
  if (FItems = nil) or (FItems.Count = 0) then
    Exit;
  Padding := 18;
  Gap := 14;
  CardH := 154;
  Rows := (FItems.Count + 1) div 2;
  Result := Padding + Rows * CardH + (Rows - 1) * Gap + Padding;
end;

procedure TZToolGrid.ClampScroll;
var
  MaxScroll: Integer;
begin
  MaxScroll := ContentHeight - ClientHeight;
  if MaxScroll < 0 then
    MaxScroll := 0;
  if FScrollY < 0 then
    FScrollY := 0;
  if FScrollY > MaxScroll then
    FScrollY := MaxScroll;
end;

function TZToolGrid.DoMouseWheel(Shift: TShiftState; WheelDelta: Integer;
  MousePos: TPoint): Boolean;
var
  Old: Integer;
begin
  Result := inherited DoMouseWheel(Shift, WheelDelta, MousePos);
  Old := FScrollY;
  if WheelDelta > 0 then
    Dec(FScrollY, 96)
  else if WheelDelta < 0 then
    Inc(FScrollY, 96);
  ClampScroll;
  if FScrollY <> Old then
  begin
    FHover := -1;
    Invalidate;
    Result := True;
  end;
end;

procedure TZToolGrid.SetSelected(AIndex: Integer; Notify: Boolean);
begin
  if FItems = nil then
    AIndex := -1
  else if (AIndex < 0) or (AIndex >= FItems.Count) then
    AIndex := -1;
  if FSelected = AIndex then
    Exit;
  FSelected := AIndex;
  Invalidate;
  if Notify and Assigned(FOnSelect) then
    FOnSelect(Self);
end;

function TZToolGrid.SelectedIndex: Integer;
begin
  Result := FSelected;
end;

procedure TZToolGrid.Refresh;
begin
  Invalidate;
end;

procedure TZToolGrid.CMMouseLeave(var Msg: TLMessage);
begin
  if FHover <> -1 then
  begin
    FHover := -1;
    Invalidate;
  end;
end;

function TZToolGrid.CardRect(Index: Integer; out R: TRect): Boolean;
const
  Gap = 14;
  Pad = 18;
  CardH = 154;
var
  UsableW, ColW, Cols, Col, Row, X, Y: Integer;
begin
  Result := False;
  R.Left := 0;
  R.Top := 0;
  R.Right := 0;
  R.Bottom := 0;
  if (Index < 0) or (FItems = nil) or (Index >= FItems.Count) then
    Exit;
  UsableW := ClientWidth - Pad * 2 - 12;
  if UsableW < 250 then
    Exit;
  Cols := UsableW div 314;
  if Cols < 1 then
    Cols := 1;
  if Cols > 3 then
    Cols := 3;
  ColW := (UsableW - Gap * (Cols - 1)) div Cols;
  Col := Index mod Cols;
  Row := Index div Cols;
  X := Pad + Col * (ColW + Gap);
  Y := Pad + Row * (CardH + Gap) - FScrollY;
  R.Left := X;
  R.Top := Y;
  R.Right := X + ColW;
  R.Bottom := Y + CardH;
  Result := True;
end;

function TZToolGrid.IndexAt(X, Y: Integer): Integer;
var
  I: Integer;
  R: TRect;
begin
  Result := -1;
  if FItems = nil then
    Exit;
  for I := 0 to FItems.Count - 1 do
    if CardRect(I, R) and (X >= R.Left) and (X < R.Right) and (Y >= R.Top) and (Y < R.Bottom) then
      Exit(I);
end;

procedure TZToolGrid.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  I: Integer;
begin
  inherited MouseDown(Button, Shift, X, Y);
  if Button <> mbLeft then
    Exit;
  I := IndexAt(X, Y);
  if I >= 0 then
    SetSelected(I, True);
end;

procedure TZToolGrid.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  I: Integer;
begin
  inherited MouseMove(Shift, X, Y);
  I := IndexAt(X, Y);
  if I <> FHover then
  begin
    FHover := I;
    Invalidate;
  end;
end;

procedure TZToolGrid.DblClick;
begin
  inherited DblClick;
  if Assigned(FOnActivate) then
    FOnActivate(Self);
end;

procedure TZToolGrid.Paint;
var
  W, H, I: Integer;
  R, CR: TRect;
  Item: TZToolItem;
  FillC, BorderC, TileC1, TileC2, IconBg, DotC, PillBg, PillFg, TextC, SubC, NameC: TZColor;
  IconFile: string;
  StatusText: string;
  PillW, TileX, TileY, TextX, ContentW: Integer;
  TrackH, ThumbH, ThumbY: Integer;
  Selected, Hovered: Boolean;
  NW: Single;
begin
  W := ClientWidth;
  H := ClientHeight;
  if (W <= 0) or (H <= 0) then
    Exit;
  ClampScroll;
  FSurface.Resize(W, H);
  FSurface.BeginFrame;
  FSurface.Clear(LclColorToZ(Color));
  FSurface.FillRoundRectGradient(0, 0, W, H, 0,
    LclColorToZ(GZPalette.Bg), LclColorToZ(GZPalette.Surface), False);
  FSurface.PushClipRect(0, 0, W, H);

  if (FItems = nil) or (FItems.Count = 0) then
  begin
    FSurface.Text('正在读取工具清单…', 24, 30, W - 48, 15, LclColorToZ(GZPalette.Muted), False, zaLeft, False);
    FSurface.ResetClip;
    FSurface.EndFrame(Canvas.Handle, 0, 0);
    Exit;
  end;

  for I := 0 to FItems.Count - 1 do
  begin
    if not CardRect(I, CR) then
      Continue;
    Item := TZToolItem(FItems[I]);
    Selected := I = FSelected;
    Hovered := I = FHover;

    if Item.State = ztsMissing then
    begin
      FillC := LclColorToZ(GZPalette.SurfaceAlt);
      BorderC := LclColorToZ(GZPalette.BorderSoft);
      TextC := LclColorToZ(GZPalette.Muted);
      SubC := LclColorToZ(GZPalette.Muted);
      NameC := LclColorToZ(GZPalette.RowDimText);
    end
    else if Item.State = ztsActive then
    begin
      FillC := LclColorToZ(GZPalette.Surface);
      BorderC := LclColorToZ(GZPalette.Success);
      TextC := LclColorToZ(GZPalette.Text);
      SubC := LclColorToZ(GZPalette.Muted);
      NameC := LclColorToZ(GZPalette.Text);
    end
    else
    begin
      FillC := LclColorToZ(GZPalette.Surface);
      BorderC := LclColorToZ(GZPalette.Border);
      TextC := LclColorToZ(GZPalette.Text);
      SubC := LclColorToZ(GZPalette.Muted);
      NameC := LclColorToZ(GZPalette.Text);
    end;
    if Hovered and (Item.State <> ztsMissing) then
    begin
      FillC := LclColorToZ(GZPalette.AccentSoft);
      BorderC := LclColorToZ(GZPalette.Accent);
    end;
    if Selected then
      BorderC := LclColorToZ(GZPalette.Accent);

    FSurface.FillRoundRect(CR.Left + 0.5, CR.Top + 0.5, CR.Right - CR.Left - 1,
      CR.Bottom - CR.Top - 1, 14, FillC);
    FSurface.StrokeRoundRect(CR.Left + 0.5, CR.Top + 0.5, CR.Right - CR.Left - 1,
      CR.Bottom - CR.Top - 1, 14, BorderC, Ord(Selected or (Item.State = ztsActive)) * 1.0 + 1.0);

    TileX := CR.Left + 16;
    TileY := CR.Top + 16;
    if Item.State = ztsActive then
    begin
      TileC1 := ZRGB($43, $38, $CA);
      TileC2 := ZRGB($0D, $94, $88);
      IconBg := TileC1;
      IconFile := ZUiIconPath(Item.Glyph, True);
    end
    else if Item.State = ztsReady then
    begin
      TileC1 := LclColorToZ(GZPalette.AccentSoft);
      TileC2 := LclColorToZ(GZPalette.AccentSoft);
      IconBg := TileC1;
      IconFile := ZUiIconPath(Item.Glyph, False);
    end
    else
    begin
      TileC1 := LclColorToZ(GZPalette.SurfaceAlt);
      TileC2 := LclColorToZ(GZPalette.SurfaceAlt);
      IconBg := TileC1;
      IconFile := ZUiIconPath(Item.Glyph, False);
    end;
    FSurface.FillRoundRectGradient(TileX, TileY, 44, 44, 12, TileC1, TileC2, False);
    if IconFile <> '' then
      FSurface.DrawImage(IconFile, TileX + 11, TileY + 11, 22, 22, 0)
    else
      FSurface.Text(Copy(Item.Name, 1, 1), TileX, TileY + 10, 44, 17, LclColorToZ(GZPalette.Accent), True, zaCenter, False);

    TextX := TileX + 44 + 11;
    ContentW := CR.Right - TextX - 14;
    if ContentW < 80 then
      ContentW := 80;
    FSurface.Text(Item.Name, TextX, CR.Top + 15, ContentW, 15.5, NameC, True, zaLeft, True);
    FSurface.Text('v' + Item.Version, TextX, CR.Top + 39, ContentW, 10.5, SubC, False, zaLeft, False);

    if Item.State = ztsActive then
    begin
      StatusText := '已激活';
      DotC := LclColorToZ(GZPalette.Success);
      PillBg := LclColorToZ(GZPalette.AccentSoft);
      PillFg := LclColorToZ(GZPalette.Success);
    end
    else if Item.State = ztsReady then
    begin
      StatusText := '已安装';
      DotC := LclColorToZ(GZPalette.Accent);
      PillBg := LclColorToZ(GZPalette.AccentSoft);
      PillFg := LclColorToZ(GZPalette.Accent);
    end
    else
    begin
      StatusText := '未安装';
      DotC := LclColorToZ(GZPalette.Muted);
      PillBg := LclColorToZ(GZPalette.SurfaceAlt);
      PillFg := LclColorToZ(GZPalette.Muted);
    end;
    PillW := Round(FSurface.TextWidth(StatusText, 10, True)) + 30;
    FSurface.FillRoundRect(CR.Right - PillW - 14, CR.Top + 15, PillW, 22, 11, PillBg);
    FSurface.FillCircle(CR.Right - PillW - 14 + 12, CR.Top + 26, 3.5, DotC);
    FSurface.Text(StatusText, CR.Right - PillW - 14 + 19, CR.Top + 20, PillW - 21, 10, PillFg, True, zaLeft, False);

    FSurface.Paragraph(Item.Role, CR.Left + 16, CR.Top + 70, CR.Right - CR.Left - 32, 11.5, TextC, False, 1.45);

    FSurface.Line(CR.Left + 16, CR.Bottom - 31, CR.Right - 16, CR.Bottom - 31,
      LclColorToZ(GZPalette.BorderSoft), 1);
    NW := FSurface.TextWidth(Item.Category, 10, False);
    FSurface.Text(Item.Category, CR.Left + 16, CR.Bottom - 23, CR.Right - CR.Left - 32, 10, SubC, False, zaLeft, True);
    if Item.Deps.Count > 0 then
      FSurface.Text(IntToStr(Item.Deps.Count) + ' 项协作依赖', CR.Left + 16, CR.Bottom - 23,
        CR.Right - CR.Left - 32 - Round(NW) - 14, 10, SubC, False, zaRight, True)
    else if Item.Chains.Count > 0 then
      FSurface.Text(IntToStr(Item.Chains.Count) + ' 条工具链', CR.Left + 16, CR.Bottom - 23,
        CR.Right - CR.Left - 32 - Round(NW) - 14, 10, SubC, False, zaRight, True);
  end;

  if ContentHeight > H then
  begin
    TrackH := H - 8;
    ThumbH := Max(36, Round(TrackH * H / ContentHeight));
    if ThumbH > TrackH then
      ThumbH := TrackH;
    ThumbY := 4 + Round((TrackH - ThumbH) * FScrollY / Max(1, ContentHeight - H));
    FSurface.FillRoundRect(W - 7, 4, 4, TrackH, 2, LclColorToZ(GZPalette.SurfaceAlt));
    FSurface.FillRoundRect(W - 7, ThumbY, 4, ThumbH, 2, LclColorToZ(GZPalette.Muted));
  end;

  FSurface.ResetClip;
  FSurface.EndFrame(Canvas.Handle, 0, 0);
end;

procedure Register;
begin
  RegisterClasses([TZToolGrid]);
end;

initialization
  RegisterClasses([TZToolGrid]);

end.