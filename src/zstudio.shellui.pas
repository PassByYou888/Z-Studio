unit ZStudio.ShellUI;

{ Z-Studio 2.13 rendered shell: a vector-drawn, animation-aware desktop UI
  painted by TZSurface (GDI+) over the LCL host form. The host keeps native
  LCL TEdit/TMemo overlays for IME, clipboard and password input. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Types, Graphics, Controls, Forms, Windows, Math, DateUtils, LazUTF8,
  ZStudio.Render, ZStudio.Community;

type
  TStringArray = array of string;
  TZShellRow = record
    ListIndex: Integer;
    Title: string;
    Subtitle: string;
    KindCode: string;
    KindLabel: string;
    ShortWhen: string;
    Ready: Boolean;
  end;

  TZShellKind = record
    Code: string;
    Caption: string;
    CountText: string;
  end;

  TZShellDetail = record
    HasItem: Boolean;
    KindCode: string;
    KindLabel: string;
    Title: string;
    Subtitle: string;
    StatusText: string;
    StatusTone: Integer; // 0 neutral, 1 success, 2 warning, 3 info
    BodyText: string;
    Notice: string;
    NoticeTone: Integer;
    BtnCaption: array[0..3] of string;
    BtnEnabled: array[0..3] of Boolean;
    GalleryFiles: array of string;
    GalleryTotal: Integer;
  end;

  TZShellModel = record
    ThemeLight: Boolean;
    Version: string;
    SourceName: string;
    ActiveKind: string;
    SearchText: string;
    Kinds: array of TZShellKind;
    Rows: array of TZShellRow;
    ResultCount: Integer;
    TotalInDb: Integer;
    SortColumn: Integer;
    SelectedListIndex: Integer;
    Detail: TZShellDetail;
    Busy: Boolean;
    TaskTitle: string;
    TaskStage: string;
    TaskPercent: Integer;
    TaskCanCancel: Boolean;
    StartupSyncing: Boolean;
    StartupText: string;
    StartupDetail: string;
    CountRepos: Integer;
    CountDemos: Integer;
    CountModels: Integer;
    CountKnowledge: Integer;
    CountProjects: Integer;
    CountUpdates: Integer;
    Activity: string;
    Ticker: array of string;
    ToastText: string;
    ToastTone: Integer; // 0 info, 1 success, 2 warning, 3 error
    ToastTick: QWord;
    Community: TZCommunity;
  end;
  PZShellModel = ^TZShellModel;

  TZShellActionEvent = procedure(const ActionId: string; AInt: Integer; const AStr: string) of object;
  TZShellNotifyEvent = procedure of object;

  TZPalette = record
    Light: Boolean;
    Bg, Surface, Surface2, Surface3, Sidebar, TopBar, Border, BorderSoft: TZColor;
    Text, Text2, Muted, Accent, AccentHover, AccentSoft, OnAccent: TZColor;
    Success, SuccessSoft, Warning, WarningSoft, Danger, DangerSoft, Info, InfoSoft: TZColor;
    Scrim, Shadow: TZColor;
    Hover, Pressed, Selection: TZColor;
    RepoBg, RepoFg, ModelBg, ModelFg, KnowBg, KnowFg: TZColor;
  end;

  TZShellInputRect = record
    Id: string;
    R: TRect;
  end;

  TZShellRegion = record
    Key: string;
    Id: string;
    Str: string;
    Data: Integer;
    X, Y, W, H: Integer;
    Enabled: Boolean;
    Hand: Boolean;
  end;

  TZDetailBlock = record
    Kind: Integer; // 0 paragraph, 1 key-value, 2 bullet
    LabelText: string;
    ValueText: string;
    Lines: array of string;
    H: Single;
  end;

  TZShellUI = class
  private
    FSurface: TZSurface;
    FModel: PZShellModel;
    FPal: TZPalette;
    FWidth, FHeight: Integer;
    FSideW, FTopH, FStatusH: Integer;
    FListX, FListY, FListW, FListH: Integer;
    FDetailX, FDetailY, FDetailW, FDetailH: Integer;
    FSearchRect: TRect;
    FDetailBodyRect: TRect;
    FDetailActionY: Integer;
    FModalRect: TRect;
    FModalContentRect: TRect;
    FFeedRect: TRect;
    FInputRects: array of TZShellInputRect;
    FRegions: array of TZShellRegion;
    FHoverKey, FPressedKey, FActiveInput: string;
    FMouseX, FMouseY: Integer;
    FListScroll, FDetailScroll, FFeedScroll, FThreadScroll, FMsgScroll: Single;
    FBlocks: array of TZDetailBlock;
    FBlocksKey: string;
    FBodyTotalH: Single;
    FAnimations: Boolean;
    FCreatedTick: QWord;
    FOnAction: TZShellActionEvent;
    FOnNeedRepaint: TZShellNotifyEvent;
    FOnLayoutInputs: TZShellNotifyEvent;
    procedure BuildPalette(Light: Boolean);
    procedure RequestRepaint;
    procedure AddRegion(const Id: string; X, Y, W, H: Integer; Data: Integer = 0;
      S: string = ''; Hand: Boolean = True; Enabled: Boolean = True);
    function RegionKey(const Id: string; Data: Integer; S: string = ''): string;
    function Hover(const Id: string; Data: Integer = 0; S: string = ''): Boolean;
    function Pressed(const Id: string; Data: Integer = 0; S: string = ''): Boolean;
    procedure SetInputRect(const Id: string; X, Y, W, H: Integer);
    procedure DrawTopBar;
    procedure DrawSidebar;
    procedure DrawMainHeader;
    procedure DrawListCard;
    procedure DrawDetailCard;
    procedure DrawDetailBlocks(const Clip: TRect; Top: Single; W: Integer);
    procedure DrawStatusBar;
    procedure DrawTaskDock;
    procedure DrawToast;
    procedure DrawStartupOverlay;
    procedure DrawCommunity;
    procedure DrawCommunityMessages(const R: TRect);
    procedure DrawCommunityLogin(const R: TRect);
    procedure DrawCommunityFeed(const R: TRect);
    procedure DrawCommunityContact(const R: TRect);
    procedure DrawModalHeader(const R: TRect);
    procedure DrawModalFooterHint(const R: TRect);
    procedure BuildDetailBlocks(W: Integer);
    procedure WrapTo(const S: string; MaxW, SizePx: Single; Bold: Boolean; out OutLines: TStringArray);
    function Button(const Caption, Id: string; X, Y, W, H: Integer; Style: Integer;
      Enabled: Boolean = True; Data: Integer = 0; S: string = ''): Integer;
    procedure DrawPill(X, Y: Integer; const Caption: string; Bg, Fg: TZColor; SizePx: Single = 11);
    function PillWidth(const Caption: string; SizePx: Single = 11): Integer;
    procedure DrawKindTile(X, Y: Integer; const KindCode: string; Hovered: Boolean);
    procedure KindColors(const KindCode: string; out Bg, Fg: TZColor);
    procedure DrawSpinner(CX, CY, R: Single; Color: TZColor);
    function AnimNow: QWord;
    function TickPhase(PeriodMs: QWord): Single;
  public
    constructor Create;
    destructor Destroy; override;
    procedure SetModel(M: PZShellModel);
    procedure Paint(TargetDC: HDC; W, H: Integer);
    procedure MouseMove(X, Y: Integer);
    procedure MouseDown(X, Y: Integer);
    procedure MouseUp(X, Y: Integer);
    procedure MouseWheel(X, Y, Delta: Integer);
    function KeyDown(Key: Word): Boolean;
    procedure SetActiveInput(const Id: string);
    function InputRect(const Id: string; out R: TRect): Boolean;
    procedure ResetScroll;
    procedure ResetDetailScroll;
    procedure ResetCommunityScroll;
    procedure ScrollListToIndex(Index: Integer);
    property OnAction: TZShellActionEvent read FOnAction write FOnAction;
    property OnNeedRepaint: TZShellNotifyEvent read FOnNeedRepaint write FOnNeedRepaint;
    property OnLayoutInputs: TZShellNotifyEvent read FOnLayoutInputs write FOnLayoutInputs;
  end;

implementation

const
  ZSPI_GETCLIENTAREAANIMATION = $1042;

function ZR(L, T, R, B: Integer): TRect;
begin
  Result.Left := L;
  Result.Top := T;
  Result.Right := R;
  Result.Bottom := B;
end;

function ClampI(V, Lo, Hi: Integer): Integer;
begin
  if V < Lo then Result := Lo
  else if V > Hi then Result := Hi
  else Result := V;
end;

function ClampF(V, Lo, Hi: Single): Single;
begin
  if V < Lo then Result := Lo
  else if V > Hi then Result := Hi
  else Result := V;
end;

function PickColor(Cond: Boolean; ATrue, AFalse: TZColor): TZColor; inline;
begin
  if Cond then Result := ATrue else Result := AFalse;
end;

function PickAlign(Cond: Boolean; ATrue, AFalse: TZTextAlign): TZTextAlign; inline;
begin
  if Cond then Result := ATrue else Result := AFalse;
end;

function PickInt(Cond: Boolean; ATrue, AFalse: Integer): Integer; inline;
begin
  if Cond then Result := ATrue else Result := AFalse;
end;

function TZShellUI.AnimNow: QWord;
begin
  Result := GetTickCount64 - FCreatedTick;
end;

function TZShellUI.TickPhase(PeriodMs: QWord): Single;
begin
  if PeriodMs = 0 then
    Exit(0);
  Result := (AnimNow mod PeriodMs) / PeriodMs;
end;

procedure TZShellUI.BuildPalette(Light: Boolean);
begin
  FPal.Light := Light;
  FillChar(FPal, SizeOf(FPal), 0);
  FPal.Light := Light;
  if Light then
  begin
    FPal.Bg := ZRGB($F3, $F5, $F9);
    FPal.Surface := ZRGB($FF, $FF, $FF);
    FPal.Surface2 := ZRGB($F7, $F9, $FC);
    FPal.Surface3 := ZRGB($EE, $F2, $F7);
    FPal.Sidebar := ZRGB($FB, $FC, $FE);
    FPal.TopBar := ZRGB($FF, $FF, $FF);
    FPal.Border := ZRGB($DD, $E4, $EE);
    FPal.BorderSoft := ZRGB($EC, $F0, $F6);
    FPal.Text := ZRGB($0F, $17, $2A);
    FPal.Text2 := ZRGB($33, $41, $55);
    FPal.Muted := ZRGB($64, $74, $8B);
    FPal.Accent := ZRGB($25, $63, $EB);
    FPal.AccentHover := ZRGB($1D, $4E, $D8);
    FPal.AccentSoft := ZRGB($E6, $EF, $FF);
    FPal.OnAccent := ZRGB($FF, $FF, $FF);
    FPal.Success := ZRGB($0E, $9F, $6E);
    FPal.SuccessSoft := ZRGB($E1, $F6, $EE);
    FPal.Warning := ZRGB($B4, $53, $09);
    FPal.WarningSoft := ZRGB($FE, $F2, $CE);
    FPal.Danger := ZRGB($DC, $26, $26);
    FPal.DangerSoft := ZRGB($FE, $E5, $E5);
    FPal.Info := ZRGB($02, $84, $C7);
    FPal.InfoSoft := ZRGB($E0, $F2, $FE);
    FPal.Scrim := ZRGB($0F, $17, $2A, 122);
    FPal.Shadow := ZRGB($0F, $17, $2A, 26);
    FPal.Hover := ZRGB($F1, $F5, $FA);
    FPal.Pressed := ZRGB($E6, $EC, $F5);
    FPal.Selection := ZRGB($E6, $EF, $FF);
    FPal.RepoBg := ZRGB($E0, $F2, $FE);
    FPal.RepoFg := ZRGB($03, $69, $A1);
    FPal.ModelBg := ZRGB($F1, $E9, $FE);
    FPal.ModelFg := ZRGB($6D, $28, $D9);
    FPal.KnowBg := ZRGB($FE, $F3, $C7);
    FPal.KnowFg := ZRGB($92, $40, $0E);
  end
  else
  begin
    FPal.Bg := ZRGB($0B, $12, $20);
    FPal.Surface := ZRGB($11, $1A, $2C);
    FPal.Surface2 := ZRGB($16, $22, $36);
    FPal.Surface3 := ZRGB($1C, $2A, $42);
    FPal.Sidebar := ZRGB($0E, $16, $26);
    FPal.TopBar := ZRGB($0E, $16, $26);
    FPal.Border := ZRGB($25, $33, $4C);
    FPal.BorderSoft := ZRGB($1C, $2A, $40);
    FPal.Text := ZRGB($F1, $F5, $F9);
    FPal.Text2 := ZRGB($CB, $D5, $E1);
    FPal.Muted := ZRGB($8E, $9F, $B8);
    FPal.Accent := ZRGB($55, $8F, $FF);
    FPal.AccentHover := ZRGB($75, $A5, $FF);
    FPal.AccentSoft := ZRGB($17, $2A, $4D);
    FPal.OnAccent := ZRGB($FF, $FF, $FF);
    FPal.Success := ZRGB($34, $D3, $99);
    FPal.SuccessSoft := ZRGB($11, $33, $28);
    FPal.Warning := ZRGB($FB, $BF, $24);
    FPal.WarningSoft := ZRGB($38, $2C, $12);
    FPal.Danger := ZRGB($F8, $71, $71);
    FPal.DangerSoft := ZRGB($3B, $1B, $1D);
    FPal.Info := ZRGB($38, $BD, $F8);
    FPal.InfoSoft := ZRGB($12, $2B, $3E);
    FPal.Scrim := ZRGB($02, $06, $0F, 168);
    FPal.Shadow := ZRGB($00, $00, $00, 90);
    FPal.Hover := ZRGB($1A, $28, $40);
    FPal.Pressed := ZRGB($21, $32, $50);
    FPal.Selection := ZRGB($18, $2C, $51);
    FPal.RepoBg := ZRGB($12, $2B, $3E);
    FPal.RepoFg := ZRGB($7D, $D3, $FC);
    FPal.ModelBg := ZRGB($2A, $1C, $4D);
    FPal.ModelFg := ZRGB($C4, $B5, $FD);
    FPal.KnowBg := ZRGB($38, $2C, $12);
    FPal.KnowFg := ZRGB($FC, $D3, $4E);
  end;
end;

function TZShellUI.RegionKey(const Id: string; Data: Integer; S: string): string;
begin
  Result := Id + ':' + IntToStr(Data) + ':' + S;
end;

function TZShellUI.Hover(const Id: string; Data: Integer; S: string): Boolean;
begin
  Result := (FHoverKey <> '') and (FHoverKey = RegionKey(Id, Data, S));
end;

function TZShellUI.Pressed(const Id: string; Data: Integer; S: string): Boolean;
begin
  Result := (FPressedKey <> '') and (FPressedKey = RegionKey(Id, Data, S));
end;

procedure TZShellUI.AddRegion(const Id: string; X, Y, W, H: Integer; Data: Integer;
  S: string; Hand: Boolean; Enabled: Boolean);
var
  N: Integer;
begin
  N := Length(FRegions);
  SetLength(FRegions, N + 1);
  FRegions[N].Key := RegionKey(Id, Data, S);
  FRegions[N].Id := Id;
  FRegions[N].Str := S;
  FRegions[N].Data := Data;
  FRegions[N].X := X;
  FRegions[N].Y := Y;
  FRegions[N].W := W;
  FRegions[N].H := H;
  FRegions[N].Enabled := Enabled;
  FRegions[N].Hand := Hand;
end;

procedure TZShellUI.SetInputRect(const Id: string; X, Y, W, H: Integer);
var
  I, N: Integer;
begin
  for I := 0 to High(FInputRects) do
    if FInputRects[I].Id = Id then
    begin
      FInputRects[I].R := ZR(X, Y, X + W, Y + H);
      Exit;
    end;
  N := Length(FInputRects);
  SetLength(FInputRects, N + 1);
  FInputRects[N].Id := Id;
  FInputRects[N].R := ZR(X, Y, X + W, Y + H);
end;

function TZShellUI.InputRect(const Id: string; out R: TRect): Boolean;
var
  I: Integer;
begin
  Result := False;
  R := ZR(0, 0, 0, 0);
  for I := 0 to High(FInputRects) do
    if FInputRects[I].Id = Id then
    begin
      R := FInputRects[I].R;
      Exit(True);
    end;
end;

procedure TZShellUI.SetActiveInput(const Id: string);
begin
  if FActiveInput = Id then
    Exit;
  FActiveInput := Id;
  RequestRepaint;
end;

procedure TZShellUI.RequestRepaint;
begin
  if Assigned(FOnNeedRepaint) then
    FOnNeedRepaint();
end;

procedure TZShellUI.ResetScroll;
begin
  FListScroll := 0;
  FDetailScroll := 0;
  FFeedScroll := 0;
  FThreadScroll := 0;
  FMsgScroll := 0;
end;

procedure TZShellUI.ResetDetailScroll;
begin
  FDetailScroll := 0;
end;

procedure TZShellUI.ScrollListToIndex(Index: Integer);
var
  Top, ViewH: Integer;
begin
  if Index < 0 then
    Exit;
  Top := Index * 64;
  ViewH := FListH - 86 - 6;
  if ViewH < 64 then
    ViewH := 64;
  if Top < Round(FListScroll) then
    FListScroll := Top
  else if Top + 64 > Round(FListScroll) + ViewH then
    FListScroll := Top + 64 - ViewH;
  if FListScroll < 0 then
    FListScroll := 0;
  RequestRepaint;
end;

procedure TZShellUI.ResetCommunityScroll;
begin
  FFeedScroll := 0;
  FThreadScroll := 0;
  FMsgScroll := 0;
end;

constructor TZShellUI.Create;
var
  AnimFlag: BOOL;
begin
  inherited Create;
  FSurface := TZSurface.Create;
  FModel := nil;
  FAnimations := True;
  AnimFlag := BOOL(True);
  if SystemParametersInfo(ZSPI_GETCLIENTAREAANIMATION, 0, @AnimFlag, 0) then
    FAnimations := AnimFlag <> False;
  FCreatedTick := GetTickCount64;
  BuildPalette(True);
  FWidth := 0;
  FHeight := 0;
  FHoverKey := '';
  FPressedKey := '';
  FActiveInput := '';
end;

destructor TZShellUI.Destroy;
begin
  FSurface.Free;
  inherited Destroy;
end;

procedure TZShellUI.SetModel(M: PZShellModel);
begin
  FModel := M;
  if FModel <> nil then
    BuildPalette(FModel^.ThemeLight);
end;

procedure TZShellUI.KindColors(const KindCode: string; out Bg, Fg: TZColor);
begin
  if KindCode = 'demo' then
  begin
    Bg := FPal.AccentSoft;
    Fg := FPal.Accent;
  end
  else if KindCode = 'repo' then
  begin
    Bg := FPal.RepoBg;
    Fg := FPal.RepoFg;
  end
  else if KindCode = 'model' then
  begin
    Bg := FPal.ModelBg;
    Fg := FPal.ModelFg;
  end
  else if KindCode = 'knowledge' then
  begin
    Bg := FPal.KnowBg;
    Fg := FPal.KnowFg;
  end
  else if KindCode = 'project' then
  begin
    Bg := FPal.SuccessSoft;
    Fg := FPal.Success;
  end
  else if KindCode = 'update' then
  begin
    Bg := FPal.InfoSoft;
    Fg := FPal.Info;
  end
  else
  begin
    Bg := FPal.Surface3;
    Fg := FPal.Text2;
  end;
end;

procedure TZShellUI.DrawKindTile(X, Y: Integer; const KindCode: string; Hovered: Boolean);
var
  Bg, Fg: TZColor;
  Glyph: string;
begin
  KindColors(KindCode, Bg, Fg);
  FSurface.FillRoundRect(X, Y, 32, 32, 9, Bg);
  if KindCode = 'demo' then
    Glyph := '▶'
  else if KindCode = 'repo' then
    Glyph := '◇'
  else if KindCode = 'model' then
    Glyph := 'M'
  else if KindCode = 'knowledge' then
    Glyph := '文'
  else if KindCode = 'project' then
    Glyph := 'P'
  else if KindCode = 'update' then
    Glyph := 'N'
  else
    Glyph := '·';
  FSurface.Text(Glyph, X, Y + 6, 32, 12.5, Fg, True, zaCenter, False);
end;

function TZShellUI.PillWidth(const Caption: string; SizePx: Single): Integer;
begin
  Result := Round(FSurface.TextWidth(Caption, SizePx, True)) + 16;
  if Result < 28 then
    Result := 28;
end;

procedure TZShellUI.DrawPill(X, Y: Integer; const Caption: string; Bg, Fg: TZColor; SizePx: Single);
var
  W: Integer;
  H: Single;
begin
  W := PillWidth(Caption, SizePx);
  H := SizePx + 8;
  FSurface.FillRoundRect(X, Y, W, H, H / 2, Bg);
  FSurface.Text(Caption, X, Y + (H - SizePx * 1.32) / 2, W, SizePx, Fg, True, zaCenter, False);
end;

procedure TZShellUI.DrawSpinner(CX, CY, R: Single; Color: TZColor);
var
  A: Single;
begin
  FSurface.StrokeCircle(CX, CY, R, ZAlpha(Color, 48), 2.6);
  if FAnimations then
    A := TickPhase(1800) * 360
  else
    A := 40;
  FSurface.Arc(CX, CY, R, A, 110, Color, 2.8);
  FSurface.Arc(CX, CY, R, A + 180, 55, ZAlpha(Color, 170), 2.4);
end;

function TZShellUI.Button(const Caption, Id: string; X, Y, W, H: Integer; Style: Integer;
  Enabled: Boolean; Data: Integer; S: string): Integer;
var
  Hov, Prs: Boolean;
  Bg, Fg, Bd: TZColor;
begin
  Hov := Enabled and Hover(Id, Data, S);
  Prs := Enabled and Pressed(Id, Data, S);
  if Style = 1 then
  begin
    if not Enabled then
    begin
      Bg := FPal.Surface3;
      Fg := FPal.Muted;
      Bd := FPal.Surface3;
    end
    else
    begin
      if Prs then
        Bg := FPal.AccentHover
      else if Hov then
        Bg := FPal.AccentHover
      else
        Bg := FPal.Accent;
      Fg := FPal.OnAccent;
      Bd := Bg;
    end;
    FSurface.FillRoundRect(X, Y, W, H, 9, Bg);
  end
  else if Style = 2 then
  begin
    if Hov then
      FSurface.FillRoundRect(X, Y, W, H, 9, FPal.Hover)
    else if Prs then
      FSurface.FillRoundRect(X, Y, W, H, 9, FPal.Pressed);
    if not Enabled then
      Fg := FPal.Muted
    else
      Fg := FPal.Text2;
  end
  else if Style = 3 then
  begin
    if Hov then
      Bg := FPal.DangerSoft
    else
      Bg := FPal.Surface;
    Bd := FPal.Danger;
    if not Enabled then
    begin
      Bg := FPal.Surface2;
      Bd := FPal.BorderSoft;
      Fg := FPal.Muted;
    end
    else
      Fg := FPal.Danger;
    FSurface.FillRoundRect(X, Y, W, H, 9, Bg);
    FSurface.StrokeRoundRect(X, Y, W, H, 9, Bd, 1);
  end
  else
  begin
    if not Enabled then
    begin
      Bg := FPal.Surface2;
      Bd := FPal.BorderSoft;
      Fg := FPal.Muted;
    end
    else
    begin
      if Prs then
        Bg := FPal.Pressed
      else if Hov then
        Bg := FPal.Hover
      else
        Bg := FPal.Surface;
      Bd := FPal.Border;
      Fg := FPal.Text2;
    end;
    FSurface.FillRoundRect(X, Y, W, H, 9, Bg);
    FSurface.StrokeRoundRect(X, Y, W, H, 9, Bd, 1);
  end;
  FSurface.Text(Caption, X + 4, Y + (H - 12.5 * 1.32) / 2, W - 8, 12.5, Fg, Style = 1, zaCenter, True);
  if Enabled then
    AddRegion(Id, X, Y, W, H, Data, S, True, True);
  Result := W;
end;

procedure TZShellUI.DrawTopBar;
var
  X, Y, TickerX, TickerW, Tx: Integer;
  TickerText: string;
  I: Integer;
  ScrollOffset, TextW, DotA: Single;
  HasBadge: Boolean;
  Badge: string;
  Comm: TZCommunity;
  UnreadN: Integer;
begin
  FSurface.FillRect(0, 0, FWidth, FTopH, FPal.TopBar);
  FSurface.Line(0, FTopH - 0.5, FWidth, FTopH - 0.5, FPal.Border, 1);

  { Brand tile + wordmark }
  FSurface.FillRoundRectGradient(16, 15, 30, 30, 9, ZRGB($25, $63, $EB), ZRGB($0E, $9F, $AE));
  FSurface.Text('Z', 16, 21, 30, 16, FPal.OnAccent, True, zaCenter, False);
  FSurface.Text('Z-Studio', 54, 15, 130, 15.5, FPal.Text, True, zaLeft, False);
  FSurface.Text('v' + FModel^.Version, 54, 36, 110, 10.5, FPal.Muted, False, zaLeft, False);

  { Right buttons first to compute ticker area }
  X := FWidth - 16;
  { Menu pill }
  X := X - 76;
  Button('菜单 ▾', 'menu', X, 14, 76, 32, 0);
  { Theme toggle }
  X := X - 42;
  if FPal.Light then
    Button('☾', 'theme', X, 14, 34, 32, 2)
  else
    Button('☀', 'theme', X, 14, 34, 32, 2);
  { Refresh }
  X := X - 42;
  Button('↻', 'refresh', X, 14, 34, 32, 2);
  { Community button with unread badge }
  Comm := FModel^.Community;
  UnreadN := 0;
  if Comm <> nil then
    UnreadN := Comm.Unread;
  X := X - 92;
  Button('社区', 'comm.open', X, 14, 92, 32, 0, True, 0);
  if UnreadN > 0 then
  begin
    if UnreadN > 99 then
      Badge := '99+'
    else
      Badge := IntToStr(UnreadN);
    FSurface.FillRoundRect(X + 62, 8, PillWidth(Badge, 9) + 2, 16, 8, FPal.Danger);
    FSurface.Text(Badge, X + 62, 10, PillWidth(Badge, 9) + 2, 9, FPal.OnAccent, True, zaCenter, False);
  end;

  { Ticker pill in the center }
  TickerX := 208;
  TickerW := X - TickerX - 14;
  if TickerW > 160 then
  begin
    FSurface.FillRoundRect(TickerX, 14, TickerW, 32, 16, FPal.Surface2);
    { live pulse dot }
    DotA := 255;
    if FAnimations then
      DotA := 150 + 105 * (0.5 + 0.5 * Cos(TickPhase(1700) * 2 * Pi));
    FSurface.FillCircle(TickerX + 16, 30, 4, ZAlpha(FPal.Success, Round(DotA)));
    if FAnimations then
      FSurface.StrokeCircle(TickerX + 16, 30, 5 + 3 * TickPhase(1700),
        ZAlpha(FPal.Success, Round(70 * (1 - TickPhase(1700)))), 1.2);
    FSurface.Text('动态', TickerX + 27, 22, 34, 11, FPal.Accent, True, zaLeft, False);
    FSurface.Line(TickerX + 58, 22, TickerX + 58, 38, FPal.Border, 1);

    TickerText := '';
    if (FModel <> nil) and (Length(FModel^.Ticker) > 0) then
    begin
      TickerText := FModel^.Ticker[0];
      for I := 1 to High(FModel^.Ticker) do
        TickerText := TickerText + '     ·     ' + FModel^.Ticker[I];
    end;
    if TickerText = '' then
      TickerText := 'Z-Studio 已连接 zpascal.net · 全部资料来自官方运营数据';
    FSurface.PushClipRect(TickerX + 66, 14, TickerW - 74, 32);
    TextW := FSurface.TextWidth(TickerText, 12, False);
    if FAnimations and (TextW > TickerW - 82) then
    begin
      ScrollOffset := Frac((AnimNow / 1000.0) * 42 / (TextW + 80)) * (TextW + 80);
      Tx := TickerX + 66 - Round(ScrollOffset);
      FSurface.Text(TickerText, Tx, 22, TextW + 40, 12, FPal.Text2, False, zaLeft, False);
    end
    else
      FSurface.Text(TickerText, TickerX + 66, 22, TickerW - 78, 12, FPal.Text2, False, zaLeft, True);
    FSurface.ResetClip;
    AddRegion('comm.feed', TickerX, 14, TickerW, 32, 0, '', True, True);
  end;
end;

procedure TZShellUI.DrawSidebar;
var
  X, Y, I, ItemH, ItemY, W: Integer;
  TotalW: Single;
  TitleTxt, CountTxt: string;
  Active: Boolean;
  ItemBg: TZColor;
  Comm: TZCommunity;
  UnreadN: Integer;
  Counts: array[0..4] of string;
  Labels: array[0..4] of string;
  Codes: array[0..4] of string;
  Hovered: Boolean;
  TxtW: Single;
begin
  FSurface.FillRect(0, FTopH, FSideW, FHeight - FTopH - FStatusH, FPal.Sidebar);
  FSurface.Line(FSideW - 0.5, FTopH, FSideW - 0.5, FHeight - FStatusH, FPal.Border, 1);

  X := 14;
  W := FSideW - 28;
  Y := FTopH + 14;

  { Library section }
  FSurface.Text('资料库', X + 6, Y, 120, 10.5, FPal.Muted, True, zaLeft, False);
  Inc(Y, 24);
  ItemH := 34;
  for I := 0 to High(FModel^.Kinds) do
  begin
    ItemY := Y + I * (ItemH + 2);
    Active := FModel^.Kinds[I].Code = FModel^.ActiveKind;
    if Hover('nav', I, FModel^.Kinds[I].Code) then
      ItemBg := FPal.Hover
    else if Active then
      ItemBg := FPal.AccentSoft
    else
      ItemBg := FPal.Sidebar;
    if Active or Hover('nav', I, FModel^.Kinds[I].Code) then
      FSurface.FillRoundRect(X, ItemY, W, ItemH, 9, ItemBg);
    if Active then
      FSurface.FillRoundRect(X, ItemY + 7, 3, ItemH - 14, 3, ZRGB($25, $63, $EB));
    if Active then
      FSurface.Text(FModel^.Kinds[I].Caption, X + 16, ItemY + (ItemH - 12.5 * 1.32) / 2,
        W - 62, 12.5, FPal.Accent, True, zaLeft, False)
    else
      FSurface.Text(FModel^.Kinds[I].Caption, X + 16, ItemY + (ItemH - 12.5 * 1.32) / 2,
        W - 62, 12.5, FPal.Text2, Active, zaLeft, False);
    if FModel^.Kinds[I].CountText <> '' then
      FSurface.Text(FModel^.Kinds[I].CountText, X + W - 46, ItemY + (ItemH - 11 * 1.32) / 2,
        38, 10.5, FPal.Muted, False, zaRight, False);
    AddRegion('nav', X, ItemY, W, ItemH, I, FModel^.Kinds[I].Code, True, True);
  end;

  Inc(Y, (Length(FModel^.Kinds)) * (ItemH + 2) + 10);
  FSurface.Line(X + 6, Y, X + W - 6, Y, FPal.BorderSoft, 1);
  Inc(Y, 12);

  FSurface.Text('工作台', X + 6, Y, 120, 10.5, FPal.Muted, True, zaLeft, False);
  Inc(Y, 24);

  Labels[0] := '依赖库中心'; Codes[0] := 'deps'; Counts[0] := '';
  Labels[1] := '项目接入'; Codes[1] := 'wizard'; Counts[1] := '';
  Labels[2] := 'AI / MCP 助手'; Codes[2] := 'ai'; Counts[2] := '';
  Labels[3] := '社区中心'; Codes[3] := 'community'; Counts[3] := '';
  Labels[4] := '设置'; Codes[4] := 'settings'; Counts[4] := '';
  Comm := FModel^.Community;
  UnreadN := 0;
  if Comm <> nil then
    UnreadN := Comm.Unread;
  if UnreadN > 0 then
  begin
    if UnreadN > 99 then Counts[3] := '99+' else Counts[3] := IntToStr(UnreadN);
  end;

  for I := 0 to 4 do
  begin
    ItemY := Y + I * (ItemH + 2);
    Hovered := Hover('tool', I, Codes[I]);
    if Hovered then
      FSurface.FillRoundRect(X, ItemY, W, ItemH, 9, FPal.Hover);
    if Comm <> nil then
      if (Codes[I] = 'community') and Comm.Open then
        FSurface.FillRoundRect(X, ItemY, W, ItemH, 9, FPal.AccentSoft);
    TotalW := FSurface.TextWidth(Labels[I], 12.5, False);
    FSurface.Text(Labels[I], X + 16, ItemY + (ItemH - 12.5 * 1.32) / 2,
      W - 50, 12.5, FPal.Text2, False, zaLeft, False);
    if Counts[I] <> '' then
    begin
      if Codes[I] = 'community' then
      begin
        TxtW := 22;
        if Counts[I] = '99+' then TxtW := 28;
        FSurface.FillRoundRect(X + W - TxtW - 8, ItemY + 8, TxtW, 18, 9, FPal.Danger);
        FSurface.Text(Counts[I], X + W - TxtW - 8, ItemY + 10, TxtW, 10, FPal.OnAccent, True, zaCenter, False);
      end;
    end;
    AddRegion('tool', X, ItemY, W, ItemH, I, Codes[I], True, True);
  end;

  { Bottom source + site card }
  Y := FHeight - FStatusH - 84;
  if Y < FTopH + 20 then
    Exit;
  FSurface.FillRoundRect(12, Y, FSideW - 24, 70, 11, FPal.Surface);
  FSurface.StrokeRoundRect(12, Y, FSideW - 24, 70, 11, FPal.Border, 1);
  FSurface.FillCircle(26, Y + 18, 3.5, FPal.Success);
  FSurface.Text('下载源', 36, Y + 11, 58, 10.5, FPal.Muted, False, zaLeft, False);
  FSurface.Text(FModel^.SourceName, 84, Y + 10, FSideW - 100, 11, FPal.Text2, True, zaRight, True);
  FSurface.Text('zpascal.net 运营数据', 24, Y + 32, FSideW - 48, 10.5, FPal.Muted, False, zaLeft, True);
  TxtW := 0;
  AddRegion('site', 12, Y + 30, FSideW - 24, 26, 0, '', True, True);
  TitleTxt := '● 站点在线';
  if FModel^.ThemeLight then ;
  FSurface.Text(TitleTxt, 24, Y + 48, 100, 10, FPal.Success, False, zaLeft, False);
end;

procedure TZShellUI.DrawMainHeader;
var
  X, Y, OuterW: Integer;
  Title, Sub: string;
  CountTxt: string;
begin
  X := FSideW + 18;
  Y := FTopH + 14;
  OuterW := FWidth - X - 18;

  { Page title based on active kind }
  if FModel^.ActiveKind = '' then
  begin
    Title := '资料总览';
    Sub := '浏览 zpascal.net 收录的 Demo、仓库、模型与知识文档';
  end
  else if FModel^.ActiveKind = 'demo' then
  begin
    Title := 'Demo 演示';
    Sub := '带预览图墙的桌面与图形示例，一键运行，下载即用';
  end
  else if FModel^.ActiveKind = 'repo' then
  begin
    Title := '开源仓库';
    Sub := 'Z 系与社区仓库，支持 Release 与依赖库直达';
  end
  else if FModel^.ActiveKind = 'model' then
  begin
    Title := '模型资源';
    Sub := '本地推理模型与推荐组合';
  end
  else if FModel^.ActiveKind = 'knowledge' then
  begin
    Title := '知识文档';
    Sub := '工艺、规范与 API 文档索引';
  end
  else if FModel^.ActiveKind = 'project' then
  begin
    Title := '站点项目';
    Sub := 'zpascal.net 上展示的社区项目';
  end
  else
  begin
    Title := '更新动态';
    Sub := '最近同步的运营动态与版本记录';
  end;
  FSurface.Text(Title, X, Y, 360, 22, FPal.Text, True, zaLeft, False);
  FSurface.Text(Sub, X, Y + 34, OuterW - 330, 12, FPal.Muted, False, zaLeft, True);

  { Search box }
  FSearchRect := ZR(X + OuterW - 324, Y + 8, X + OuterW, Y + 46);
  FSurface.FillRoundRect(FSearchRect.Left, FSearchRect.Top, 324, 38, 10, FPal.Surface);
  if FActiveInput = 'search' then
    FSurface.StrokeRoundRect(FSearchRect.Left, FSearchRect.Top, 324, 38, 10, FPal.Accent, 1.5)
  else
    FSurface.StrokeRoundRect(FSearchRect.Left, FSearchRect.Top, 324, 38, 10, FPal.Border, 1);
  { magnifier icon }
  FSurface.StrokeCircle(FSearchRect.Left + 18, FSearchRect.Top + 17, 5.5, FPal.Muted, 1.6);
  FSurface.Line(FSearchRect.Left + 22, FSearchRect.Top + 21, FSearchRect.Left + 26, FSearchRect.Top + 25, FPal.Muted, 1.6);
  SetInputRect('search', FSearchRect.Left + 32, FSearchRect.Top + 8, 252, 22);
  AddRegion('focus.search', FSearchRect.Left, FSearchRect.Top, 324, 38, 0, '', True, True);
  if FModel^.SearchText <> '' then
  begin
    FSurface.Text('×', FSearchRect.Right - 28, FSearchRect.Top + 10, 20, 13, FPal.Muted, False, zaCenter, False);
    AddRegion('search.clear', FSearchRect.Right - 30, FSearchRect.Top + 4, 26, 30, 0, '', True, True);
  end;

  { Count summary on the right of header, just below search? For clarity show in list header. }
  CountTxt := '';
  if CountTxt <> '' then ;
end;

procedure TZShellUI.DrawListCard;
var
  R, RowClip: TRect;
  X, Y, W, H, HeadH, ColHeadH, RowY, RowH, FirstVis, VisCount, I, Idx, TextMax, RightX: Integer;
  MaxScroll, ThumbH, ThumbY: Single;
  Row: TZShellRow;
  Selected, Hov, Prs: Boolean;
  Bg: TZColor;
  TitleCol, TypeCol, WhenCol: TRect;
  Caption: string;
  SortCol: Integer;
begin
  X := FListX;
  Y := FListY;
  W := FListW;
  H := FListH;
  FSurface.FillRoundRect(X, Y, W, H, 14, FPal.Surface);
  FSurface.StrokeRoundRect(X, Y, W, H, 14, FPal.Border, 1);
  { Keep shadow subtle, no inflated drop shadow. }

  HeadH := 44;
  ColHeadH := 30;
  { Result summary }
  FSurface.Text('共 ' + IntToStr(FModel^.ResultCount) + ' 项', X + 16, Y + 13, 96, 12.5, FPal.Text, True, zaLeft, False);
  if FModel^.SearchText <> '' then
    FSurface.Text('· 搜索 “' + FModel^.SearchText + '”', X + 92, Y + 14, W - 240, 11.5, FPal.Muted, False, zaLeft, True)
  else
    FSurface.Text('双击运行 · ↑↓ 浏览', X + W - 180, Y + 14, 164, 10.5, FPal.Muted, False, zaRight, False);
  FSurface.Line(X + 1, Y + HeadH - 0.5, X + W - 1, Y + HeadH - 0.5, FPal.BorderSoft, 1);

  { Sortable column headers }
  ColHeadH := 30;
  TitleCol := ZR(X + 8, Y + HeadH, W - 188, ColHeadH);
  TypeCol := ZR(X + W - 180, Y + HeadH, 86, ColHeadH);
  WhenCol := ZR(X + W - 94, Y + HeadH, 86, ColHeadH);
  FSurface.FillRect(X + 1, Y + HeadH, W - 2, ColHeadH, FPal.Surface2);
  SortCol := FModel^.SortColumn;
  FSurface.Text('名称 / 用途', TitleCol.Left + 8, TitleCol.Top + 8, TitleCol.Right - TitleCol.Left - 12,
    10.5, FPal.Muted, SortCol = 0, zaLeft, False);
  FSurface.Text('类型', TypeCol.Left, TypeCol.Top + 8, TypeCol.Right - TypeCol.Left - 6,
    10.5, FPal.Muted, SortCol = 1, zaRight, False);
  FSurface.Text('更新', WhenCol.Left, WhenCol.Top + 8, WhenCol.Right - WhenCol.Left - 10,
    10.5, FPal.Muted, SortCol = 2, zaRight, False);
  AddRegion('sort', TitleCol.Left, TitleCol.Top, TitleCol.Right - TitleCol.Left, ColHeadH, 0, '', True, True);
  AddRegion('sort', TypeCol.Left, TypeCol.Top, TypeCol.Right - TypeCol.Left, ColHeadH, 1, '', True, True);
  AddRegion('sort', WhenCol.Left, WhenCol.Top, WhenCol.Right - WhenCol.Left, ColHeadH, 2, '', True, True);
  FSurface.Line(X + 1, Y + HeadH + ColHeadH - 0.5, X + W - 1, Y + HeadH + ColHeadH - 0.5, FPal.BorderSoft, 1);

  RowClip := ZR(X + 1, Y + HeadH + ColHeadH, W - 2, H - HeadH - ColHeadH - 6);
  RowH := 64;
  MaxScroll := Length(FModel^.Rows) * RowH - RowClip.Bottom + RowClip.Top;
  if MaxScroll < 0 then
    MaxScroll := 0;
  FListScroll := ClampF(FListScroll, 0, MaxScroll);

  FSurface.PushClipRect(RowClip.Left, RowClip.Top, RowClip.Right - RowClip.Left, RowClip.Bottom - RowClip.Top);
  FirstVis := Max(0, Floor(FListScroll / RowH));
  VisCount := Ceil((RowClip.Bottom - RowClip.Top) / RowH) + 1;
  for I := 0 to Length(FModel^.Rows) - 1 do
  begin
    if I < FirstVis then
      Continue;
    if I >= FirstVis + VisCount then
      Break;
    Row := FModel^.Rows[I];
    RowY := RowClip.Top + Round(I * RowH - FListScroll);
    Selected := Row.ListIndex = FModel^.SelectedListIndex;
    Hov := Hover('row', Row.ListIndex);
    Prs := Pressed('row', Row.ListIndex);
    { Row background }
    if Selected then
    begin
      FSurface.FillRoundRect(X + 7, RowY + 3, W - 14, RowH - 6, 10, FPal.Selection);
      FSurface.FillRoundRect(X + 7, RowY + 11, 3, RowH - 22, 3, FPal.Accent);
      if FPal.Light then
        FSurface.StrokeRoundRect(X + 7, RowY + 3, W - 14, RowH - 6, 10, ZRGB($C9, $DB, $FF), 1);
    end
    else if Prs then
      FSurface.FillRoundRect(X + 7, RowY + 3, W - 14, RowH - 6, 10, FPal.Pressed)
    else if Hov then
      FSurface.FillRoundRect(X + 7, RowY + 3, W - 14, RowH - 6, 10, FPal.Hover);

    DrawKindTile(X + 16, RowY + 16, Row.KindCode, Hov);
    if Row.Ready then
    begin
      FSurface.FillCircle(X + 44, RowY + 44, 4.2, FPal.Surface);
      FSurface.FillCircle(X + 44, RowY + 44, 3, FPal.Success);
    end;

    RightX := X + W - 180;
    TextMax := RightX - (X + 58) - 8;
    if TextMax < 80 then
      TextMax := 80;
    FSurface.Text(Row.Title, X + 58, RowY + 11, TextMax, 13.5,
      FPal.Text, True, zaLeft, True);
    FSurface.Text(Row.Subtitle, X + 58, RowY + 33, TextMax, 11, FPal.Muted, False, zaLeft, True);

    Caption := Row.KindLabel;
    if Caption <> '' then
      FSurface.Text(Caption, RightX, RowY + 14, 80, 10.5, FPal.Muted, False, zaRight, True);
    FSurface.Text(Row.ShortWhen, X + W - 90, RowY + 14, 74, 10.5, FPal.Muted, False, zaRight, True);
    if Row.KindCode = 'demo' then
    begin
      if Row.Ready then
        FSurface.Text('已就绪', RightX, RowY + 36, 80, 10.5, FPal.Success, True, zaRight, False)
      else
        FSurface.Text('可下载', RightX, RowY + 36, 80, 10.5, FPal.Muted, False, zaRight, False);
    end;
    FSurface.Line(X + 16, RowY + RowH - 0.5, X + W - 16, RowY + RowH - 0.5, FPal.BorderSoft, 1);
    AddRegion('row', X, RowY, W, RowH, Row.ListIndex, '', True, True);
  end;
  FSurface.ResetClip;

  if Length(FModel^.Rows) = 0 then
  begin
    FSurface.Text('没有符合条件的资料', X + 20, RowClip.Top + (RowClip.Bottom - RowClip.Top) / 2 - 24,
      W - 40, 14, FPal.Text2, True, zaCenter, False);
    FSurface.Text('试试清空搜索词或切换左上角资料类型', X + 20,
      RowClip.Top + (RowClip.Bottom - RowClip.Top) / 2 + 2, W - 40, 11.5, FPal.Muted, False, zaCenter, False);
    if FModel^.SearchText <> '' then
      Button('清空搜索', 'search.clear', X + W div 2 - 50,
        Round(RowClip.Top + (RowClip.Bottom - RowClip.Top) / 2 + 28), 100, 32, 0);
  end;

  { Scrollbar }
  if MaxScroll > 0 then
  begin
    ThumbH := (RowClip.Bottom - RowClip.Top) * (RowClip.Bottom - RowClip.Top) / (Length(FModel^.Rows) * RowH);
    if ThumbH < 34 then
      ThumbH := 34;
    ThumbY := RowClip.Top + (FListScroll / MaxScroll) * ((RowClip.Bottom - RowClip.Top) - ThumbH);
    FSurface.FillRoundRect(X + W - 8, RowClip.Top + 4, 4, RowClip.Bottom - RowClip.Top - 8, 2, ZAlpha(FPal.Border, 110));
    FSurface.FillRoundRect(X + W - 8, ThumbY, 4, ThumbH, 2, FPal.Muted);
  end;
end;

procedure TZShellUI.WrapTo(const S: string; MaxW, SizePx: Single; Bold: Boolean; out OutLines: TStringArray);
var
  Para, Line, Candidate, Ch: string;
  I, J, N, Count, CL: Integer;
  CurW: Single;
  B: Byte;
begin
  SetLength(OutLines, 0);
  if S = '' then
  begin
    SetLength(OutLines, 1);
    OutLines[0] := '';
    Exit;
  end;
  Count := 0;
  I := 1;
  while I <= Length(S) + 1 do
  begin
    if I <= Length(S) then
      Ch := S[I]
    else
      Ch := #10;
    if Ch = #10 then
    begin
      { split into paragraph pieces later }
      Inc(I);
      Continue;
    end;
    Inc(I);
  end;
  { Split by newlines and wrap each paragraph }
  Para := '';
  N := Length(S);
  I := 1;
  while I <= N + 1 do
  begin
    if (I > N) or (S[I] = #10) then
    begin
      { wrap paragraph Para }
      if Para = '' then
      begin
        SetLength(OutLines, Count + 1);
        OutLines[Count] := '';
        Inc(Count);
      end
      else
      begin
        Line := '';
        J := 1;
        while J <= Length(Para) do
        begin
          B := Ord(Para[J]);
          if B < $80 then
            CL := 1
          else if (B and $E0) = $C0 then
            CL := 2
          else if (B and $F0) = $E0 then
            CL := 3
          else if (B and $F8) = $F0 then
            CL := 4
          else
            CL := 1;
          if J + CL - 1 > Length(Para) then
            CL := Length(Para) - J + 1;
          Ch := Copy(Para, J, CL);
          Candidate := Line + Ch;
          CurW := FSurface.TextWidth(Candidate, SizePx, Bold);
          if (CurW > MaxW) and (Line <> '') then
          begin
            { prefer break at last space for Latin text }
            if (Ch <> ' ') and (Pos(' ', Line) > 0) and (Ord(Ch[1]) < 128) and (Ord(Line[Length(Line)]) < 128) then
            begin
              while (Length(Line) > 1) and (Line[Length(Line)] <> ' ') do
              begin
                Dec(J, CL);
                Line := Copy(Line, 1, Length(Line) - 1);
              end;
              if (Length(Line) > 0) and (Line[Length(Line)] = ' ') then
                SetLength(Line, Length(Line) - 1);
              SetLength(OutLines, Count + 1);
              OutLines[Count] := Line;
              Inc(Count);
              Line := '';
              if Para[J] = ' ' then
                Inc(J);
              Continue;
            end
            else
            begin
              SetLength(OutLines, Count + 1);
              OutLines[Count] := Line;
              Inc(Count);
              Line := Ch;
              Inc(J, CL);
              Continue;
            end;
          end
          else
          begin
            Line := Candidate;
            Inc(J, CL);
          end;
        end;
        if Line <> '' then
        begin
          SetLength(OutLines, Count + 1);
          OutLines[Count] := Line;
          Inc(Count);
        end;
      end;
      Para := '';
      if I > N then
        Break;
      Inc(I);
    end
    else
    begin
      Para := Para + S[I];
      Inc(I);
    end;
  end;
  if Count = 0 then
  begin
    SetLength(OutLines, 1);
    OutLines[0] := '';
  end;
end;

procedure TZShellUI.BuildDetailBlocks(W: Integer);
var
  Lines: TStringArray;
  I, P, N, BlockCount, K: Integer;
  Raw, L, LabelPart, ValuePart, Paragraph: string;
  B: TZDetailBlock;
  WrapLines: TStringArray;
  ContentW: Single;
  Key: string;
  procedure FlushParagraph;
  var
    Q: Integer;
  begin
    if Trim(Paragraph) = '' then
      Exit;
    B.Kind := 0;
    B.LabelText := '';
    B.ValueText := Paragraph;
    WrapTo(Paragraph, W, 12.5, False, WrapLines);
    B.Lines := WrapLines;
    B.H := 0;
    for Q := 0 to High(WrapLines) do
      B.H := B.H + 21;
    B.H := B.H + 8;
    Inc(BlockCount);
    SetLength(FBlocks, BlockCount);
    FBlocks[BlockCount - 1] := B;
    Paragraph := '';
  end;
begin
  Key := FModel^.Detail.Title + '|' + IntToStr(Length(FModel^.Detail.BodyText)) + '|' +
    IntToStr(W) + '|' + FModel^.Detail.BodyText;
  if (Key = FBlocksKey) and (Length(FBlocks) >= 0) and (Key <> '') then
    Exit;
  FBlocksKey := Key;
  SetLength(FBlocks, 0);
  BlockCount := 0;
  Raw := StringReplace(FModel^.Detail.BodyText, #13#10, #10, [rfReplaceAll]);
  Raw := StringReplace(Raw, #13, #10, [rfReplaceAll]);
  SetLength(Lines, 0);
  Paragraph := '';
  P := Pos(#10, Raw);
  while True do
  begin
    if P > 0 then
    begin
      L := Copy(Raw, 1, P - 1);
      Raw := Copy(Raw, P + 1, MaxInt);
    end
    else
    begin
      L := Raw;
      Raw := '';
    end;
    L := Trim(L);
    if L = '' then
    begin
      FlushParagraph;
      if P <= 0 then
        Break;
      P := Pos(#10, Raw);
      Continue;
    end;
    if (Copy(L, 1, 3) = '· ') or (Copy(L, 1, 4) = '• ') or ((Length(L) > 2) and (L[1] = '-') and (L[2] = ' ')) then
    begin
      FlushParagraph;
      if Copy(L, 1, 3) = '· ' then
        ValuePart := Trim(Copy(L, 3, MaxInt))
      else if Copy(L, 1, 4) = '• ' then
        ValuePart := Trim(Copy(L, 4, MaxInt))
      else
        ValuePart := Trim(Copy(L, 2, MaxInt));
      B.Kind := 2;
      B.LabelText := '';
      B.ValueText := ValuePart;
      WrapTo(ValuePart, W - 22, 12.5, False, WrapLines);
      B.Lines := WrapLines;
      B.H := 0;
      for K := 0 to High(WrapLines) do
        B.H := B.H + 21;
      B.H := B.H + 6;
      Inc(BlockCount);
      SetLength(FBlocks, BlockCount);
      FBlocks[BlockCount - 1] := B;
    end
    else
    begin
      { Detect key-value row: label <= 14 chars before full-width colon or ASCII colon. }
      N := Pos('：', L);
      if N > 0 then
      begin
        LabelPart := Trim(Copy(L, 1, N - 1));
        ValuePart := Trim(Copy(L, N + Length('：'), MaxInt));
      end
      else
      begin
        N := Pos(':', L);
        if N > 0 then
        begin
          LabelPart := Trim(Copy(L, 1, N - 1));
          ValuePart := Trim(Copy(L, N + 1, MaxInt));
        end
        else
        begin
          LabelPart := '';
          ValuePart := '';
        end;
      end;
      if (N >= 2) and (N <= 18) and (Copy(L, 1, 4) <> 'http') then
      begin
        if (LabelPart <> '') and (ValuePart <> '') and (Pos(' ', LabelPart) < 1) then
        begin
          FlushParagraph;
          ContentW := W - 102;
          if ContentW < 60 then ContentW := 60;
          B.Kind := 1;
          B.LabelText := LabelPart;
          B.ValueText := ValuePart;
          WrapTo(ValuePart, ContentW, 12, False, WrapLines);
          B.Lines := WrapLines;
          B.H := 0;
          for K := 0 to High(WrapLines) do
            B.H := B.H + 19;
          B.H := B.H + 12;
          if B.H < 38 then B.H := 38;
          Inc(BlockCount);
          SetLength(FBlocks, BlockCount);
          FBlocks[BlockCount - 1] := B;
          if P <= 0 then
            Break;
          P := Pos(#10, Raw);
          Continue;
        end;
      end;
      if Paragraph <> '' then
        Paragraph := Paragraph + #10 + L
      else
        Paragraph := L;
    end;
    if P <= 0 then
      Break;
    P := Pos(#10, Raw);
  end;
  FlushParagraph;

  FBodyTotalH := 0;
  for I := 0 to High(FBlocks) do
  begin
    FBodyTotalH := FBodyTotalH + FBlocks[I].H + (FBlocks[I].H * 0) + 8;
  end;
  FBodyTotalH := FBodyTotalH + 16;
end;

procedure TZShellUI.DrawDetailBlocks(const Clip: TRect; Top: Single; W: Integer);
var
  I, K, Y, TextY: Integer;
  X: Integer;
  B: TZDetailBlock;
  YF: Single;
begin
  X := Clip.Left;
  YF := Top - FDetailScroll;
  FSurface.PushClipRect(Clip.Left, Clip.Top, Clip.Right - Clip.Left, Clip.Bottom - Clip.Top);
  for I := 0 to High(FBlocks) do
  begin
    B := FBlocks[I];
    Y := Round(YF);
    if (YF + B.H >= Clip.Top) and (YF <= Clip.Bottom) then
    begin
      if B.Kind = 1 then
      begin
        FSurface.FillRoundRect(X, Y, W, Round(B.H) - 4, 9, FPal.Surface2);
        FSurface.Text(B.LabelText, X + 12, Y + 11, 88, 11, FPal.Muted, False, zaLeft, True);
        TextY := Y + 8;
        for K := 0 to High(B.Lines) do
        begin
          FSurface.Text(B.Lines[K], X + 100, TextY, W - 112, 12, FPal.Text2, False, zaLeft, False);
          Inc(TextY, 19);
        end;
      end
      else if B.Kind = 2 then
      begin
        FSurface.FillCircle(X + 6, Y + 12, 2.8, FPal.Accent);
        TextY := Y + 2;
        for K := 0 to High(B.Lines) do
        begin
          FSurface.Text(B.Lines[K], X + 18, TextY, W - 18, 12.5, FPal.Text2, False, zaLeft, False);
          Inc(TextY, 21);
        end;
      end
      else
      begin
        TextY := Y + 2;
        for K := 0 to High(B.Lines) do
        begin
          FSurface.Text(B.Lines[K], X, TextY, W, 12.5, FPal.Text2, False, zaLeft, False);
          Inc(TextY, 21);
        end;
      end;
    end;
    YF := YF + B.H + 8;
  end;
  FSurface.ResetClip;
end;

procedure TZShellUI.DrawDetailCard;
var
  X, Y, W, H, Pad, HeaderH, GX, GY, Cols, GW, GH, ThumbW, ThumbH, I, Rows, ImgCount, RestY: Integer;
  D: TZShellDetail;
  StatusBg, StatusFg, ToneBg, ToneFg, BtnBg, NoticeFg: TZColor;
  BodyTop, BodyBottom: Single;
  GalleryMax: Integer;
  FileName: string;
  Hov: Boolean;
  NoticeRect: TRect;
  BX, BW, NoticeMaxW, BtnTotal: Integer;
  C: string;
begin
  X := FDetailX;
  Y := FDetailY;
  W := FDetailW;
  H := FDetailH;
  FSurface.FillRoundRect(X, Y, W, H, 14, FPal.Surface);
  FSurface.StrokeRoundRect(X, Y, W, H, 14, FPal.Border, 1);
  D := FModel^.Detail;

  if not D.HasItem then
  begin
    { Empty state: simple stacked layers illustration }
    GX := X + W div 2;
    GY := Y + H div 2 - 62;
    FSurface.FillRoundRect(GX - 46, GY - 26, 92, 62, 12, FPal.Surface2);
    FSurface.StrokeRoundRect(GX - 46, GY - 26, 92, 62, 12, FPal.Border, 1);
    FSurface.FillRoundRect(GX - 32, GY - 40, 92, 62, 12, FPal.Surface);
    FSurface.StrokeRoundRect(GX - 32, GY - 40, 92, 62, 12, FPal.Border, 1);
    FSurface.FillRoundRect(GX - 18, GY - 26, 22, 22, 6, FPal.AccentSoft);
    FSurface.Text('Z', GX - 18, GY - 22, 22, 12, FPal.Accent, True, zaCenter, False);
    FSurface.Line(GX + 12, GY - 17, GX + 44, GY - 17, FPal.Border, 2);
    FSurface.Line(GX + 12, GY - 8, GX + 34, GY - 8, FPal.Border, 2);
    FSurface.Text('选择左侧资料查看详情', GX - 180, GY + 50, 360, 16, FPal.Text, True, zaCenter, False);
    FSurface.Text('可浏览预览图、依赖说明，并直接运行或打开下载入口', GX - 220, GY + 78, 440, 12, FPal.Muted, False, zaCenter, True);
    Exit;
  end;

  Pad := 20;
  { Header: eyebrow + title + subtitle + status pill }
  if D.KindCode = 'demo' then
    ToneBg := FPal.AccentSoft
  else if D.KindCode = 'repo' then
    ToneBg := FPal.RepoBg
  else if D.KindCode = 'model' then
    ToneBg := FPal.ModelBg
  else if D.KindCode = 'knowledge' then
    ToneBg := FPal.KnowBg
  else if D.KindCode = 'project' then
    ToneBg := FPal.SuccessSoft
  else
    ToneBg := FPal.InfoSoft;
  KindColors(D.KindCode, ToneBg, ToneFg);
  DrawPill(X + Pad, Y + 16, D.KindLabel, ToneBg, ToneFg, 11);

  if D.StatusText <> '' then
  begin
    if D.StatusTone = 1 then
    begin
      StatusBg := FPal.SuccessSoft; StatusFg := FPal.Success;
    end
    else if D.StatusTone = 2 then
    begin
      StatusBg := FPal.WarningSoft; StatusFg := FPal.Warning;
    end
    else if D.StatusTone = 3 then
    begin
      StatusBg := FPal.InfoSoft; StatusFg := FPal.Info;
    end
    else
    begin
      StatusBg := FPal.Surface3; StatusFg := FPal.Text2;
    end;
    C := D.StatusText;
    { status pill aligned right, leave room for padding }
    if PillWidth(C, 10.5) > 0 then
      DrawPill(X + W - Pad - PillWidth(C, 10.5), Y + 16, C, StatusBg, StatusFg, 10.5);
  end;

  FSurface.Text(D.Title, X + Pad, Y + 44, W - Pad * 2, 21, FPal.Text, True, zaLeft, True);
  FSurface.Text(D.Subtitle, X + Pad, Y + 78, W - Pad * 2, 12, FPal.Muted, False, zaLeft, True);

  HeaderH := 108;

  { Gallery (fixed inside card header area, up to 6 thumbnails in 3 columns) }
  ImgCount := Length(D.GalleryFiles);
  if ImgCount > 6 then
    ImgCount := 6;
  if ImgCount > 0 then
  begin
    Cols := 3;
    if ImgCount = 1 then
      Cols := 1
    else if ImgCount = 2 then
      Cols := 2;
    GX := X + Pad;
    GY := Y + HeaderH;
    GW := W - Pad * 2;
    ThumbW := (GW - (Cols - 1) * 10) div Cols;
    ThumbH := 92;
    Rows := (ImgCount + Cols - 1) div Cols;
    GH := Rows * ThumbH + (Rows - 1) * 10;
    for I := 0 to ImgCount - 1 do
    begin
      FileName := D.GalleryFiles[I];
      Hov := Hover('gallery', I);
      RestY := GY + (I div Cols) * (ThumbH + 10);
      GX := X + Pad + (I mod Cols) * (ThumbW + 10);
      FSurface.FillRoundRect(GX, RestY, ThumbW, ThumbH, 10, FPal.Surface2);
      if not FSurface.DrawImage(FileName, GX, RestY, ThumbW, ThumbH, 10) then
      begin
        FSurface.FillRoundRect(GX, RestY, ThumbW, ThumbH, 10, FPal.Surface2);
        FSurface.StrokeCircle(GX + ThumbW / 2, RestY + ThumbH / 2 - 4, 13, FPal.Border, 1.5);
        FSurface.Line(GX + ThumbW / 2 - 8, RestY + ThumbH / 2 - 10, GX + ThumbW / 2 + 9, RestY + ThumbH / 2 - 1, FPal.Muted, 1.5);
        FSurface.Line(GX + ThumbW / 2 - 8, RestY + ThumbH / 2 + 8, GX + ThumbW / 2 + 9, RestY + ThumbH / 2 - 1, FPal.Muted, 1.5);
      end;
      if Hov then
        FSurface.StrokeRoundRect(GX, RestY, ThumbW, ThumbH, 10, FPal.Accent, 2)
      else
        FSurface.StrokeRoundRect(GX, RestY, ThumbW, ThumbH, 10, FPal.Border, 1);
      if (I = ImgCount - 1) and (D.GalleryTotal > ImgCount) then
      begin
        C := '+' + IntToStr(D.GalleryTotal - ImgCount);
        FSurface.FillRoundRect(GX + ThumbW - 42, RestY + 8, 34, 20, 10, ZRGB($0F, $17, $2A, 170));
        FSurface.Text(C, GX + ThumbW - 42, RestY + 11, 34, 10.5, ZRGB($FF, $FF, $FF), True, zaCenter, False);
      end;
      if Hov then
      begin
        FSurface.FillRoundRect(GX + 8, RestY + ThumbH - 26, 64, 18, 9, ZRGB($0F, $17, $2A, 180));
        FSurface.Text('查看大图', GX + 8, RestY + ThumbH - 23, 64, 9.5, ZRGB($FF, $FF, $FF), True, zaCenter, False);
      end;
      AddRegion('gallery', GX, RestY, ThumbW, ThumbH, I, '', True, True);
    end;
    Inc(HeaderH, GH + 12);
  end;

  { Divider under header }
  RestY := Y + HeaderH;
  FSurface.Line(X + Pad, RestY - 0.5, X + W - Pad, RestY - 0.5, FPal.BorderSoft, 1);

  { Notice / action bar at bottom }
  FDetailActionY := Y + H - 64;
  FSurface.Line(X + 1, FDetailActionY - 0.5, X + W - 1, FDetailActionY - 0.5, FPal.BorderSoft, 1);
  FSurface.FillRoundRect(X + 1, FDetailActionY + 1, W - 2, 62, 0, FPal.Surface);

  { Notice on the left (with tone dot) }
  NoticeRect := ZR(X + Pad, FDetailActionY + 12, X + W - Pad, FDetailActionY + 52);
  NoticeFg := FPal.Muted;
  if D.NoticeTone = 1 then NoticeFg := FPal.Success
  else if D.NoticeTone = 2 then NoticeFg := FPal.Warning
  else if D.NoticeTone = 3 then NoticeFg := FPal.Info;
  if D.Notice <> '' then
  begin
    { Reserve exactly the width used by the action buttons on the right }
    BtnTotal := 0;
    if (D.BtnCaption[3] <> '') and D.BtnEnabled[3] then
      Inc(BtnTotal, Round(FSurface.TextWidth(D.BtnCaption[3], 12, False)) + 36 + 8);
    if (D.BtnCaption[2] <> '') and D.BtnEnabled[2] then
      Inc(BtnTotal, Round(FSurface.TextWidth(D.BtnCaption[2], 12, False)) + 36 + 8);
    if (D.BtnCaption[1] <> '') and D.BtnEnabled[1] then
      Inc(BtnTotal, Round(FSurface.TextWidth(D.BtnCaption[1], 12, False)) + 36 + 8);
    if D.BtnCaption[0] <> '' then
    begin
      BW := Round(FSurface.TextWidth(D.BtnCaption[0], 12.5, True)) + 44;
      if BW < 108 then BW := 108;
      Inc(BtnTotal, BW + 8);
    end;
    if D.NoticeTone > 0 then
      FSurface.FillCircle(X + Pad + 4, FDetailActionY + 32, 3.2, NoticeFg);
    NoticeMaxW := W - Pad * 2 - 12 - BtnTotal - 10;
    if NoticeMaxW < 80 then NoticeMaxW := 80;
    FSurface.PushClipRect(X + Pad + 12, FDetailActionY + 10, NoticeMaxW, 44);
    FSurface.Text(D.Notice, X + Pad + 12, FDetailActionY + 22, NoticeMaxW, 11.5, NoticeFg, False, zaLeft, True);
    FSurface.ResetClip;
  end;

  { Action buttons aligned right: [open URL/Open folder/Secondary] then Primary (rightmost) }
  BX := X + W - Pad;
  BW := 0;
  if (D.BtnCaption[3] <> '') and D.BtnEnabled[3] then
  begin
    BW := Round(FSurface.TextWidth(D.BtnCaption[3], 12, False)) + 36;
    Dec(BX, BW);
    Button(D.BtnCaption[3], 'openurl', BX, FDetailActionY + 15, BW, 34, 0);
    Dec(BX, 8);
  end;
  if (D.BtnCaption[2] <> '') and D.BtnEnabled[2] then
  begin
    BW := Round(FSurface.TextWidth(D.BtnCaption[2], 12, False)) + 36;
    Dec(BX, BW);
    Button(D.BtnCaption[2], 'openfolder', BX, FDetailActionY + 15, BW, 34, 0);
    Dec(BX, 8);
  end;
  if (D.BtnCaption[1] <> '') and D.BtnEnabled[1] then
  begin
    BW := Round(FSurface.TextWidth(D.BtnCaption[1], 12, False)) + 36;
    Dec(BX, BW);
    Button(D.BtnCaption[1], 'secondary', BX, FDetailActionY + 15, BW, 34, 0);
    Dec(BX, 8);
  end;
  if D.BtnCaption[0] <> '' then
  begin
    BW := Round(FSurface.TextWidth(D.BtnCaption[0], 12.5, True)) + 44;
    if BW < 108 then BW := 108;
    Dec(BX, BW);
    Button(D.BtnCaption[0], 'primary', BX, FDetailActionY + 14, BW, 36, 1, D.BtnEnabled[0]);
  end;

  { Body area }
  BodyTop := Y + HeaderH + 8;
  BodyBottom := FDetailActionY - 6;
  FDetailBodyRect := ZR(X + Pad, Round(BodyTop), X + W - Pad, Round(BodyBottom));
  if BodyBottom - BodyTop < 24 then
    Exit;
  BuildDetailBlocks(W - Pad * 2);
  FDetailScroll := ClampF(FDetailScroll, 0, Max(0, FBodyTotalH - (BodyBottom - BodyTop)));
  AddRegion('detail.body', FDetailBodyRect.Left, FDetailBodyRect.Top,
    FDetailBodyRect.Right - FDetailBodyRect.Left, FDetailBodyRect.Bottom - FDetailBodyRect.Top, 0, '', False, True);
  DrawDetailBlocks(FDetailBodyRect, BodyTop, W - Pad * 2);

  { subtle scroll bar for detail body if scrollable }
  if FBodyTotalH > (BodyBottom - BodyTop) then
  begin
    GalleryMax := Round(BodyBottom - BodyTop);
    ThumbH := Round(GalleryMax * (BodyBottom - BodyTop) / FBodyTotalH);
    if ThumbH < 28 then ThumbH := 28;
    ThumbW := 4;
    RestY := Round(BodyTop + (FDetailScroll / (FBodyTotalH - (BodyBottom - BodyTop))) * (GalleryMax - ThumbH));
    FSurface.FillRoundRect(X + W - 10, RestY, ThumbW, ThumbH, 2, ZAlpha(FPal.Muted, 170));
  end;
end;

procedure TZShellUI.DrawStatusBar;
var
  Y: Integer;
  LeftText, RightText: string;
begin
  Y := FHeight - FStatusH;
  FSurface.FillRect(0, Y, FWidth, FStatusH, FPal.Surface2);
  FSurface.Line(0, Y + 0.5, FWidth, Y + 0.5, FPal.BorderSoft, 1);
  LeftText := FModel^.Activity;
  if LeftText = '' then
    LeftText := '就绪';
  FSurface.FillCircle(14, Y + FStatusH / 2, 3, FPal.Success);
  FSurface.Text(LeftText, 24, Y + 6, FWidth - 520, 10.5, FPal.Text2, False, zaLeft, True);
  RightText := '仓库 ' + IntToStr(FModel^.CountRepos) + '  ·  Demo ' + IntToStr(FModel^.CountDemos) +
    '  ·  模型 ' + IntToStr(FModel^.CountModels) + '  ·  知识 ' + IntToStr(FModel^.CountKnowledge);
  FSurface.Text(RightText, FWidth - 480, Y + 6, 400, 10.5, FPal.Muted, False, zaRight, True);
  FSurface.Text('zpascal.net', FWidth - 76, Y + 6, 64, 10.5, FPal.Accent, True, zaRight, False);
  AddRegion('site', FWidth - 84, Y + 2, 76, FStatusH - 4, 0, '', True, True);
end;

procedure TZShellUI.DrawTaskDock;
var
  W, H, X, Y, BarW, FillW, Pct: Integer;
  C: string;
  Phase: Single;
begin
  if not FModel^.Busy then
    Exit;
  W := 430;
  H := 86;
  X := FWidth - W - 24;
  Y := FHeight - FStatusH - H - 14;
  { shadow + card }
  FSurface.FillRoundRect(X + 2, Y + 4, W, H, 14, FPal.Shadow);
  FSurface.FillRoundRect(X, Y, W, H, 14, FPal.Surface);
  FSurface.StrokeRoundRect(X, Y, W, H, 14, FPal.Border, 1);
  FSurface.Text(FModel^.TaskTitle, X + 18, Y + 13, W - 120, 13, FPal.Text, True, zaLeft, True);
  C := IntToStr(ClampI(FModel^.TaskPercent, 0, 100)) + '%';
  FSurface.Text(C, X + W - 72, Y + 14, 54, 12, FPal.Accent, True, zaRight, False);
  if FModel^.TaskCanCancel then
    FSurface.Text('取消', X + W - 54, Y + 36, 40, 10.5, FPal.Muted, False, zaRight, False);
  if FModel^.TaskCanCancel then
    AddRegion('task.cancel', X + W - 68, Y + 30, 60, 24, 0, '', True, True);
  FSurface.Text(FModel^.TaskStage, X + 18, Y + 35, W - 96, 11, FPal.Muted, False, zaLeft, True);

  BarW := W - 36;
  FSurface.FillRoundRect(X + 18, Y + 62, BarW, 6, 3, FPal.Surface3);
  Pct := ClampI(FModel^.TaskPercent, 0, 100);
  FillW := Round(BarW * Pct / 100);
  if FillW > 0 then
    FSurface.FillRoundRect(X + 18, Y + 62, Max(6, FillW), 6, 3, FPal.Accent);
  if FAnimations and (Pct < 100) then
  begin
    Phase := TickPhase(1600);
    FSurface.PushClipRect(X + 18, Y + 62, BarW, 6);
    if FillW > 0 then
      FSurface.FillRoundRect(X + 18 - 40 + Round((FillW + 80) * Phase), Y + 62, 30, 6, 3, ZAlpha(FPal.OnAccent, 90));
    FSurface.ResetClip;
  end;
end;

procedure TZShellUI.DrawToast;
var
  Age: QWord;
  W, H, X, Y, Slide: Integer;
  A: Byte;
  Bg, Fg: TZColor;
begin
  if (FModel^.ToastText = '') or (FModel^.ToastTick = 0) then
    Exit;
  Age := GetTickCount64 - FModel^.ToastTick;
  if Age > 4200 then
    Exit;
  W := 360;
  H := 54;
  X := FWidth - W - 24;
  Y := FHeight - FStatusH - H - 18;
  if FModel^.Busy then
    Dec(Y, 96);
  Slide := 0;
  A := 255;
  if Age < 180 then
  begin
    Slide := Round(18 * (1 - Age / 180));
    A := Byte(Round(255 * Age / 180));
  end
  else if Age > 3800 then
  begin
    Slide := Round(16 * ((Age - 3800) / 400));
    A := Byte(Round(255 * (1 - (Age - 3800) / 400)));
  end;
  Y := Y + Slide;
  Bg := FPal.Surface;
  Fg := FPal.Text2;
  FSurface.FillRoundRect(X + 2, Y + 3, W, H, 12, ZAlpha(FPal.Shadow, Byte((FPal.Shadow shr 24) * A div 255)));
  FSurface.FillRoundRect(X, Y, W, H, 12, ZAlpha(Bg, A));
  FSurface.StrokeRoundRect(X, Y, W, H, 12, ZAlpha(FPal.Border, A), 1);
  case FModel^.ToastTone of
    1: FSurface.FillCircle(X + 22, Y + 27, 4.5, ZAlpha(FPal.Success, A));
    2: FSurface.FillCircle(X + 22, Y + 27, 4.5, ZAlpha(FPal.Warning, A));
    3: FSurface.FillCircle(X + 22, Y + 27, 4.5, ZAlpha(FPal.Danger, A));
  else
    FSurface.FillCircle(X + 22, Y + 27, 4.5, ZAlpha(FPal.Info, A));
  end;
  FSurface.Text(FModel^.ToastText, X + 36, Y + 17, W - 50, 12, ZAlpha(Fg, A), False, zaLeft, True);
end;

procedure TZShellUI.DrawStartupOverlay;
var
  W, H, X, Y, CX, CY: Integer;
begin
  if not FModel^.StartupSyncing then
    Exit;
  FSurface.FillRect(0, FTopH, FWidth, FHeight - FTopH, FPal.Scrim);
  W := 420;
  H := 178;
  X := (FWidth - W) div 2;
  Y := (FHeight - H) div 2;
  FSurface.FillRoundRect(X + 3, Y + 6, W, H, 16, FPal.Shadow);
  FSurface.FillRoundRect(X, Y, W, H, 16, FPal.Surface);
  FSurface.StrokeRoundRect(X, Y, W, H, 16, FPal.Border, 1);
  CX := X + W div 2;
  CY := Y + 48;
  DrawSpinner(CX, CY, 18, FPal.Accent);
  FSurface.Text('正在同步 zpascal.net 数据', X + 20, Y + 82, W - 40, 15.5, FPal.Text, True, zaCenter, False);
  if FModel^.StartupText <> '' then
    FSurface.Text(FModel^.StartupText, X + 24, Y + 110, W - 48, 11.5, FPal.Text2, False, zaCenter, True);
  if FModel^.StartupDetail <> '' then
    FSurface.Text(FModel^.StartupDetail, X + 24, Y + 134, W - 48, 10.5, FPal.Muted, False, zaCenter, True);
end;

{ ---------------- Community centre ---------------- }

procedure TZShellUI.DrawModalHeader(const R: TRect);
var
  Tabs: array[0..2] of string;
  I, TX, TW: Integer;
  Active: Boolean;
  Comm: TZCommunity;
begin
  Comm := FModel^.Community;
  if Comm = nil then Exit;
  FSurface.FillRoundRect(R.Left, R.Top, R.Right - R.Left, 64, 16, FPal.Surface);
  FSurface.Text('社区中心', R.Left + 24, R.Top + 14, 140, 19, FPal.Text, True, zaLeft, False);
  FSurface.Text('zpascal.net 账号、站内消息与官方动态', R.Left + 24, R.Top + 40, 260, 11, FPal.Muted, False, zaLeft, False);
  Tabs[0] := '消息'; Tabs[1] := '动态推送'; Tabs[2] := '联系老张';
  TX := R.Left + R.Right - R.Left - 500;
  if TX < R.Left + 250 then TX := R.Left + 250;
  for I := 0 to 2 do
  begin
    Active := Comm.Tab = I;
    TW := 88;
    if (I = 0) and (Comm.Unread > 0) then
      Tabs[I] := '消息 ' + IntToStr(Comm.Unread);
    if Active then
    begin
      FSurface.FillRoundRect(TX, R.Top + 16, TW, 32, 9, FPal.AccentSoft);
      FSurface.Text(Tabs[I], TX, R.Top + 24, TW, 12, FPal.Accent, True, zaCenter, False);
    end
    else
    begin
      if Hover('comm.tab', I) then
        FSurface.FillRoundRect(TX, R.Top + 16, TW, 32, 9, FPal.Hover);
      FSurface.Text(Tabs[I], TX, R.Top + 24, TW, 12, FPal.Text2, False, zaCenter, False);
    end;
    AddRegion('comm.tab', TX, R.Top + 16, TW, 32, I, '', True, True);
    Inc(TX, TW + 4);
  end;
  { Close button right }
  if Hover('comm.close') then
    FSurface.FillRoundRect(R.Right - 46, R.Top + 16, 32, 32, 8, FPal.Hover);
  FSurface.Text('×', R.Right - 46, R.Top + 20, 32, 18, FPal.Text2, False, zaCenter, False);
  AddRegion('comm.close', R.Right - 48, R.Top + 14, 36, 36, 0, '', True, True);
  FSurface.Line(R.Left + 1, R.Top + 63.5, R.Right - 1, R.Top + 63.5, FPal.BorderSoft, 1);
end;

procedure TZShellUI.DrawModalFooterHint(const R: TRect);
var
  Comm: TZCommunity;
  C: string;
begin
  Comm := FModel^.Community;
  if Comm = nil then Exit;
  FSurface.Line(R.Left + 1, R.Bottom - 40.5, R.Right - 1, R.Bottom - 40.5, FPal.BorderSoft, 1);
  if Comm.Busy then
  begin
    DrawSpinner(R.Left + 28, R.Bottom - 21, 6, FPal.Accent);
    C := Comm.BusyText;
    if C = '' then C := '正在连接…';
  end
  else if Comm.Error <> '' then
    C := '⚠ ' + Comm.Error
  else if Comm.Info <> '' then
    C := '✓ ' + Comm.Info
  else if Comm.LoggedIn then
    C := '已登录：' + Comm.DisplayName + '（' + Comm.UserName + '）'
  else
    C := '登录后可收发站内消息与推送投稿；联系老张无需登录';
  if (not Comm.Busy) and (Comm.Error <> '') then
    FSurface.Text(C, R.Left + 24, R.Bottom - 27, R.Right - R.Left - 48, 11, FPal.Danger, False, zaLeft, True)
  else if (not Comm.Busy) and (Comm.Info <> '') then
    FSurface.Text(C, R.Left + 24, R.Bottom - 27, R.Right - R.Left - 48, 11, FPal.Success, False, zaLeft, True)
  else
    FSurface.Text(C, R.Left + 42, R.Bottom - 27, R.Right - R.Left - 60, 11, FPal.Muted, False, zaLeft, True);
end;

procedure TZShellUI.DrawCommunity;
var
  ScrimR, R, Content: TRect;
begin
  if (FModel^.Community = nil) or (not FModel^.Community.Open) then
    Exit;
  FSurface.FillRect(0, 0, FWidth, FHeight, FPal.Scrim);
  AddRegion('comm.scrim', 0, 0, FWidth, FHeight, 0, '', False, True);
  R := FModalRect;
  FModalRect := R;
  FSurface.FillRoundRect(R.Left + 4, R.Top + 8, R.Right - R.Left, R.Bottom - R.Top, 16, FPal.Shadow);
  FSurface.FillRoundRect(R.Left, R.Top, R.Right - R.Left, R.Bottom - R.Top, 16, FPal.Surface);
  FSurface.StrokeRoundRect(R.Left, R.Top, R.Right - R.Left, R.Bottom - R.Top, 16, FPal.Border, 1);
  DrawModalHeader(R);
  Content := ZR(R.Left + 20, R.Top + 78, R.Right - 20, R.Bottom - 52);
  FModalContentRect := Content;
  FFeedRect := Content;
  case FModel^.Community.Tab of
    0: DrawCommunityMessages(Content);
    1: DrawCommunityFeed(Content);
    2: DrawCommunityContact(Content);
  end;
  DrawModalFooterHint(R);
end;

procedure TZShellUI.DrawCommunityLogin(const R: TRect);
var
  Comm: TZCommunity;
  X, Y, W: Integer;
  Mode: Boolean;
begin
  Comm := FModel^.Community;
  X := R.Left + (R.Right - R.Left - 520) div 2;
  Y := R.Top + 28;
  W := 520;
  FSurface.FillRoundRect(X, Y, W, 356, 14, FPal.Surface2);
  FSurface.StrokeRoundRect(X, Y, W, 356, 14, FPal.Border, 1);
  FSurface.Text('登录 zpascal.net', X + 28, Y + 22, W - 56, 17, FPal.Text, True, zaLeft, False);
  FSurface.Text('登录成功后会自动创建仅保存在本机的 Z-Studio 专用访问令牌。', X + 28, Y + 50, W - 56, 11.5, FPal.Muted, False, zaLeft, True);

  { mode toggle }
  Mode := Comm.TokenMode;
  if Mode then
  begin
    FSurface.FillRoundRect(X + 28, Y + 78, 116, 30, 8, FPal.AccentSoft);
    FSurface.Text('应用令牌', X + 28, Y + 86, 116, 11.5, FPal.Accent, True, zaCenter, False);
    FSurface.Text('账号密码', X + 148, Y + 86, 116, 11.5, FPal.Text2, False, zaCenter, False);
    AddRegion('comm.mode', X + 146, Y + 76, 118, 34, 0, '', True, True);
  end
  else
  begin
    FSurface.FillRoundRect(X + 28, Y + 78, 116, 30, 8, FPal.AccentSoft);
    FSurface.FillRoundRect(X + 148, Y + 78, 116, 30, 8, FPal.Surface3);
    FSurface.Text('账号密码', X + 28, Y + 86, 116, 11.5, FPal.Accent, True, zaCenter, False);
    FSurface.Text('应用令牌', X + 148, Y + 86, 116, 11.5, FPal.Text2, False, zaCenter, False);
    AddRegion('comm.mode', X + 146, Y + 76, 118, 34, 1, '', True, True);
  end;

  if not Mode then
  begin
    FSurface.Text('网站账号 / 邮箱', X + 28, Y + 126, 200, 11, FPal.Muted, False, zaLeft, False);
    FSurface.FillRoundRect(X + 28, Y + 146, W - 56, 38, 9, FPal.Surface);
    FSurface.StrokeRoundRect(X + 28, Y + 146, W - 56, 38, 9, FPal.Border, 1);
    SetInputRect('comm.user', X + 38, Y + 154, W - 76, 22);

    FSurface.Text('密码', X + 28, Y + 194, 200, 11, FPal.Muted, False, zaLeft, False);
    FSurface.FillRoundRect(X + 28, Y + 214, W - 56, 38, 9, FPal.Surface);
    FSurface.StrokeRoundRect(X + 28, Y + 214, W - 56, 38, 9, FPal.Border, 1);
    SetInputRect('comm.pass', X + 38, Y + 222, W - 76, 22);
  end
  else
  begin
    FSurface.Text('应用令牌（在网站个人中心生成，zsim_ 开头）', X + 28, Y + 126, W - 56, 11, FPal.Muted, False, zaLeft, False);
    FSurface.FillRoundRect(X + 28, Y + 146, W - 56, 38, 9, FPal.Surface);
    FSurface.StrokeRoundRect(X + 28, Y + 146, W - 56, 38, 9, FPal.Border, 1);
    SetInputRect('comm.token', X + 38, Y + 154, W - 76, 22);
    FSurface.Text('令牌只保存在当前 Windows 用户的应用数据目录中。', X + 28, Y + 198, W - 56, 11, FPal.Muted, False, zaLeft, True);
  end;

  if Mode then
    Button('使用令牌登录', 'comm.login.token', X + 28, Y + 268, 160, 38, 1)
  else
    Button('登录并连接', 'comm.login.pwd', X + 28, Y + 268, 160, 38, 1);
  Button('打开网站个人中心生成令牌', 'comm.open', X + 200, Y + 268, 220, 38, 0, True, 0, 'profile');
  FSurface.Text('账号与令牌由 zpascal.net 统一管理；Z-Studio 不保存你的网站密码。', X + 28, Y + 320, W - 56, 10.5, FPal.Muted, False, zaLeft, True);
end;

procedure TZShellUI.DrawCommunityMessages(const R: TRect);
var
  Comm: TZCommunity;
  LX, LY, LW, RX, RY, RW, RH, I, RowY, MsgY, BubbleW, BubbleX, InnerW: Integer;
  Wrapped: TStringArray;
  TH: TZCommunityThread;
  M: TZCommunityMsg;
  Hov, Sel: Boolean;
  C: string;
  AV: string;
  MaxScroll, MsgH, VisH: Single;
  Clip: TRect;
begin
  Comm := FModel^.Community;
  if Comm = nil then Exit;
  if not Comm.LoggedIn then
  begin
    DrawCommunityLogin(R);
    Exit;
  end;

  { Left: profile + conversation list }
  LX := R.Left;
  LY := R.Top;
  LW := 268;
  FSurface.FillRoundRect(LX, LY, LW, R.Bottom - R.Top, 12, FPal.Surface2);
  FSurface.StrokeRoundRect(LX, LY, LW, R.Bottom - R.Top, 12, FPal.BorderSoft, 1);
  { Profile header }
  FSurface.FillCircle(LX + 30, LY + 30, 16, FPal.AccentSoft);
  if Comm.DisplayName <> '' then AV := UTF8Copy(Comm.DisplayName, 1, 1) else AV := 'Z';
  FSurface.Text(AV, LX + 14, LY + 21, 32, 13, FPal.Accent, True, zaCenter, False);
  FSurface.Text(Comm.DisplayName, LX + 54, LY + 16, LW - 110, 12.5, FPal.Text, True, zaLeft, True);
  if Comm.IdentityStatus = 'verified' then
    C := '身份已核验'
  else if Comm.IdentityStatus = 'unverified' then
    C := '身份待补全'
  else
    C := Comm.IdentityLabel;
  if C = '' then C := Comm.UserName;
  FSurface.Text(C, LX + 54, LY + 35, LW - 110, 10.5,
    PickColor(Comm.IdentityStatus = 'verified', FPal.Success, FPal.Warning), False, zaLeft, True);
  if Hover('comm.logout') then
    FSurface.FillRoundRect(LX + LW - 58, LY + 18, 44, 24, 7, FPal.Hover);
  FSurface.Text('退出', LX + LW - 58, LY + 22, 44, 10.5, FPal.Muted, False, zaCenter, False);
  AddRegion('comm.logout', LX + LW - 60, LY + 16, 48, 28, 0, '', True, True);
  FSurface.Line(LX + 14, LY + 58.5, LX + LW - 14, LY + 58.5, FPal.BorderSoft, 1);

  FSurface.Text('最近会话', LX + 16, LY + 68, 120, 10.5, FPal.Muted, True, zaLeft, False);
  if Hover('comm.refresh') then
    FSurface.FillRoundRect(LX + LW - 58, LY + 64, 44, 22, 6, FPal.Hover);
  FSurface.Text('刷新', LX + LW - 58, LY + 68, 44, 10.5, FPal.Accent, False, zaCenter, False);
  AddRegion('comm.refresh', LX + LW - 60, LY + 62, 48, 26, 0, '', True, True);

  Clip := ZR(LX + 8, LY + 94, LX + LW - 8, R.Bottom - 8);
  FSurface.PushClipRect(Clip.Left, Clip.Top, Clip.Right - Clip.Left, Clip.Bottom - Clip.Top);
  if Length(Comm.Threads) = 0 then
  begin
    FSurface.Text('暂无会话', LX + 16, Clip.Top + 26, LW - 32, 12, FPal.Muted, False, zaCenter, False);
    FSurface.Text('登录网站后可在 im.html 添加好友并发起私信', LX + 20, Clip.Top + 48, LW - 40, 10.5, FPal.Muted, False, zaCenter, True);
  end
  else
  begin
    MaxScroll := Length(Comm.Threads) * 62 - (Clip.Bottom - Clip.Top);
    if MaxScroll < 0 then MaxScroll := 0;
    FThreadScroll := ClampF(FThreadScroll, 0, MaxScroll);
    for I := 0 to High(Comm.Threads) do
    begin
      TH := Comm.Threads[I];
      RowY := Clip.Top + I * 62 - Round(FThreadScroll);
      if (RowY + 58 < Clip.Top) or (RowY > Clip.Bottom) then Continue;
      Sel := TH.PeerId = Comm.ActivePeer;
      Hov := Hover('comm.thread', I);
      if Sel then
        FSurface.FillRoundRect(Clip.Left, RowY, Clip.Right - Clip.Left, 58, 9, FPal.Selection)
      else if Hov then
        FSurface.FillRoundRect(Clip.Left, RowY, Clip.Right - Clip.Left, 58, 9, FPal.Hover);
      FSurface.FillCircle(Clip.Left + 24, RowY + 29, 15, FPal.Surface3);
      if TH.Name <> '' then AV := UTF8Copy(TH.Name, 1, 1) else AV := '?';
      FSurface.Text(AV, Clip.Left + 9, RowY + 20, 30, 12, FPal.Text2, True, zaCenter, False);
      if TH.Online then
      begin
        FSurface.FillCircle(Clip.Left + 35, RowY + 40, 4, FPal.Surface);
        FSurface.FillCircle(Clip.Left + 35, RowY + 40, 2.8, FPal.Success);
      end;
      FSurface.Text(TH.Name, Clip.Left + 48, RowY + 10, Clip.Right - Clip.Left - 92, 12, FPal.Text, True, zaLeft, True);
      if TH.LastText <> '' then
        FSurface.Text(TH.LastText, Clip.Left + 48, RowY + 30, Clip.Right - Clip.Left - 56, 10.5, FPal.Muted, False, zaLeft, True);
      if TH.LastTime <> '' then
        FSurface.Text(TH.LastTime, Clip.Right - 48, RowY + 12, 44, 9.5, FPal.Muted, False, zaRight, False);
      if TH.Unread > 0 then
      begin
        C := IntToStr(TH.Unread);
        FSurface.FillRoundRect(Clip.Right - 34, RowY + 30, 24, 17, 8, FPal.Danger);
        FSurface.Text(C, Clip.Right - 34, RowY + 32, 24, 9.5, FPal.OnAccent, True, zaCenter, False);
      end;
      AddRegion('comm.thread', Clip.Left, RowY, Clip.Right - Clip.Left, 58, TH.PeerId, '', True, True);
    end;
  end;
  FSurface.ResetClip;

  { Right: active thread }
  RX := LX + LW + 12;
  RY := LY;
  RW := R.Right - RX;
  RH := R.Bottom - RY;
  FSurface.FillRoundRect(RX, RY, RW, RH, 12, FPal.Surface2);
  FSurface.StrokeRoundRect(RX, RY, RW, RH, 12, FPal.BorderSoft, 1);
  if Comm.ActivePeer <= 0 then
  begin
    FSurface.Text('选择一个会话查看消息', RX + 20, RY + RH div 2 - 20, RW - 40, 14, FPal.Text2, True, zaCenter, False);
    FSurface.Text('消息通过 zpascal.net 站内消息系统同步；发送前请先在网站补全 QQ 或微信号。', RX + 40, RY + RH div 2 + 8, RW - 80, 11, FPal.Muted, False, zaCenter, True);
    Exit;
  end;
  FSurface.Text(Comm.ActivePeerName, RX + 18, RY + 16, RW - 120, 14, FPal.Text, True, zaLeft, True);
  FSurface.Text('站内消息', RX + 18, RY + 38, 120, 10.5, FPal.Muted, False, zaLeft, False);
  FSurface.Line(RX + 1, RY + 60.5, RX + RW - 1, RY + 60.5, FPal.BorderSoft, 1);

  { Messages area + composer }
  VisH := RH - 60 - 70 - 8;
  Clip := ZR(RX + 10, RY + 68, RX + RW - 10, Round(RY + 68 + VisH));
  FSurface.PushClipRect(Clip.Left, Clip.Top, Clip.Right - Clip.Left, Clip.Bottom - Clip.Top);
  { compute heights simply by rendering from bottom: build heights on the fly from wrapped lines }
  MsgH := 0;
  for I := 0 to High(Comm.Messages) do
  begin
    InnerW := RW - 110;
    if InnerW < 120 then InnerW := 120;
    WrapTo(Comm.Messages[I].Body, InnerW, 12, False, Wrapped);
    MsgH := MsgH + (Length(Wrapped) * 19 + 20 + 22);
  end;
  MaxScroll := MsgH - (Clip.Bottom - Clip.Top);
  if MaxScroll < 0 then MaxScroll := 0;
  FMsgScroll := ClampF(FMsgScroll, 0, MaxScroll);
  if (not Comm.ActiveThreadLoaded) and (Length(Comm.Messages) = 0) then
  begin
    FSurface.Text('正在准备会话…', Clip.Left, Clip.Top + 26, Clip.Right - Clip.Left, 11.5, FPal.Muted, False, zaCenter, False);
  end
  else if Length(Comm.Messages) = 0 then
  begin
    FSurface.Text('还没有消息，发一条打个招呼吧', Clip.Left, Clip.Top + 26, Clip.Right - Clip.Left, 11.5, FPal.Muted, False, zaCenter, False);
  end
  else
  begin
    MsgY := Clip.Top + Round(MsgH - FMsgScroll);
    { if the content is shorter than the viewport, align to top }
    if MsgH < Clip.Bottom - Clip.Top then
      MsgY := Clip.Top + 8;
    for I := 0 to High(Comm.Messages) do
    begin
      M := Comm.Messages[I];
      InnerW := RW - 110;
      if InnerW < 120 then InnerW := 120;
      WrapTo(M.Body, InnerW, 12, False, Wrapped);
      BubbleW := 0;
      for RowY := 0 to High(Wrapped) do
        BubbleW := Max(BubbleW, Round(FSurface.TextWidth(Wrapped[RowY], 12, False)));
      BubbleW := BubbleW + 24;
      if BubbleW > RW - 80 then BubbleW := RW - 80;
      RH := Length(Wrapped) * 19 + 18;
      if M.Mine then
        BubbleX := Clip.Right - BubbleW - 10
      else
        BubbleX := Clip.Left + 10;
      if (MsgY + RH + 22 > Clip.Top) and (MsgY < Clip.Bottom) then
      begin
        if M.Mine then
          FSurface.FillRoundRect(BubbleX, MsgY, BubbleW, RH, 11, FPal.Accent)
        else
          FSurface.FillRoundRect(BubbleX, MsgY, BubbleW, RH, 11, FPal.Surface);
        if not M.Mine then
          FSurface.StrokeRoundRect(BubbleX, MsgY, BubbleW, RH, 11, FPal.BorderSoft, 1);
        for RowY := 0 to High(Wrapped) do
          FSurface.Text(Wrapped[RowY], BubbleX + 12, MsgY + 8 + RowY * 19, BubbleW - 24, 12,
            PickColor(M.Mine, FPal.OnAccent, FPal.Text2), False, zaLeft, False);
        FSurface.Text(M.TimeText, PickInt(M.Mine, BubbleX + BubbleW - 92, BubbleX + BubbleW + 2), MsgY + RH + 4, 88,
          9.5, FPal.Muted, False, PickAlign(M.Mine, zaRight, zaLeft), False);
      end;
      Inc(MsgY, RH + 24);
    end;
  end;
  FSurface.ResetClip;

  { Composer }
  FSurface.Line(RX + 1, R.Bottom - 70.5, RX + RW - 1, R.Bottom - 70.5, FPal.BorderSoft, 1);
  FSurface.FillRoundRect(RX + 12, R.Bottom - 58, RW - 104, 44, 9, FPal.Surface);
  FSurface.StrokeRoundRect(RX + 12, R.Bottom - 58, RW - 104, 44, 9, FPal.Border, 1);
  SetInputRect('comm.msg', RX + 20, R.Bottom - 50, RW - 120, 28);
  Button('发送', 'comm.send', RX + RW - 84, R.Bottom - 52, 72, 34, 1, not Comm.Busy);
end;

procedure TZShellUI.DrawCommunityFeed(const R: TRect);
var
  Comm: TZCommunity;
  LX, LY, LW, RX, RY, RW, I, LI, RowY, TextW, SumW, H: Integer;
  MetaText: string;
  FI: TZCommunityFeedItem;
  Clip: TRect;
  MaxScroll: Single;
  CardH: Integer;
  Lines: TStringArray;
begin
  Comm := FModel^.Community;
  if Comm = nil then Exit;
  { Left: official feed }
  LX := R.Left;
  LY := R.Top;
  LW := Round((R.Right - R.Left) * 0.56) - 8;
  FSurface.FillRoundRect(LX, LY, LW, R.Bottom - R.Top, 12, FPal.Surface2);
  FSurface.StrokeRoundRect(LX, LY, LW, R.Bottom - R.Top, 12, FPal.BorderSoft, 1);
  FSurface.Text('官方公告与动态', LX + 16, LY + 14, 200, 13.5, FPal.Text, True, zaLeft, False);
  if Hover('comm.refresh') then
    FSurface.FillRoundRect(LX + LW - 62, LY + 10, 48, 24, 7, FPal.Hover);
  FSurface.Text('刷新', LX + LW - 62, LY + 15, 48, 10.5, FPal.Accent, False, zaCenter, False);
  AddRegion('comm.refresh', LX + LW - 64, LY + 8, 52, 28, 0, '', True, True);

  Clip := ZR(LX + 8, LY + 46, LX + LW - 8, R.Bottom - 8);
  FSurface.PushClipRect(Clip.Left, Clip.Top, Clip.Right - Clip.Left, Clip.Bottom - Clip.Top);
  if Length(Comm.Feed) = 0 then
  begin
    if Comm.Busy then
      FSurface.Text('正在读取最新公告与动态…', Clip.Left, Clip.Top + 30, Clip.Right - Clip.Left, 12, FPal.Muted, False, zaCenter, False)
    else
    begin
      FSurface.Text('暂无动态或当前网络不可用', Clip.Left, Clip.Top + 30, Clip.Right - Clip.Left, 12, FPal.Muted, False, zaCenter, False);
      Button('重新加载', 'comm.refresh', Clip.Left + (Clip.Right - Clip.Left) div 2 - 52, Clip.Top + 62, 104, 32, 0);
    end;
  end
  else
  begin
    { Precompute total height with fixed card height based on wrapped summary }
    TextW := LW - 46;
    SumW := TextW - 74;
    if SumW < 160 then SumW := 160;
    MaxScroll := 0;
    for I := 0 to High(Comm.Feed) do
    begin
      WrapTo(Comm.Feed[I].Summary, SumW, 11.5, False, Lines);
      CardH := 46 + Length(Lines) * 18 + 12;
      MaxScroll := MaxScroll + CardH + 8;
    end;
    MaxScroll := MaxScroll - (Clip.Bottom - Clip.Top);
    if MaxScroll < 0 then MaxScroll := 0;
    FFeedScroll := ClampF(FFeedScroll, 0, MaxScroll);
    RowY := Clip.Top - Round(FFeedScroll);
    for I := 0 to High(Comm.Feed) do
    begin
      FI := Comm.Feed[I];
      WrapTo(FI.Summary, SumW, 11.5, False, Lines);
      H := 46 + Length(Lines) * 18 + 12;
      if (RowY + H >= Clip.Top) and (RowY <= Clip.Bottom) then
      begin
        FSurface.FillRoundRect(Clip.Left, RowY, Clip.Right - Clip.Left, H, 10, FPal.Surface);
        FSurface.StrokeRoundRect(Clip.Left, RowY, Clip.Right - Clip.Left, H, 10, FPal.BorderSoft, 1);
        DrawPill(Clip.Left + 12, RowY + 12, FI.Tag, FPal.AccentSoft, FPal.Accent, 10);
        FSurface.Text(FI.Title, Clip.Left + 12, RowY + 36, TextW, 12.5, FPal.Text, True, zaLeft, True);
        for LI := 0 to High(Lines) do
          FSurface.Text(Lines[LI], Clip.Left + 12, RowY + 58 + LI * 18, SumW, 11.5, FPal.Text2, False, zaLeft, False);
        if FI.Meta <> '' then
        begin
          MetaText := FI.Meta;
          if (Length(MetaText) >= 16) and (MetaText[11] = 'T') then
          begin
            MetaText := Copy(MetaText, 1, 16);
            MetaText[11] := ' ';
          end;
          FSurface.Text(MetaText, Clip.Right - 176, RowY + 14, 164, 10, FPal.Muted, False, zaRight, True);
        end;
        if FI.Url <> '' then
        begin
          FSurface.Text('查看 ↗', Clip.Right - 72, RowY + H - 24, 60, 10.5, FPal.Accent, True, zaRight, False);
          AddRegion('comm.open', Clip.Left, RowY, Clip.Right - Clip.Left, H, 0, FI.Url, True, True);
        end;
      end;
      Inc(RowY, H + 8);
    end;
  end;
  FSurface.ResetClip;

  { Right: push submission }
  RX := LX + LW + 12;
  RY := LY;
  RW := R.Right - RX;
  FSurface.FillRoundRect(RX, RY, RW, R.Bottom - RY, 12, FPal.Surface2);
  FSurface.StrokeRoundRect(RX, RY, RW, R.Bottom - RY, 12, FPal.BorderSoft, 1);
  FSurface.Text('推送到 Z-Studio', RX + 18, RY + 14, RW - 36, 13.5, FPal.Text, True, zaLeft, False);
  FSurface.Text('把 Demo、工具或文章推荐给运营团队，审核后进入网站与客户端。', RX + 18, RY + 40, RW - 36, 11, FPal.Muted, False, zaLeft, True);

  if not Comm.LoggedIn then
  begin
    FSurface.Text('登录网站账号后即可推送投稿', RX + 18, RY + 96, RW - 36, 12, FPal.Text2, True, zaLeft, False);
    Button('登录网站账号', 'comm.loginprompt', RX + 18, RY + 128, 140, 36, 1);
  end
  else
  begin
    if Comm.IdentityStatus <> 'verified' then
    begin
      FSurface.FillRoundRect(RX + 18, RY + 78, RW - 36, 64, 9, FPal.WarningSoft);
      FSurface.Text('推送需要先完成社区身份核验', RX + 30, RY + 88, RW - 60, 11.5, FPal.Warning, True, zaLeft, False);
      FSurface.Text('请先在网站补全 QQ 号并绑定社区人物画像。', RX + 30, RY + 108, RW - 60, 10.5, FPal.Warning, False, zaLeft, True);
      Button('打开个人中心', 'comm.open', RX + 18, RY + 152, 128, 32, 0, True, 0, 'profile');
    end;
    FSurface.Text('标题', RX + 18, RY + 90, 120, 11, FPal.Muted, False, zaLeft, False);
    FSurface.FillRoundRect(RX + 18, RY + 110, RW - 36, 36, 9, FPal.Surface);
    FSurface.StrokeRoundRect(RX + 18, RY + 110, RW - 36, 36, 9, FPal.Border, 1);
    SetInputRect('push.title', RX + 28, RY + 118, RW - 56, 22);

    FSurface.Text('内容描述', RX + 18, RY + 158, 120, 11, FPal.Muted, False, zaLeft, False);
    FSurface.FillRoundRect(RX + 18, RY + 178, RW - 36, 120, 9, FPal.Surface);
    FSurface.StrokeRoundRect(RX + 18, RY + 178, RW - 36, 120, 9, FPal.Border, 1);
    SetInputRect('push.text', RX + 26, RY + 186, RW - 52, 104);

    Button('推送到 Z-Studio', 'comm.push', RX + 18, RY + 312, 150, 36, 1, not Comm.Busy);
    Button('打开网站推送页', 'comm.open', RX + 178, RY + 312, 150, 36, 0, True, 0, 'pushpage');
    if Comm.PushResult <> '' then
    begin
      if Comm.PushOk then
        FSurface.Text('✓ ' + Comm.PushResult, RX + 18, RY + 360, RW - 36, 11, FPal.Success, False, zaLeft, True)
      else
        FSurface.Text('⚠ ' + Comm.PushResult, RX + 18, RY + 360, RW - 36, 11, FPal.Danger, False, zaLeft, True);
    end;
  end;
end;

procedure TZShellUI.DrawCommunityContact(const R: TRect);
var
  Comm: TZCommunity;
  X, Y, W: Integer;
begin
  Comm := FModel^.Community;
  if Comm = nil then Exit;
  W := 560;
  if W > R.Right - R.Left then W := R.Right - R.Left;
  X := R.Left + (R.Right - R.Left - W) div 2;
  Y := R.Top;
  FSurface.FillRoundRect(X, Y, W, R.Bottom - R.Top, 14, FPal.Surface2);
  FSurface.StrokeRoundRect(X, Y, W, R.Bottom - R.Top, 14, FPal.BorderSoft, 1);
  FSurface.Text('联系老张', X + 24, Y + 18, W - 48, 17, FPal.Text, True, zaLeft, False);
  FSurface.Text('留言会直接投递到老张的站内消息和邮箱；请留下有效联系方式，方便回复。', X + 24, Y + 46, W - 48, 11.5, FPal.Muted, False, zaLeft, True);

  FSurface.Text('称呼', X + 24, Y + 88, 120, 11, FPal.Muted, False, zaLeft, False);
  FSurface.FillRoundRect(X + 24, Y + 108, 250, 36, 9, FPal.Surface);
  FSurface.StrokeRoundRect(X + 24, Y + 108, 250, 36, 9, FPal.Border, 1);
  SetInputRect('contact.name', X + 34, Y + 116, 230, 22);

  FSurface.Text('邮箱（选填，用于接收回执）', X + 286, Y + 88, 250, 11, FPal.Muted, False, zaLeft, False);
  FSurface.FillRoundRect(X + 286, Y + 108, W - 310, 36, 9, FPal.Surface);
  FSurface.StrokeRoundRect(X + 286, Y + 108, W - 310, 36, 9, FPal.Border, 1);
  SetInputRect('contact.email', X + 296, Y + 116, W - 330, 22);

  FSurface.Text('主题', X + 24, Y + 160, 120, 11, FPal.Muted, False, zaLeft, False);
  FSurface.FillRoundRect(X + 24, Y + 180, W - 48, 36, 9, FPal.Surface);
  FSurface.StrokeRoundRect(X + 24, Y + 180, W - 48, 36, 9, FPal.Border, 1);
  SetInputRect('contact.subject', X + 34, Y + 188, W - 68, 22);

  FSurface.Text('留言内容', X + 24, Y + 232, 120, 11, FPal.Muted, False, zaLeft, False);
  FSurface.FillRoundRect(X + 24, Y + 252, W - 48, 112, 9, FPal.Surface);
  FSurface.StrokeRoundRect(X + 24, Y + 252, W - 48, 112, 9, FPal.Border, 1);
  SetInputRect('contact.msg', X + 32, Y + 260, W - 64, 96);

  Button('发送留言', 'comm.contact', X + 24, Y + 380, 140, 38, 1, not Comm.Busy);
  if Comm.ContactResult <> '' then
  begin
    if Comm.ContactOk then
      FSurface.Text('✓ ' + Comm.ContactResult, X + 176, Y + 390, W - 200, 11.5, FPal.Success, False, zaLeft, True)
    else
      FSurface.Text('⚠ ' + Comm.ContactResult, X + 176, Y + 390, W - 200, 11.5, FPal.Danger, False, zaLeft, True);
  end;
  FSurface.Text('公开留言接口限流：每 IP 每小时 12 次；请勿重复提交。', X + 24, Y + 430, W - 48, 10.5, FPal.Muted, False, zaLeft, True);
end;

{ ---------------- Input & paint engine ---------------- }

procedure TZShellUI.Paint(TargetDC: HDC; W, H: Integer);
begin
  if (FModel = nil) or (W <= 0) or (H <= 0) then
    Exit;
  FWidth := W;
  FHeight := H;
  FSideW := 204;
  if W < 1180 then
    FSideW := 190;
  FTopH := 60;
  FStatusH := 26;
  BuildPalette(FModel^.ThemeLight);

  SetLength(FRegions, 0);
  SetLength(FInputRects, 0);

  FSurface.Resize(W, H);
  FSurface.BeginFrame;
  FSurface.Clear(FPal.Bg);

  { Main geometry }
  FListX := FSideW + 18;
  FListY := FTopH + 92;
  FListW := ClampI(Round((W - FSideW - 36) * 0.42), 392, 510);
  if W - FSideW - 36 < 640 then
    FListW := (W - FSideW - 36) - 280;
  FDetailX := FListX + FListW + 14;
  FDetailY := FListY;
  FDetailW := W - FDetailX - 18;
  if FDetailW < 260 then FDetailW := 260;
  FListH := H - FStatusH - FListY - 14;
  FDetailH := FListH;

  DrawMainHeader;
  DrawListCard;
  DrawDetailCard;
  DrawSidebar;
  DrawTopBar;
  DrawStatusBar;
  DrawTaskDock;
  DrawToast;
  DrawStartupOverlay;

  if (FModel^.Community <> nil) and FModel^.Community.Open then
  begin
    FModalRect := ZR(0, 0, 0, 0);
    { compute modal rect before DrawCommunity uses it }
    FModalRect.Left := Max(40, (W - Min(W - 80, 1060)) div 2);
    FModalRect.Top := Max(26, (H - Min(H - 52, 724)) div 2);
    FModalRect.Right := FModalRect.Left + Min(W - 80, 1060);
    FModalRect.Bottom := FModalRect.Top + Min(H - 52, 724);
    DrawCommunity;
  end;

  FSurface.EndFrame(TargetDC, 0, 0);
  if Assigned(FOnLayoutInputs) then
    FOnLayoutInputs();
end;

procedure TZShellUI.MouseMove(X, Y: Integer);
var
  I: Integer;
  NewKey: string;
  C: Integer;
begin
  FMouseX := X;
  FMouseY := Y;
  NewKey := '';
  C := 0;
  for I := High(FRegions) downto 0 do
    if (X >= FRegions[I].X) and (X < FRegions[I].X + FRegions[I].W) and
       (Y >= FRegions[I].Y) and (Y < FRegions[I].Y + FRegions[I].H) then
    begin
      if FRegions[I].Enabled then
      begin
        NewKey := FRegions[I].Key;
        if FRegions[I].Hand then C := 1;
      end;
      Break;
    end;
  if NewKey <> FHoverKey then
  begin
    FHoverKey := NewKey;
    if C = 1 then
      Screen.Cursor := crHandPoint
    else
      Screen.Cursor := crDefault;
    RequestRepaint;
  end;
end;

procedure TZShellUI.MouseDown(X, Y: Integer);
var
  I: Integer;
begin
  FMouseX := X;
  FMouseY := Y;
  FPressedKey := '';
  for I := High(FRegions) downto 0 do
    if (X >= FRegions[I].X) and (X < FRegions[I].X + FRegions[I].W) and
       (Y >= FRegions[I].Y) and (Y < FRegions[I].Y + FRegions[I].H) then
    begin
      if FRegions[I].Enabled then
      begin
        FPressedKey := FRegions[I].Key;
        FHoverKey := FRegions[I].Key;
        RequestRepaint;
      end;
      Exit;
    end;
end;

procedure TZShellUI.MouseUp(X, Y: Integer);
var
  I: Integer;
  IdStr, SStr, PKey: string;
  D: Integer;
  ActionId: string;
begin
  if FPressedKey <> '' then
  begin
    PKey := FPressedKey;
    FPressedKey := '';
    for I := High(FRegions) downto 0 do
      if (X >= FRegions[I].X) and (X < FRegions[I].X + FRegions[I].W) and
         (Y >= FRegions[I].Y) and (Y < FRegions[I].Y + FRegions[I].H) then
      begin
        if FRegions[I].Enabled and (FRegions[I].Key = PKey) then
        begin
          IdStr := FRegions[I].Id;
          D := FRegions[I].Data;
          SStr := FRegions[I].Str;
          if IdStr = 'focus.search' then
          begin
            FActiveInput := 'search';
            IdStr := 'focus';
            SStr := 'search';
          end
          else if (IdStr <> 'comm.tab') and (Copy(IdStr, 1, 5) <> 'comm.') then
            FActiveInput := '';
          RequestRepaint;
          if Assigned(FOnAction) then
          begin
            ActionId := IdStr;
            FOnAction(ActionId, D, SStr);
          end;
        end;
        Exit;
      end;
  end;
end;

procedure TZShellUI.MouseWheel(X, Y, Delta: Integer);
var
  Step: Integer;
  I: Integer;
  InList, InDetail, InModal: Boolean;
begin
  Step := PickInt(Delta > 0, -56, 56);
  if FModel = nil then
    Exit;
  InModal := (FModel^.Community <> nil) and FModel^.Community.Open;
  if InModal then
  begin
    if FModel^.Community.Tab = 0 then
    begin
      if X < FModalContentRect.Left + 272 then
        FThreadScroll := Max(0, FThreadScroll + Step)
      else
        FMsgScroll := Max(0, FMsgScroll + Step);
    end
    else if FModel^.Community.Tab = 1 then
      FFeedScroll := Max(0, FFeedScroll + Step);
    RequestRepaint;
    Exit;
  end;
  InList := (X >= FListX) and (X < FListX + FListW) and (Y >= FListY) and (Y < FListY + FListH);
  InDetail := (X >= FDetailX) and (X < FDetailX + FDetailW) and (Y >= FDetailY) and (Y < FDetailY + FDetailH);
  if InList then
  begin
    FListScroll := Max(0, FListScroll + Step);
    RequestRepaint;
  end
  else if InDetail then
  begin
    FDetailScroll := Max(0, FDetailScroll + Step);
    RequestRepaint;
  end;
end;

function TZShellUI.KeyDown(Key: Word): Boolean;
var
  P: Integer;
begin
  Result := False;
  if FModel = nil then
    Exit;
  if FModel^.Community.Open then
  begin
    if Key = VK_ESCAPE then
    begin
      if Assigned(FOnAction) then
        FOnAction('comm.close', 0, '');
      Exit(True);
    end;
    Exit;
  end;
  if FActiveInput = 'search' then
  begin
    if Key = VK_ESCAPE then
    begin
      if Assigned(FOnAction) then
        FOnAction('focus', 0, '');
      Exit(True);
    end;
    Exit;
  end;
  if Key = VK_ESCAPE then
  begin
    if FActiveInput = 'search' then
      FActiveInput := '';
    if Assigned(FOnAction) then
      FOnAction('focus', 0, '');
    Result := True;
  end;
end;

end.
