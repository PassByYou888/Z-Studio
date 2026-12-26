unit ZStudio.ShellUI;

{ Z-Studio 2.14 rendered shell: a vector-drawn, animation-aware desktop UI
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
    FCompListRect, FCompMainRect, FCompFeedRect, FCompRightRect: TRect;
    FInputRects: array of TZShellInputRect;
    FRegions: array of TZShellRegion;
    FHoverKey, FPressedKey, FActiveInput: string;
    FMouseX, FMouseY: Integer;
    FListScroll, FDetailScroll, FFeedScroll, FThreadScroll, FMsgScroll, FFriendScroll, FOnlineScroll: Single;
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
    procedure DrawCommunityWorkspace(const R: TRect);
    procedure DrawCommunityHeader(const R: TRect);
    procedure DrawCommunityNav(const R: TRect);
    procedure DrawCommunityFooter(const R: TRect);
    procedure DrawCommunityMessages(const R: TRect);
    procedure DrawCommunityFriends(const R: TRect);
    procedure DrawCommunityOnline(const R: TRect);
    procedure DrawCommunityLogin(const R: TRect; const Heading, Sub: string);
    procedure DrawCommunityFeed(const R: TRect);
    procedure DrawCommunityContact(const R: TRect);
    procedure DrawAvatar(CX, CY, Radius: Integer; const Name: string; Online: Boolean;
      Bg, Fg: TZColor; DotSize: Integer = 4);
    procedure DrawEmptyState(const R: TRect; const Glyph, Title, Sub: string);
    procedure DrawUserAction(const U: TZCommunityUser; RightX, Y: Integer);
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

function PickStr(Cond: Boolean; const ATrue, AFalse: string): string; inline;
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
    FPal.OnAccent := ZRGB($0B, $12, $20);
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
  FFriendScroll := 0;
  FOnlineScroll := 0;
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
    UnreadN := Comm.Unread + Comm.FriendRequests;
  X := X - 92;
  Button('联系人', 'comm.open', X, 14, 92, 32, 0, True, 0);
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
  Labels[3] := '联系人中心'; Codes[3] := 'community'; Counts[3] := '';
  Labels[4] := '设置'; Codes[4] := 'settings'; Counts[4] := '';
  Comm := FModel^.Community;
  UnreadN := 0;
  if Comm <> nil then
    UnreadN := Comm.Unread + Comm.FriendRequests;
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

{ ---------------- Community centre (2.14 full workspace) ---------------- }

function ZRelLabel(const Rel: string): string;
begin
  if Rel = 'friends' then Result := '好友'
  else if Rel = 'incoming' then Result := '待你处理'
  else if Rel = 'outgoing' then Result := '等待通过'
  else if Rel = 'self' then Result := '自己'
  else Result := '非好友';
end;

procedure ZSplitUrlHost(const Url: string; out Host: string);
var
  S: string;
  P: Integer;
begin
  S := Trim(Url);
  P := Pos('://', S);
  if P > 0 then
    S := Copy(S, P + 3, MaxInt);
  P := Pos('/', S);
  if P > 0 then
    S := Copy(S, 1, P - 1);
  Host := S;
end;

procedure TZShellUI.DrawAvatar(CX, CY, Radius: Integer; const Name: string; Online: Boolean;
  Bg, Fg: TZColor; DotSize: Integer);
var
  AV: string;
begin
  AV := '';
  if Name <> '' then
    AV := UTF8Copy(Trim(Name), 1, 1);
  if AV = '' then
    AV := 'Z';
  FSurface.FillCircle(CX, CY, Radius, Bg);
  FSurface.Text(AV, CX - Radius, CY - Round(Radius * 0.70), Radius * 2,
    Radius * 0.70, Fg, True, zaCenter, False);
  if Online then
  begin
    FSurface.FillCircle(CX + Radius * 0.68, CY + Radius * 0.68, DotSize + 1.8, FPal.Surface);
    FSurface.FillCircle(CX + Radius * 0.68, CY + Radius * 0.68, DotSize, FPal.Success);
  end;
end;

procedure TZShellUI.DrawEmptyState(const R: TRect; const Glyph, Title, Sub: string);
var
  CX, CY, W: Integer;
  Wrapped: TStringArray;
  I: Integer;
  Y: Integer;
begin
  CX := R.Left + (R.Right - R.Left) div 2;
  CY := R.Top + Min(90, (R.Bottom - R.Top) div 4) + 22;
  W := Min(440, R.Right - R.Left - 48);
  if W < 160 then W := R.Right - R.Left - 24;
  FSurface.FillCircle(CX, CY, 30, FPal.AccentSoft);
  FSurface.Text(Glyph, CX - 30, CY - 15, 60, 23, FPal.Accent, True, zaCenter, False);
  FSurface.Text(Title, R.Left + 20, CY + 46, R.Right - R.Left - 40, 14, FPal.Text, True, zaCenter, False);
  if Sub = '' then Exit;
  WrapTo(Sub, W, 11.5, False, Wrapped);
  Y := CY + 72;
  for I := 0 to High(Wrapped) do
  begin
    if Y + 18 > R.Bottom - 8 then Break;
    FSurface.Text(Wrapped[I], CX - W div 2, Y, W, 11.5, FPal.Muted, False, zaCenter, False);
    Inc(Y, 19);
  end;
end;

procedure TZShellUI.DrawCommunityHeader(const R: TRect);
var
  Comm: TZCommunity;
  X, PillW: Integer;
  S: string;
begin
  Comm := FModel^.Community;
  if Comm = nil then Exit;
  FSurface.Text('联系人', R.Left + 22, R.Top + 10, 120, 18, FPal.Text, True, zaLeft, False);
  FSurface.Text('zpascal.net 站内消息 · 好友 · 在线 · 文件与推送', R.Left + 22, R.Top + 34,
    Min(380, R.Right - R.Left - 380), 10.5, FPal.Muted, False, zaLeft, True);
  X := R.Right - 18;
  Button('返回应用', 'comm.close', X - 82, R.Top + 14, 82, 30, 0);
  Dec(X, 82 + 8);
  Button('刷新', 'comm.refresh', X - 54, R.Top + 14, 54, 30, 0, not Comm.Busy);
  Dec(X, 54 + 6);
  Button('网页版 ↗', 'comm.open', X - 78, R.Top + 14, 78, 30, 2, True, 0,
    'https://zpascal.net/im.html');
  Dec(X, 78 + 10);
  if X - (R.Left + 250) > 70 then
  begin
    PillW := Min(200, X - (R.Left + 250));
    if PillW >= 86 then
    begin
      FSurface.FillRoundRect(X - PillW, R.Top + 15, PillW, 28, 14, FPal.Surface2);
      if Comm.LoggedIn then
      begin
        FSurface.FillCircle(X - PillW + 15, R.Top + 29, 3.8, FPal.Success);
        S := '已登录 · ' + Comm.DisplayName;
        FSurface.Text(S, X - PillW + 25, R.Top + 22, PillW - 33, 10.5, FPal.Text2, False, zaLeft, True);
      end
      else
      begin
        FSurface.FillCircle(X - PillW + 15, R.Top + 29, 3.8, FPal.Muted);
        FSurface.Text('未登录', X - PillW + 25, R.Top + 22, PillW - 33, 10.5, FPal.Muted, False, zaLeft, False);
      end;
    end;
  end;
  FSurface.Line(R.Left + 1, R.Top + 57.5, R.Right - 1, R.Top + 57.5, FPal.BorderSoft, 1);
end;

procedure TZShellUI.DrawCommunityNav(const R: TRect);
var
  Comm: TZCommunity;
  I, X, Y, W, ItemH: Integer;
  Labels: array[0..4] of string;
  Active, Hov: Boolean;
  BadgeW: Integer;
  Badge: string;
  C: string;
  CW: Integer;
  CardY: Integer;
begin
  Comm := FModel^.Community;
  if Comm = nil then Exit;
  FSurface.FillRoundRect(R.Left, R.Top, R.Right - R.Left, R.Bottom - R.Top, 12, FPal.Surface2);
  FSurface.StrokeRoundRect(R.Left, R.Top, R.Right - R.Left, R.Bottom - R.Top, 12, FPal.BorderSoft, 1);
  X := R.Left + 8;
  W := R.Right - R.Left - 16;
  Y := R.Top + 10;
  ItemH := 40;
  Labels[0] := '消息'; Labels[1] := '好友'; Labels[2] := '在线';
  Labels[3] := '动态推送'; Labels[4] := '联系老张';
  for I := 0 to 4 do
  begin
    Active := Comm.Tab = I;
    Hov := Hover('comm.tab', I);
    if Active then
      FSurface.FillRoundRect(X, Y, W, ItemH, 9, FPal.AccentSoft)
    else if Hov then
      FSurface.FillRoundRect(X, Y, W, ItemH, 9, FPal.Hover);
    if Active then
      FSurface.FillRoundRect(X, Y + 10, 3, 20, 2, FPal.Accent);
    FSurface.Text(Labels[I], X + 14, Y + 12, W - 46, 12.5,
      PickColor(Active, FPal.Accent, FPal.Text2), Active, zaLeft, False);
    Badge := '';
    CW := 0;
    if (I = 0) and (Comm.Unread > 0) then
    begin
      if Comm.Unread > 99 then Badge := '99+' else Badge := IntToStr(Comm.Unread);
      CW := 1;
    end
    else if (I = 1) and (Comm.FriendRequests > 0) then
    begin
      if Comm.FriendRequests > 99 then Badge := '99+' else Badge := IntToStr(Comm.FriendRequests);
      CW := 1;
    end
    else if (I = 2) and Comm.OnlineLoaded and (Comm.OnlineTotal > 0) then
    begin
      if Comm.OnlineTotal > 99 then Badge := '99+' else Badge := IntToStr(Comm.OnlineTotal);
      CW := 2;
    end;
    if Badge <> '' then
    begin
      BadgeW := PillWidth(Badge, 9.5) + 4;
      if CW = 1 then
      begin
        FSurface.FillRoundRect(X + W - BadgeW - 8, Y + 11, BadgeW, 18, 9, FPal.Danger);
        FSurface.Text(Badge, X + W - BadgeW - 8, Y + 13, BadgeW, 9.5, FPal.OnAccent, True, zaCenter, False);
      end
      else
      begin
        FSurface.FillRoundRect(X + W - BadgeW - 8, Y + 11, BadgeW, 18, 9, FPal.AccentSoft);
        FSurface.Text(Badge, X + W - BadgeW - 8, Y + 13, BadgeW, 9.5, FPal.Accent, True, zaCenter, False);
      end;
    end;
    AddRegion('comm.tab', X, Y, W, ItemH, I, '', True, True);
    Inc(Y, ItemH + 4);
  end;

  CardY := R.Bottom - 96;
  if CardY < Y + 8 then
    Exit;
  FSurface.FillRoundRect(X, CardY, W, 86, 10, FPal.Surface);
  FSurface.StrokeRoundRect(X, CardY, W, 86, 10, FPal.BorderSoft, 1);
  if Comm.LoggedIn then
  begin
    DrawAvatar(X + 24, CardY + 24, 15, Comm.DisplayName, False, FPal.AccentSoft, FPal.Accent);
    FSurface.Text(Comm.DisplayName, X + 46, CardY + 11, W - 52, 11.5, FPal.Text, True, zaLeft, True);
    FSurface.Text('@' + Comm.UserName, X + 46, CardY + 29, W - 52, 9.5, FPal.Muted, False, zaLeft, True);
    if Comm.IdentityStatus = 'verified' then
      C := '身份已核验'
    else if Comm.IdentityStatus = 'unverified' then
      C := '身份待补全'
    else
      C := Comm.IdentityLabel;
    if C = '' then C := '已连接 zpascal.net';
    FSurface.Text(C, X + 12, CardY + 50, W - 64, 10,
      PickColor(Comm.IdentityStatus = 'verified', FPal.Success, FPal.Warning), False, zaLeft, True);
    if Hover('comm.logout') then
      FSurface.FillRoundRect(X + W - 54, CardY + 45, 44, 22, 6, FPal.Hover);
    FSurface.Text('退出', X + W - 54, CardY + 49, 44, 10, FPal.Muted, False, zaCenter, False);
    AddRegion('comm.logout', X + W - 56, CardY + 43, 48, 26, 0, '', True, True);
  end
  else
  begin
    FSurface.Text('未登录', X + 12, CardY + 12, W - 24, 11.5, FPal.Text2, True, zaLeft, False);
    FSurface.Text('登录后同步消息、好友与文件', X + 12, CardY + 31, W - 20, 9.5, FPal.Muted, False, zaLeft, True);
    Button('去登录', 'comm.loginprompt', X + 10, CardY + 52, W - 20, 26, 1, True, 0);
  end;
end;

procedure TZShellUI.DrawCommunityFooter(const R: TRect);
var
  Comm: TZCommunity;
  X, Y, W: Integer;
  C: string;
begin
  Comm := FModel^.Community;
  if Comm = nil then Exit;
  FSurface.Line(R.Left + 1, R.Bottom - 32.5, R.Right - 1, R.Bottom - 32.5, FPal.BorderSoft, 1);
  X := R.Left + 18;
  Y := R.Bottom - 25;
  W := R.Right - R.Left - 36;
  if Comm.Busy then
  begin
    DrawSpinner(X + 6, Y + 7, 5, FPal.Accent);
    C := Comm.BusyText;
    if C = '' then C := '正在连接…';
    FSurface.Text(C, X + 18, Y, W - 18, 10.5, FPal.Accent, False, zaLeft, True);
  end
  else if Comm.Error <> '' then
    FSurface.Text('⚠ ' + Comm.Error, X, Y, W - 140, 10.5, FPal.Danger, False, zaLeft, True)
  else if Comm.Info <> '' then
    FSurface.Text('✓ ' + Comm.Info, X, Y, W - 140, 10.5, FPal.Success, False, zaLeft, True)
  else if Comm.LoggedIn then
  begin
    if Comm.IdentityStatus = 'unverified' then
      FSurface.Text('已连接 · @' + Comm.UserName + ' · 身份待补全（请到网站填写 QQ 或微信号）',
        X, Y, W - 150, 10.5, FPal.Warning, False, zaLeft, True)
    else
      FSurface.Text('已连接 zpascal.net · @' + Comm.UserName + ' · 每 15 秒自动刷新',
        X, Y, W - 150, 10.5, FPal.Muted, False, zaLeft, True);
    FSurface.Text('联系人 · 渲染主壳 v2.14', R.Right - 170, Y, 152, 10, FPal.Muted, False, zaRight, False);
  end
  else
    FSurface.Text('登录后可收发站内消息、管理好友与在线用户；联系老张与动态推送无需登录即可浏览',
      X, Y, W - 8, 10.5, FPal.Muted, False, zaLeft, True);
end;

procedure TZShellUI.DrawCommunityWorkspace(const R: TRect);
var
  Comm: TZCommunity;
  Body, NavR, Content: TRect;
  NavW: Integer;
begin
  Comm := FModel^.Community;
  if (Comm = nil) or (not Comm.Open) then Exit;
  FSurface.FillRoundRect(R.Left + 4, R.Top + 7, R.Right - R.Left, R.Bottom - R.Top, 16, FPal.Shadow);
  FSurface.FillRoundRect(R.Left, R.Top, R.Right - R.Left, R.Bottom - R.Top, 16, FPal.Surface);
  FSurface.StrokeRoundRect(R.Left, R.Top, R.Right - R.Left, R.Bottom - R.Top, 16, FPal.Border, 1);
  DrawCommunityHeader(R);
  NavW := 146;
  if R.Right - R.Left < 900 then
    NavW := 130;
  Body := ZR(R.Left + 10, R.Top + 64, R.Right - 10, R.Bottom - 38);
  NavR := ZR(Body.Left, Body.Top, Body.Left + NavW, Body.Bottom);
  Content := ZR(NavR.Right + 10, Body.Top, Body.Right, Body.Bottom);
  FModalContentRect := Content;
  FCompListRect := ZR(0, 0, 0, 0);
  FCompMainRect := ZR(0, 0, 0, 0);
  FCompFeedRect := ZR(0, 0, 0, 0);
  FCompRightRect := ZR(0, 0, 0, 0);
  DrawCommunityNav(NavR);
  case Comm.Tab of
    0: DrawCommunityMessages(Content);
    1: DrawCommunityFriends(Content);
    2: DrawCommunityOnline(Content);
    3: DrawCommunityFeed(Content);
    4: DrawCommunityContact(Content);
  else
    DrawCommunityMessages(Content);
  end;
  DrawCommunityFooter(R);
end;

procedure TZShellUI.DrawCommunityLogin(const R: TRect; const Heading, Sub: string);
var
  Comm: TZCommunity;
  X, Y, W, H: Integer;
  Mode: Boolean;
begin
  Comm := FModel^.Community;
  if Comm = nil then Exit;
  W := 520;
  if W > R.Right - R.Left - 24 then W := R.Right - R.Left - 24;
  H := 356;
  X := R.Left + (R.Right - R.Left - W) div 2;
  Y := R.Top + Max(12, (R.Bottom - R.Top - H) div 2 - 6);
  FSurface.FillRoundRect(X, Y, W, H, 14, FPal.Surface2);
  FSurface.StrokeRoundRect(X, Y, W, H, 14, FPal.Border, 1);
  FSurface.Text(Heading, X + 28, Y + 20, W - 56, 17, FPal.Text, True, zaLeft, True);
  FSurface.Text(Sub, X + 28, Y + 48, W - 56, 11, FPal.Muted, False, zaLeft, True);

  Mode := Comm.TokenMode;
  if Mode then
  begin
    FSurface.FillRoundRect(X + 28, Y + 76, 116, 30, 8, FPal.AccentSoft);
    FSurface.Text('应用令牌', X + 28, Y + 84, 116, 11, FPal.Accent, True, zaCenter, False);
    FSurface.Text('账号密码', X + 148, Y + 84, 116, 11, FPal.Text2, False, zaCenter, False);
    AddRegion('comm.mode', X + 146, Y + 74, 118, 34, 0, '', True, True);
  end
  else
  begin
    FSurface.FillRoundRect(X + 28, Y + 76, 116, 30, 8, FPal.AccentSoft);
    FSurface.FillRoundRect(X + 148, Y + 76, 116, 30, 8, FPal.Surface3);
    FSurface.Text('账号密码', X + 28, Y + 84, 116, 11, FPal.Accent, True, zaCenter, False);
    FSurface.Text('应用令牌', X + 148, Y + 84, 116, 11, FPal.Text2, False, zaCenter, False);
    AddRegion('comm.mode', X + 146, Y + 74, 118, 34, 1, '', True, True);
  end;

  if not Mode then
  begin
    FSurface.Text('网站账号 / 邮箱', X + 28, Y + 122, 200, 10.5, FPal.Muted, False, zaLeft, False);
    FSurface.FillRoundRect(X + 28, Y + 142, W - 56, 38, 9, FPal.Surface);
    FSurface.StrokeRoundRect(X + 28, Y + 142, W - 56, 38, 9, FPal.Border, 1);
    SetInputRect('comm.user', X + 38, Y + 150, W - 76, 22);

    FSurface.Text('密码', X + 28, Y + 190, 200, 10.5, FPal.Muted, False, zaLeft, False);
    FSurface.FillRoundRect(X + 28, Y + 210, W - 56, 38, 9, FPal.Surface);
    FSurface.StrokeRoundRect(X + 28, Y + 210, W - 56, 38, 9, FPal.Border, 1);
    SetInputRect('comm.pass', X + 38, Y + 218, W - 76, 22);
  end
  else
  begin
    FSurface.Text('应用令牌（在网站个人中心生成，zsim_ 开头）', X + 28, Y + 122, W - 56, 10.5, FPal.Muted, False, zaLeft, True);
    FSurface.FillRoundRect(X + 28, Y + 142, W - 56, 38, 9, FPal.Surface);
    FSurface.StrokeRoundRect(X + 28, Y + 142, W - 56, 38, 9, FPal.Border, 1);
    SetInputRect('comm.token', X + 38, Y + 150, W - 76, 22);
    FSurface.Text('令牌只保存在当前 Windows 用户的应用数据目录中。', X + 28, Y + 192, W - 56, 10.5, FPal.Muted, False, zaLeft, True);
  end;

  if Mode then
    Button('使用令牌登录', 'comm.login.token', X + 28, Y + 266, 160, 38, 1, not Comm.Busy)
  else
    Button('登录并连接', 'comm.login.pwd', X + 28, Y + 266, 160, 38, 1, not Comm.Busy);
  Button('打开网站个人中心生成令牌', 'comm.open', X + 200, Y + 266, 220, 38, 0, True, 0, 'profile');
  FSurface.Text('账号与令牌由 zpascal.net 统一管理；Z-Studio 不保存你的网站密码。', X + 28, Y + 320, W - 56, 10, FPal.Muted, False, zaLeft, True);
end;

procedure TZShellUI.DrawCommunityMessages(const R: TRect);
var
  Comm: TZCommunity;
  LW, LPX, LPW, I, J, RowY, WrappedCount: Integer;
  LP, Chat, Clip, MsgClip: TRect;
  Hov, Sel: Boolean;
  TH: TZCommunityThread;
  M: TZCommunityMsg;
  AV, C, RelTxt, Txt, Ext, Host, UrlShort: string;
  MaxScroll, MsgH: Single;
  Wrapped, PushLines: TStringArray;
  W, X, Y, BubbleW, BubbleH, InnerW, CardW, CardH, ComposeTop, LinesH, HdrH, CW: Integer;
  Bg, Bd, Fg: TZColor;
  StartY, TotalH: Integer;
  Heights: array of Integer;
  LineW: Single;
  TimeX, TextY, H: Integer;
begin
  Comm := FModel^.Community;
  if Comm = nil then Exit;
  if not Comm.LoggedIn then
  begin
    if Comm.Tab = 0 then
      DrawCommunityLogin(R, '登录 zpascal.net', '登录后即可收发站内消息、查看好友在线状态并发送文件。')
    else if Comm.Tab = 1 then
      DrawCommunityLogin(R, '登录后管理好友与联系人', '搜索 zpascal.net 用户、发送好友请求、接受或拒绝请求。')
    else
      DrawCommunityLogin(R, '登录后查看在线用户', '查看站内当前在线用户，并快速发起聊天或加好友。');
    Exit;
  end;

  { Left: conversation list }
  LW := ClampI(Round((R.Right - R.Left) * 0.31), 226, 316);
  if R.Right - R.Left - LW - 10 < 320 then
    LW := R.Right - R.Left - 330;
  if LW < 190 then LW := 190;
  LP := ZR(R.Left, R.Top, R.Left + LW, R.Bottom);
  Chat := ZR(LP.Right + 10, R.Top, R.Right, R.Bottom);
  FCompListRect := LP;
  FCompMainRect := Chat;
  FSurface.FillRoundRect(LP.Left, LP.Top, LP.Right - LP.Left, LP.Bottom - LP.Top, 12, FPal.Surface2);
  FSurface.StrokeRoundRect(LP.Left, LP.Top, LP.Right - LP.Left, LP.Bottom - LP.Top, 12, FPal.BorderSoft, 1);
  FSurface.Text('最近会话', LP.Left + 14, LP.Top + 12, 120, 13, FPal.Text, True, zaLeft, False);
  FSurface.Text(IntToStr(Length(Comm.Threads)), LP.Left + 88, LP.Top + 15, 40, 10, FPal.Muted, False, zaLeft, False);
  if Hover('comm.refresh') then
    FSurface.FillRoundRect(LP.Right - 54, LP.Top + 8, 44, 24, 7, FPal.Hover);
  FSurface.Text('刷新', LP.Right - 54, LP.Top + 12, 44, 10, FPal.Accent, False, zaCenter, False);
  AddRegion('comm.refresh', LP.Right - 56, LP.Top + 6, 48, 28, 0, '', True, True);
  FSurface.Text('好友与有过消息的用户都会出现在这里', LP.Left + 14, LP.Top + 35,
    (LP.Right - LP.Left) - 28, 10, FPal.Muted, False, zaLeft, True);
  FSurface.Line(LP.Left + 1, LP.Top + 55.5, LP.Right - 1, LP.Top + 55.5, FPal.BorderSoft, 1);

  Clip := ZR(LP.Left + 8, LP.Top + 62, LP.Right - 8, LP.Bottom - 8);
  FSurface.PushClipRect(Clip.Left, Clip.Top, Clip.Right - Clip.Left, Clip.Bottom - Clip.Top);
  if Length(Comm.Threads) = 0 then
  begin
    DrawEmptyState(Clip, '信', '暂无会话', '到「好友」或「在线」找到一位用户，即可开始站内私聊。');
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
      if (RowY + 60 < Clip.Top) or (RowY > Clip.Bottom) then Continue;
      Sel := TH.PeerId = Comm.ActivePeer;
      Hov := Hover('comm.thread', I);
      if Sel then
        FSurface.FillRoundRect(Clip.Left, RowY, Clip.Right - Clip.Left, 58, 9, FPal.Selection)
      else if Hov then
        FSurface.FillRoundRect(Clip.Left, RowY, Clip.Right - Clip.Left, 58, 9, FPal.Hover);
      DrawAvatar(Clip.Left + 25, RowY + 29, 15, TH.Name, TH.Online,
        PickColor(Sel, FPal.Surface, FPal.Surface3), FPal.Text2, 4);
      FSurface.Text(TH.Name, Clip.Left + 48, RowY + 9, Clip.Right - Clip.Left - 100, 11.5,
        FPal.Text, True, zaLeft, True);
      if TH.LastText <> '' then
        FSurface.Text(TH.LastText, Clip.Left + 48, RowY + 30, Clip.Right - Clip.Left - 58, 10,
          FPal.Muted, False, zaLeft, True)
      else
        FSurface.Text('还没有消息，打个招呼吧', Clip.Left + 48, RowY + 30, Clip.Right - Clip.Left - 58, 10,
          FPal.Muted, False, zaLeft, True);
      if TH.LastTime <> '' then
        FSurface.Text(TH.LastTime, Clip.Right - 48, RowY + 11, 44, 9, FPal.Muted, False, zaRight, False);
      if TH.Unread > 0 then
      begin
        if TH.Unread > 99 then C := '99+' else C := IntToStr(TH.Unread);
        W := PillWidth(C, 9) + 4;
        FSurface.FillRoundRect(Clip.Right - W - 6, RowY + 29, W, 17, 8, FPal.Danger);
        FSurface.Text(C, Clip.Right - W - 6, RowY + 31, W, 9, FPal.OnAccent, True, zaCenter, False);
      end;
      AddRegion('comm.thread', Clip.Left, RowY, Clip.Right - Clip.Left, 58, TH.PeerId, '', True, True);
    end;
  end;
  FSurface.ResetClip;

  { Right: active conversation }
  FSurface.FillRoundRect(Chat.Left, Chat.Top, Chat.Right - Chat.Left, Chat.Bottom - Chat.Top, 12, FPal.Surface2);
  FSurface.StrokeRoundRect(Chat.Left, Chat.Top, Chat.Right - Chat.Left, Chat.Bottom - Chat.Top, 12, FPal.BorderSoft, 1);
  if Comm.ActivePeer <= 0 then
  begin
    DrawEmptyState(ZR(Chat.Left, Chat.Top + 40, Chat.Right, Chat.Bottom), '聊',
      '选择一位好友或会话开始聊天',
      '站内消息通过 zpascal.net 同步；成为好友后可发文件（单个最大 20 MB）和推送卡片。');
    Button('去好友列表', 'comm.tab', Chat.Left + (Chat.Right - Chat.Left) div 2 - 142, Chat.Top + (Chat.Bottom - Chat.Top) div 2 + 74, 132, 34, 1, True, 1);
    Button('查看在线用户', 'comm.tab', Chat.Left + (Chat.Right - Chat.Left) div 2 + 10, Chat.Top + (Chat.Bottom - Chat.Top) div 2 + 74, 132, 34, 0, True, 2);
    Exit;
  end;
  HdrH := 62;
  DrawAvatar(Chat.Left + 30, Chat.Top + 31, 17, Comm.ActivePeerName, Comm.ActivePeerOnline, FPal.AccentSoft, FPal.Accent, 4);
  FSurface.Text(Comm.ActivePeerName, Chat.Left + 56, Chat.Top + 11, (Chat.Right - Chat.Left) - 280, 14, FPal.Text, True, zaLeft, True);
  RelTxt := ZRelLabel(Comm.ActiveRelation);
  C := '@' + Comm.ActivePeerUsername;
  if C = '@' then C := '站内用户';
  C := C + ' · ' + RelTxt + ' · ';
  if Comm.ActivePeerOnline then C := C + '在线' else C := C + '离线';
  if (Comm.ActiveRelation <> 'friends') then
    C := C + ' · 成为好友后可发文件'
  else if Comm.ActivePeerBio <> '' then
    C := C + ' · ' + Comm.ActivePeerBio;
  FSurface.Text(C, Chat.Left + 56, Chat.Top + 33, (Chat.Right - Chat.Left) - 270, 10, FPal.Muted, False, zaLeft, True);
  W := Chat.Right - 12;
  if Comm.PushCompose then
  begin
    Button('收起推送', 'comm.pushcompose', W - 86, Chat.Top + 16, 86, 30, 1);
    Dec(W, 86 + 6);
  end
  else
  begin
    Button('推送卡片', 'comm.pushcompose', W - 86, Chat.Top + 16, 86, 30, 0);
    Dec(W, 86 + 6);
  end;
  if Comm.ActiveRelation = 'friends' then
    Button('发文件', 'comm.sendfile', W - 76, Chat.Top + 16, 76, 30, 0, not Comm.Busy)
  else
    Button('发文件（需好友）', 'comm.sendfile', W - 124, Chat.Top + 16, 124, 30, 0, False);
  FSurface.Line(Chat.Left + 1, Chat.Top + HdrH + 0.5, Chat.Right - 1, Chat.Top + HdrH + 0.5, FPal.BorderSoft, 1);

  if Comm.PushCompose then ComposeTop := Chat.Bottom - 170 else ComposeTop := Chat.Bottom - 62;
  MsgClip := ZR(Chat.Left + 10, Chat.Top + HdrH + 8, Chat.Right - 10, ComposeTop - 6);
  FSurface.PushClipRect(MsgClip.Left, MsgClip.Top, MsgClip.Right - MsgClip.Left, MsgClip.Bottom - MsgClip.Top);

  SetLength(Heights, Length(Comm.Messages));
  TotalH := 0;
  InnerW := MsgClip.Right - MsgClip.Left - 108;
  if InnerW < 140 then InnerW := 140;
  for I := 0 to High(Comm.Messages) do
  begin
    M := Comm.Messages[I];
    if M.Kind = 'file' then H := 62 + 24
    else if M.Kind = 'push' then
    begin
      CardW := Min(380, MsgClip.Right - MsgClip.Left - 70);
      if CardW < 240 then CardW := MsgClip.Right - MsgClip.Left - 40;
      if CardW < 180 then CardW := 180;
      WrapTo(M.PushText, CardW - 28, 10.5, False, PushLines);
      LinesH := Length(PushLines) * 16;
      H := 55 + LinesH + PickInt(M.PushUrl <> '', 24, 10) + 10 + 24;
    end
    else
    begin
      WrapTo(M.Body, InnerW, 11.5, False, Wrapped);
      H := Length(Wrapped) * 19 + 18 + 24;
    end;
    Heights[I] := H;
    Inc(TotalH, H);
  end;
  if (not Comm.ActiveThreadLoaded) and (Length(Comm.Messages) = 0) then
  begin
    FSurface.Text('正在准备会话…', MsgClip.Left, MsgClip.Top + 40, (MsgClip.Right - MsgClip.Left), 11.5, FPal.Muted, False, zaCenter, False);
  end
  else if Length(Comm.Messages) = 0 then
  begin
    FSurface.Text('还没有消息，发一条打个招呼吧', MsgClip.Left, MsgClip.Top + 40, (MsgClip.Right - MsgClip.Left), 11.5, FPal.Muted, False, zaCenter, False);
  end
  else
  begin
    MaxScroll := TotalH - (MsgClip.Bottom - MsgClip.Top);
    if MaxScroll < 0 then MaxScroll := 0;
    FMsgScroll := ClampF(FMsgScroll, 0, MaxScroll);
    StartY := MsgClip.Bottom - TotalH + Round(FMsgScroll);
    if TotalH <= MsgClip.Bottom - MsgClip.Top then
      StartY := MsgClip.Top + 6;
    Y := StartY;
    for I := 0 to High(Comm.Messages) do
    begin
      M := Comm.Messages[I];
      if (Y + Heights[I] >= MsgClip.Top) and (Y <= MsgClip.Bottom) then
      begin
        if M.Kind = 'file' then
        begin
          CardW := Min(300, (MsgClip.Right - MsgClip.Left) - 76);
          if CardW < 190 then CardW := (MsgClip.Right - MsgClip.Left) - 36;
          if CardW < 170 then CardW := 170;
          CardH := 62;
          if M.Mine then X := MsgClip.Right - CardW - 10 else X := MsgClip.Left + 10;
          Bg := PickColor(M.Mine, FPal.AccentSoft, FPal.Surface);
          Bd := PickColor(M.Mine, FPal.AccentSoft, FPal.BorderSoft);
          FSurface.FillRoundRect(X, Y, CardW, CardH, 12, Bg);
          FSurface.StrokeRoundRect(X, Y, CardW, CardH, 12, Bd, 1);
          FSurface.FillRoundRect(X + 10, Y + 12, 38, 38, 9, FPal.Surface);
          FSurface.StrokeRoundRect(X + 10, Y + 12, 38, 38, 9, FPal.BorderSoft, 1);
          Ext := UpperCase(ExtractFileExt(M.FileName));
          if Copy(Ext, 1, 1) = '.' then Ext := Copy(Ext, 2, 4);
          if Ext = '' then Ext := 'FILE';
          if Length(Ext) > 4 then Ext := Copy(Ext, 1, 4);
          FSurface.Text(Ext, X + 10, Y + 26, 38, 9, FPal.Accent, True, zaCenter, False);
          FSurface.Text(M.FileName, X + 58, Y + 10, CardW - 70, 11.5, FPal.Text, True, zaLeft, True);
          C := ZFormatFileSize(M.FileSize);
          if M.FileExpiresAt <> '' then
          begin
            Txt := Copy(M.FileExpiresAt, 1, 10);
            if Txt <> '' then C := C + ' · 有效期至 ' + Txt;
          end;
          FSurface.Text(C, X + 58, Y + 32, CardW - 70, 9.5, FPal.Muted, False, zaLeft, True);
          FSurface.Text('下载', X + CardW - 52, Y + 38, 40, 10.5, FPal.Accent, True, zaRight, False);
          if M.FileId <> '' then
            AddRegion('comm.download', X, Y, CardW, CardH, 0, M.FileId, True, True);
          FSurface.Text(M.TimeText, PickInt(M.Mine, X + CardW - 96, X + 4), Y + CardH + 4, 88,
            9.5, FPal.Muted, False, PickAlign(M.Mine, zaRight, zaLeft), False);
        end
        else if M.Kind = 'push' then
        begin
          CardW := Min(380, (MsgClip.Right - MsgClip.Left) - 70);
          if CardW < 240 then CardW := (MsgClip.Right - MsgClip.Left) - 40;
          if CardW < 180 then CardW := 180;
          WrapTo(M.PushText, CardW - 28, 10.5, False, PushLines);
          LinesH := Length(PushLines) * 16;
          CardH := 55 + LinesH + PickInt(M.PushUrl <> '', 24, 10) + 10;
          if M.Mine then X := MsgClip.Right - CardW - 10 else X := MsgClip.Left + 10;
          FSurface.FillRoundRect(X, Y, CardW, CardH, 12, FPal.Surface);
          FSurface.StrokeRoundRect(X, Y, CardW, CardH, 12, PickColor(M.Mine, FPal.Accent, FPal.Border), 1.2);
          FSurface.FillRoundRect(X, Y + 12, 3, CardH - 24, 2, FPal.Accent);
          DrawPill(X + 14, Y + 10, 'Z 推送', FPal.AccentSoft, FPal.Accent, 9.5);
          FSurface.Text(M.PushTitle, X + 14, Y + 33, CardW - 28, 12, FPal.Text, True, zaLeft, True);
          TextY := Y + 54;
          for J := 0 to High(PushLines) do
          begin
            if PushLines[J] <> '' then
              FSurface.Text(PushLines[J], X + 14, TextY, CardW - 28, 10.5, FPal.Text2, False, zaLeft, False);
            Inc(TextY, 16);
          end;
          if M.PushUrl <> '' then
          begin
            ZSplitUrlHost(M.PushUrl, Host);
            UrlShort := Host;
            if Length(UrlShort) > 28 then UrlShort := Copy(UrlShort, 1, 26) + '…';
            FSurface.Text(UrlShort, X + 14, TextY + 5, CardW - 76, 9.5, FPal.Muted, False, zaLeft, True);
            FSurface.Text('打开 ↗', X + CardW - 62, TextY + 4, 50, 10.5, FPal.Accent, True, zaRight, False);
            if (Copy(M.PushUrl, 1, 7) = 'http://') or (Copy(M.PushUrl, 1, 8) = 'https://') then
              AddRegion('comm.open', X, Y, CardW, CardH, 0, M.PushUrl, True, True);
          end;
          FSurface.Text(M.TimeText, PickInt(M.Mine, X + CardW - 96, X + 4), Y + CardH + 4, 88,
            9.5, FPal.Muted, False, PickAlign(M.Mine, zaRight, zaLeft), False);
        end
        else
        begin
          InnerW := (MsgClip.Right - MsgClip.Left) - 108;
          if InnerW < 140 then InnerW := 140;
          WrapTo(M.Body, InnerW, 11.5, False, Wrapped);
          BubbleW := 0;
          for J := 0 to High(Wrapped) do
          begin
            LineW := FSurface.TextWidth(Wrapped[J], 11.5, False);
            if Round(LineW) > BubbleW then BubbleW := Round(LineW);
          end;
          BubbleW := BubbleW + 24;
          if BubbleW > (MsgClip.Right - MsgClip.Left) - 76 then BubbleW := (MsgClip.Right - MsgClip.Left) - 76;
          if BubbleW < 42 then BubbleW := 42;
          BubbleH := Length(Wrapped) * 19 + 18;
          if M.Mine then
          begin
            X := MsgClip.Right - BubbleW - 10;
            FSurface.FillRoundRect(X, Y, BubbleW, BubbleH, 11, FPal.Accent);
            Fg := FPal.OnAccent;
          end
          else
          begin
            X := MsgClip.Left + 10;
            FSurface.FillRoundRect(X, Y, BubbleW, BubbleH, 11, FPal.Surface);
            FSurface.StrokeRoundRect(X, Y, BubbleW, BubbleH, 11, FPal.BorderSoft, 1);
            Fg := FPal.Text2;
          end;
          for J := 0 to High(Wrapped) do
            FSurface.Text(Wrapped[J], X + 12, Y + 8 + J * 19, BubbleW - 24, 11.5, Fg, False, zaLeft, False);
          if M.Mine then TimeX := X + BubbleW - 96 else TimeX := X + 4;
          FSurface.Text(M.TimeText, TimeX, Y + BubbleH + 4, 88, 9.5, FPal.Muted, False,
            PickAlign(M.Mine, zaRight, zaLeft), False);
        end;
      end;
      Inc(Y, Heights[I]);
    end;
  end;
  FSurface.ResetClip;

  if Comm.PushCompose then
  begin
    Y := Chat.Bottom - 168;
    X := Chat.Left + 8;
    W := (Chat.Right - Chat.Left) - 16;
    FSurface.FillRoundRect(X, Y, W, 162, 12, FPal.Surface);
    FSurface.StrokeRoundRect(X, Y, W, 162, 12, FPal.Border, 1);
    FSurface.Text('发送推送卡片', X + 14, Y + 9, 130, 12, FPal.Text, True, zaLeft, False);
    FSurface.Text('标题必填 · 可附链接 · 好友在聊天中看到卡片', X + 112, Y + 11, W - 126, 10, FPal.Muted, False, zaLeft, True);
    CW := (W - 38) * 45 div 100;
    if CW < 130 then CW := 130;
    FSurface.FillRoundRect(X + 14, Y + 34, CW, 30, 8, FPal.Surface2);
    FSurface.StrokeRoundRect(X + 14, Y + 34, CW, 30, 8, FPal.Border, 1);
    SetInputRect('share.title', X + 22, Y + 38, CW - 16, 22);
    FSurface.FillRoundRect(X + 24 + CW, Y + 34, W - 38 - CW, 30, 8, FPal.Surface2);
    FSurface.StrokeRoundRect(X + 24 + CW, Y + 34, W - 38 - CW, 30, 8, FPal.Border, 1);
    SetInputRect('share.link', X + 32 + CW, Y + 38, W - 54 - CW, 22);
    FSurface.FillRoundRect(X + 14, Y + 70, W - 28, 30, 8, FPal.Surface2);
    FSurface.StrokeRoundRect(X + 14, Y + 70, W - 28, 30, 8, FPal.Border, 1);
    SetInputRect('share.summary', X + 22, Y + 74, W - 44, 22);
    Button('发送推送卡片', 'comm.pushcard', X + 14, Y + 110, 126, 32, 1, not Comm.Busy);
    Button('取消', 'comm.pushcompose', X + 150, Y + 110, 70, 32, 0);
    FSurface.Text('以站内消息发送，网页版与 Z-Studio 都能查看', X + 232, Y + 119, W - 244, 9.5, FPal.Muted, False, zaRight, True);
  end
  else
  begin
    Y := Chat.Bottom - 54;
    X := Chat.Left + 12;
    W := (Chat.Right - Chat.Left) - 24;
    FSurface.FillRoundRect(X, Y, W - 84, 44, 9, FPal.Surface);
    FSurface.StrokeRoundRect(X, Y, W - 84, 44, 9, FPal.Border, 1);
    SetInputRect('comm.msg', X + 8, Y + 8, W - 84 - 16, 28);
    Button('发送', 'comm.send', X + W - 76, Y + 5, 76, 34, 1, not Comm.Busy);
  end;
end;

procedure TZShellUI.DrawUserAction(const U: TZCommunityUser; RightX, Y: Integer);
var
  W: Integer;
begin
  if U.Relation = 'friends' then
    Button('发消息', 'comm.message', RightX - 76, Y, 76, 30, 0, True, U.Id, U.Name)
  else if U.Relation = 'incoming' then
  begin
    Button('拒绝', 'comm.rejectfriend', RightX - 50, Y, 50, 30, 0, True, U.Id);
    Button('接受', 'comm.acceptfriend', RightX - 106, Y, 52, 30, 1, True, U.Id);
  end
  else if U.Relation = 'outgoing' then
  begin
    W := PillWidth('已发送', 10);
    DrawPill(RightX - W, Y + 5, '已发送', FPal.Surface3, FPal.Muted, 10);
  end
  else
    Button('加好友', 'comm.addfriend', RightX - 76, Y, 76, 30, 1, True, U.Id);
end;

procedure TZShellUI.DrawCommunityFriends(const R: TRect);
var
  Comm: TZCommunity;
  LW, LeftW, RightW, I, Y, RowH, X, W, ContentH, TX, TY, AW, NoteY: Integer;
  LP, RP, Clip: TRect;
  U: TZCommunityUser;
  Sel, Hov: Boolean;
  S, C, Txt: string;
  Lines: TStringArray;
  MaxScroll: Single;
  RelBg, RelFg: TZColor;
  BtnY: Integer;
begin
  Comm := FModel^.Community;
  if Comm = nil then Exit;
  if not Comm.LoggedIn then
  begin
    DrawCommunityLogin(R, '登录后管理好友与联系人', '搜索 zpascal.net 用户、发送好友请求、接受或拒绝请求。');
    Exit;
  end;
  LW := R.Right - R.Left;
  LeftW := ClampI(Round(LW * 0.46), 330, 520);
  if LW - LeftW - 12 < 270 then LeftW := LW - 284;
  if LeftW < 260 then LeftW := 260;
  LP := ZR(R.Left, R.Top, R.Left + LeftW, R.Bottom);
  RP := ZR(LP.Right + 12, R.Top, R.Right, R.Bottom);
  FCompListRect := LP;
  FCompRightRect := RP;

  FSurface.FillRoundRect(LP.Left, LP.Top, (LP.Right - LP.Left), (LP.Bottom - LP.Top), 12, FPal.Surface2);
  FSurface.StrokeRoundRect(LP.Left, LP.Top, (LP.Right - LP.Left), (LP.Bottom - LP.Top), 12, FPal.BorderSoft, 1);
  FSurface.Text('好友与用户搜索', LP.Left + 14, LP.Top + 12, 180, 13, FPal.Text, True, zaLeft, False);
  FSurface.Text('搜索 zpascal.net 用户；处理好友请求、发消息或加好友', LP.Left + 14, LP.Top + 33,
    (LP.Right - LP.Left) - 28, 10, FPal.Muted, False, zaLeft, True);
  X := LP.Left + 14;
  W := (LP.Right - LP.Left) - 28 - 80;
  FSurface.FillRoundRect(X, LP.Top + 56, W, 34, 9, FPal.Surface);
  FSurface.StrokeRoundRect(X, LP.Top + 56, W, 34, 9, FPal.Border, 1);
  SetInputRect('comm.search', X + 9, LP.Top + 62, W - 18, 22);
  Button('搜索', 'comm.search', LP.Right - 14 - 72, LP.Top + 56, 72, 34, 1, not Comm.Busy);
  FSurface.Line(LP.Left + 1, LP.Top + 100.5, LP.Right - 1, LP.Top + 100.5, FPal.BorderSoft, 1);

  Clip := ZR(LP.Left + 8, LP.Top + 106, LP.Right - 8, LP.Bottom - 8);
  FSurface.PushClipRect(Clip.Left, Clip.Top, Clip.Right - Clip.Left, Clip.Bottom - Clip.Top);
  Y := Clip.Top - Round(FFriendScroll);
  ContentH := 0;

  { Incoming friend requests }
  if Length(Comm.IncomingRequests) > 0 then
  begin
    FSurface.Text('好友请求 · 待处理 ' + IntToStr(Length(Comm.IncomingRequests)), Clip.Left + 6, Y + 4, 220, 10.5, FPal.Warning, True, zaLeft, False);
    Inc(Y, 26); Inc(ContentH, 26);
    for I := 0 to High(Comm.IncomingRequests) do
    begin
      U := Comm.IncomingRequests[I];
      RowH := 58;
      Sel := U.Id = Comm.SelectedUserId;
      FSurface.FillRoundRect(Clip.Left, Y, Clip.Right - Clip.Left, RowH, 10,
        PickColor(Sel, FPal.Selection, FPal.Surface));
      FSurface.StrokeRoundRect(Clip.Left, Y, Clip.Right - Clip.Left, RowH, 10, FPal.BorderSoft, 1);
      DrawAvatar(Clip.Left + 26, Y + 29, 15, U.Name, U.Online, FPal.WarningSoft, FPal.Warning, 4);
      FSurface.Text(U.Name, Clip.Left + 48, Y + 9, Clip.Right - Clip.Left - 170, 11.5, FPal.Text, True, zaLeft, True);
      S := '@' + U.Username;
      if U.Note <> '' then S := S + ' · ' + U.Note + ' 请求加你为好友' else S := S + ' 请求加你为好友';
      FSurface.Text(S, Clip.Left + 48, Y + 31, Clip.Right - Clip.Left - 170, 10, FPal.Muted, False, zaLeft, True);
      DrawUserAction(U, Clip.Right - 8, Y + 14);
      AddRegion('comm.selectuser', Clip.Left, Y, Clip.Right - Clip.Left, RowH, U.Id, '', True, True);
      DrawUserAction(U, Clip.Right - 8, Y + 14);
      Inc(Y, RowH + 6); Inc(ContentH, RowH + 6);
    end;
    Inc(Y, 4); Inc(ContentH, 4);
  end;

  { Outgoing requests }
  if Length(Comm.OutgoingRequests) > 0 then
  begin
    FSurface.Text('已发送的请求 ' + IntToStr(Length(Comm.OutgoingRequests)), Clip.Left + 6, Y + 4, 220, 10.5, FPal.Muted, True, zaLeft, False);
    Inc(Y, 26); Inc(ContentH, 26);
    for I := 0 to High(Comm.OutgoingRequests) do
    begin
      U := Comm.OutgoingRequests[I];
      RowH := 48;
      Sel := U.Id = Comm.SelectedUserId;
      FSurface.FillRoundRect(Clip.Left, Y, Clip.Right - Clip.Left, RowH, 9, PickColor(Sel, FPal.Selection, FPal.Surface));
      FSurface.StrokeRoundRect(Clip.Left, Y, Clip.Right - Clip.Left, RowH, 9, FPal.BorderSoft, 1);
      DrawAvatar(Clip.Left + 24, Y + 24, 13, U.Name, U.Online, FPal.Surface3, FPal.Text2, 3);
      FSurface.Text(U.Name, Clip.Left + 44, Y + 7, Clip.Right - Clip.Left - 130, 11, FPal.Text, True, zaLeft, True);
      FSurface.Text('等待对方通过，可先继续发消息', Clip.Left + 44, Y + 25, Clip.Right - Clip.Left - 130, 9.5, FPal.Muted, False, zaLeft, True);
      DrawUserAction(U, Clip.Right - 8, Y + 9);
      AddRegion('comm.selectuser', Clip.Left, Y, Clip.Right - Clip.Left, RowH, U.Id, '', True, True);
      DrawUserAction(U, Clip.Right - 8, Y + 9);
      Inc(Y, RowH + 4); Inc(ContentH, RowH + 4);
    end;
    Inc(Y, 4); Inc(ContentH, 4);
  end;

  { Search results }
  if Comm.SearchActive then
  begin
    FSurface.Text('搜索结果 · “' + Comm.SearchQuery + '” ' + IntToStr(Length(Comm.SearchUsersArr)),
      Clip.Left + 6, Y + 4, Clip.Right - Clip.Left - 60, 10.5, FPal.Accent, True, zaLeft, True);
    if Hover('comm.clearsearch') then
      FSurface.FillRoundRect(Clip.Right - 48, Y + 1, 42, 20, 6, FPal.Hover);
    FSurface.Text('清除', Clip.Right - 48, Y + 5, 42, 10, FPal.Muted, False, zaCenter, False);
    AddRegion('comm.clearsearch', Clip.Right - 50, Y, 46, 22, 0, '', True, True);
    Inc(Y, 26); Inc(ContentH, 26);
    if Length(Comm.SearchUsersArr) = 0 then
    begin
      FSurface.Text('没有找到匹配的用户，换个关键词试试。', Clip.Left + 6, Y + 6, Clip.Right - Clip.Left - 12, 11, FPal.Muted, False, zaLeft, True);
      Inc(Y, 34); Inc(ContentH, 34);
    end
    else
    begin
      for I := 0 to High(Comm.SearchUsersArr) do
      begin
        U := Comm.SearchUsersArr[I];
        RowH := 58;
        Sel := U.Id = Comm.SelectedUserId;
        Hov := Hover('comm.searchrow', U.Id);
        FSurface.FillRoundRect(Clip.Left, Y, Clip.Right - Clip.Left, RowH, 10,
          PickColor(Sel or Hov, PickColor(Sel, FPal.Selection, FPal.Hover), FPal.Surface));
        FSurface.StrokeRoundRect(Clip.Left, Y, Clip.Right - Clip.Left, RowH, 10, FPal.BorderSoft, 1);
        DrawAvatar(Clip.Left + 26, Y + 29, 15, U.Name, U.Online, FPal.AccentSoft, FPal.Accent, 4);
        FSurface.Text(U.Name, Clip.Left + 48, Y + 8, Clip.Right - Clip.Left - 150, 11.5, FPal.Text, True, zaLeft, True);
        S := '@' + U.Username;
        if U.Bio <> '' then S := S + ' · ' + U.Bio;
        FSurface.Text(S, Clip.Left + 48, Y + 30, Clip.Right - Clip.Left - 150, 10, FPal.Muted, False, zaLeft, True);
        DrawUserAction(U, Clip.Right - 8, Y + 14);
        AddRegion('comm.selectuser', Clip.Left, Y, Clip.Right - Clip.Left, RowH, U.Id, '', True, True);
        DrawUserAction(U, Clip.Right - 8, Y + 14);
        Inc(Y, RowH + 5); Inc(ContentH, RowH + 5);
      end;
    end;
    Inc(Y, 4); Inc(ContentH, 4);
  end;

  { Friends }
  FSurface.Text('我的好友 ' + IntToStr(Length(Comm.Friends)), Clip.Left + 6, Y + 4, 220, 10.5, FPal.Muted, True, zaLeft, False);
  Inc(Y, 26); Inc(ContentH, 26);
  if Length(Comm.Friends) = 0 then
  begin
    if (not Comm.SearchActive) and (Length(Comm.IncomingRequests) = 0) and (Length(Comm.OutgoingRequests) = 0) then
      FSurface.Text('还没有好友：在上方搜索用户名或昵称，发送第一条好友请求。', Clip.Left + 6, Y + 6,
        Clip.Right - Clip.Left - 12, 11, FPal.Muted, False, zaLeft, True);
    Inc(Y, 32); Inc(ContentH, 32);
  end
  else
  begin
    for I := 0 to High(Comm.Friends) do
    begin
      U := Comm.Friends[I];
      RowH := 62;
      Sel := U.Id = Comm.SelectedUserId;
      Hov := Hover('comm.friendrow', U.Id);
      if Sel then
        FSurface.FillRoundRect(Clip.Left, Y, Clip.Right - Clip.Left, RowH, 10, FPal.Selection)
      else if Hov then
        FSurface.FillRoundRect(Clip.Left, Y, Clip.Right - Clip.Left, RowH, 10, FPal.Hover);
      DrawAvatar(Clip.Left + 26, Y + 31, 16, U.Name, U.Online, FPal.AccentSoft, FPal.Accent, 4);
      FSurface.Text(U.Name, Clip.Left + 50, Y + 9, Clip.Right - Clip.Left - 150, 11.5, FPal.Text, True, zaLeft, True);
      S := '@' + U.Username;
      if U.ActivityText <> '' then S := S + ' · ' + U.ActivityText
      else if U.Bio <> '' then S := S + ' · ' + U.Bio;
      FSurface.Text(S, Clip.Left + 50, Y + 31, Clip.Right - Clip.Left - 140, 10, FPal.Muted, False, zaLeft, True);
      if U.Unread > 0 then
      begin
        if U.Unread > 99 then C := '99+' else C := IntToStr(U.Unread);
        AW := PillWidth(C, 9) + 4;
        FSurface.FillRoundRect(Clip.Left + 50, Y + 44, AW, 14, 7, FPal.Danger);
        FSurface.Text(C, Clip.Left + 50, Y + 45, AW, 8.5, FPal.OnAccent, True, zaCenter, False);
      end;
      Button('发消息', 'comm.message', Clip.Right - 78, Y + 16, 72, 30, 0, True, U.Id, U.Name);
      AddRegion('comm.selectuser', Clip.Left, Y, Clip.Right - Clip.Left, RowH, U.Id, '', True, True);
      AddRegion('comm.message', Clip.Right - 78, Y + 16, 72, 30, U.Id, U.Name, True, True);
      Inc(Y, RowH + 4); Inc(ContentH, RowH + 4);
    end;
  end;
  FSurface.ResetClip;

  MaxScroll := ContentH - (Clip.Bottom - Clip.Top);
  if MaxScroll < 0 then MaxScroll := 0;
  FFriendScroll := ClampF(FFriendScroll, 0, MaxScroll);

  { Right detail pane }
  FSurface.FillRoundRect(RP.Left, RP.Top, (RP.Right - RP.Left), (RP.Bottom - RP.Top), 12, FPal.Surface2);
  FSurface.StrokeRoundRect(RP.Left, RP.Top, (RP.Right - RP.Left), (RP.Bottom - RP.Top), 12, FPal.BorderSoft, 1);
  if not Comm.FindUser(Comm.SelectedUserId, U) then
  begin
    DrawEmptyState(ZR(RP.Left, RP.Top + 40, RP.Right, RP.Bottom), '友', '选择或搜索一位用户',
      '在左侧搜索用户名或昵称，发送好友请求；接受请求后即可发消息、发文件与推送卡片。');
    Exit;
  end;
  X := RP.Left + 24;
  DrawAvatar(X + 32, RP.Top + 42, 30, U.Name, U.Online, FPal.AccentSoft, FPal.Accent, 6);
  FSurface.Text(U.Name, X + 76, RP.Top + 18, (RP.Right - RP.Left) - 100, 17, FPal.Text, True, zaLeft, True);
  FSurface.Text('@' + U.Username, X + 76, RP.Top + 45, (RP.Right - RP.Left) - 100, 10.5, FPal.Muted, False, zaLeft, True);
  if U.Relation = 'friends' then
  begin
    RelBg := FPal.SuccessSoft; RelFg := FPal.Success;
  end
  else if U.Relation = 'incoming' then
  begin
    RelBg := FPal.WarningSoft; RelFg := FPal.Warning;
  end
  else
  begin
    RelBg := FPal.Surface3; RelFg := FPal.Text2;
  end;
  S := ZRelLabel(U.Relation);
  if U.Online then S := S + ' · 在线' else S := S + ' · 离线';
  AW := PillWidth(S, 10);
  DrawPill(X, RP.Top + 86, S, RelBg, RelFg, 10);
  Y := RP.Top + 120;
  if U.Relation = 'friends' then
  begin
    Button('发消息', 'comm.message', X, Y, 92, 36, 1, True, U.Id, U.Name);
    Button('移除好友', 'comm.removefriend', X + 100, Y, 92, 36, 3, not Comm.Busy, U.Id);
  end
  else if U.Relation = 'incoming' then
  begin
    Button('接受请求', 'comm.acceptfriend', X, Y, 98, 36, 1, True, U.Id);
    Button('拒绝', 'comm.rejectfriend', X + 106, Y, 76, 36, 0, True, U.Id);
  end
  else if U.Relation = 'outgoing' then
  begin
    DrawPill(X, Y + 6, '等待对方通过', FPal.Surface3, FPal.Muted, 10.5);
    Button('发消息', 'comm.message', X + 120, Y, 92, 36, 0, True, U.Id, U.Name);
  end
  else
  begin
    Button('加为好友', 'comm.addfriend', X, Y, 104, 36, 1, True, U.Id);
    Button('发消息', 'comm.message', X + 112, Y, 92, 36, 0, True, U.Id, U.Name);
  end;
  Y := Y + 54;
  if U.Note <> '' then
  begin
    FSurface.FillRoundRect(X, Y, (RP.Right - RP.Left) - 48, 48, 9, FPal.WarningSoft);
    FSurface.Text('好友请求留言：' + U.Note, X + 12, Y + 14, (RP.Right - RP.Left) - 72, 10.5, FPal.Warning, False, zaLeft, True);
    Inc(Y, 58);
  end;
  if U.Bio <> '' then
  begin
    FSurface.Text('个人简介', X, Y, 120, 10.5, FPal.Muted, True, zaLeft, False);
    Inc(Y, 22);
    WrapTo(U.Bio, (RP.Right - RP.Left) - 48, 11, False, Lines);
    for I := 0 to High(Lines) do
    begin
      if Y + 17 > RP.Bottom - 14 then Break;
      FSurface.Text(Lines[I], X, Y, (RP.Right - RP.Left) - 48, 11, FPal.Text2, False, zaLeft, False);
      Inc(Y, 18);
    end;
    Inc(Y, 8);
  end;
  if U.ActivityText <> '' then
  begin
    if Y + 52 < RP.Bottom - 14 then
    begin
      FSurface.FillRoundRect(X, Y, (RP.Right - RP.Left) - 48, 50, 9, FPal.Surface);
      FSurface.StrokeRoundRect(X, Y, (RP.Right - RP.Left) - 48, 50, 9, FPal.BorderSoft, 1);
      FSurface.Text('最近动态', X + 12, Y + 8, 100, 9.5, FPal.Muted, True, zaLeft, False);
      FSurface.Text(U.ActivityText, X + 12, Y + 25, (RP.Right - RP.Left) - 72, 10.5, FPal.Text2, False, zaLeft, True);
      Inc(Y, 60);
    end;
  end;
  NoteY := RP.Bottom - 98;
  if NoteY > Y + 8 then
  begin
    FSurface.Line(X, NoteY - 10, RP.Right - 24, NoteY - 10, FPal.BorderSoft, 1);
    FSurface.Text('站内文件与推送', X, NoteY, (RP.Right - RP.Left) - 48, 10.5, FPal.Muted, True, zaLeft, False);
    FSurface.Text('• 文件：仅好友可发，单个最大 20 MB，中转保存 5 天', X, NoteY + 22, (RP.Right - RP.Left) - 48, 10, FPal.Muted, False, zaLeft, True);
    FSurface.Text('• 推送卡片：在「消息」会话顶部点击「推送卡片」', X, NoteY + 40, (RP.Right - RP.Left) - 48, 10, FPal.Muted, False, zaLeft, True);
    FSurface.Text('• 好友请求：每 10 分钟最多向同一用户发送 6 次', X, NoteY + 58, (RP.Right - RP.Left) - 48, 10, FPal.Muted, False, zaLeft, True);
  end;
end;

procedure TZShellUI.DrawCommunityOnline(const R: TRect);
var
  Comm: TZCommunity;
  RPW, LW, I, Y, RowH, ContentH, X, W, OnlineFriends, CW: Integer;
  LP, RP, Clip: TRect;
  U: TZCommunityUser;
  S: string;
  MaxScroll: Single;
  Rows: TZCommunityUserArray;
begin
  Comm := FModel^.Community;
  if Comm = nil then Exit;
  if not Comm.LoggedIn then
  begin
    DrawCommunityLogin(R, '登录后查看在线用户', '查看站内当前在线用户，并快速发起聊天或加好友。');
    Exit;
  end;
  RPW := 0;
  if (R.Right - R.Left) >= 840 then RPW := 270;
  LW := (R.Right - R.Left) - RPW - PickInt(RPW > 0, 12, 0);
  LP := ZR(R.Left, R.Top, R.Left + LW, R.Bottom);
  RP := ZR(LP.Right + 12, R.Top, R.Right, R.Bottom);
  FCompListRect := LP;
  FCompRightRect := RP;
  FSurface.FillRoundRect(LP.Left, LP.Top, (LP.Right - LP.Left), (LP.Bottom - LP.Top), 12, FPal.Surface2);
  FSurface.StrokeRoundRect(LP.Left, LP.Top, (LP.Right - LP.Left), (LP.Bottom - LP.Top), 12, FPal.BorderSoft, 1);
  FSurface.Text('当前在线', LP.Left + 14, LP.Top + 12, 100, 13, FPal.Text, True, zaLeft, False);
  S := IntToStr(Comm.OnlineTotal) + ' 人';
  DrawPill(LP.Left + 86, LP.Top + 11, S, FPal.SuccessSoft, FPal.Success, 10);
  if Hover('comm.refresh') then
    FSurface.FillRoundRect(LP.Right - 54, LP.Top + 8, 44, 24, 7, FPal.Hover);
  FSurface.Text('刷新', LP.Right - 54, LP.Top + 12, 44, 10, FPal.Accent, False, zaCenter, False);
  AddRegion('comm.refresh', LP.Right - 56, LP.Top + 6, 48, 28, 0, '', True, True);
  FSurface.Text('最近 70 秒内活跃的 zpascal.net 用户；每 15 秒自动刷新', LP.Left + 14, LP.Top + 36,
    (LP.Right - LP.Left) - 28, 10, FPal.Muted, False, zaLeft, True);
  FSurface.Line(LP.Left + 1, LP.Top + 58.5, LP.Right - 1, LP.Top + 58.5, FPal.BorderSoft, 1);

  Clip := ZR(LP.Left + 8, LP.Top + 64, LP.Right - 8, LP.Bottom - 8);
  FSurface.PushClipRect(Clip.Left, Clip.Top, Clip.Right - Clip.Left, Clip.Bottom - Clip.Top);
  SetLength(Rows, 0);
  for I := 0 to High(Comm.OnlineUsers) do
    if Comm.OnlineUsers[I].Id > 0 then
    begin
      SetLength(Rows, Length(Rows) + 1);
      Rows[High(Rows)] := Comm.OnlineUsers[I];
    end;
  if (not Comm.OnlineLoaded) and (Length(Rows) = 0) then
    FSurface.Text('正在读取在线用户…', Clip.Left, Clip.Top + 36, (Clip.Right - Clip.Left), 11.5, FPal.Muted, False, zaCenter, False)
  else if Length(Rows) = 0 then
    DrawEmptyState(Clip, '线', '当前没有其他在线用户', '站点用户打开 zpascal.net 或 Z-Studio 后会出现在这里。')
  else
  begin
    RowH := 64;
    ContentH := Length(Rows) * RowH;
    MaxScroll := ContentH - (Clip.Bottom - Clip.Top);
    if MaxScroll < 0 then MaxScroll := 0;
    FOnlineScroll := ClampF(FOnlineScroll, 0, MaxScroll);
    Y := Clip.Top - Round(FOnlineScroll);
    for I := 0 to High(Rows) do
    begin
      U := Rows[I];
      if (Y + RowH >= Clip.Top) and (Y <= Clip.Bottom) then
      begin
        if Hover('comm.onlinerow', U.Id) then
          FSurface.FillRoundRect(Clip.Left, Y, (Clip.Right - Clip.Left), RowH - 4, 10, FPal.Hover)
        else
          FSurface.FillRoundRect(Clip.Left, Y, (Clip.Right - Clip.Left), RowH - 4, 10, FPal.Surface);
        FSurface.StrokeRoundRect(Clip.Left, Y, (Clip.Right - Clip.Left), RowH - 4, 10, FPal.BorderSoft, 1);
        DrawAvatar(Clip.Left + 26, Y + 30, 16, U.Name, True, FPal.AccentSoft, FPal.Accent, 4);
        FSurface.Text(U.Name, Clip.Left + 50, Y + 9, (Clip.Right - Clip.Left) - 190, 11.5, FPal.Text, True, zaLeft, True);
        S := '@' + U.Username;
        if U.ActivityText <> '' then S := S + ' · ' + U.ActivityText
        else if U.Bio <> '' then S := S + ' · ' + U.Bio;
        FSurface.Text(S, Clip.Left + 50, Y + 31, (Clip.Right - Clip.Left) - 170, 10, FPal.Muted, False, zaLeft, True);
        DrawUserAction(U, Clip.Right - 8, Y + 15);
      end;
      Inc(Y, RowH);
    end;
  end;
  FSurface.ResetClip;

  if RPW = 0 then Exit;
  FSurface.FillRoundRect(RP.Left, RP.Top, (RP.Right - RP.Left), (RP.Bottom - RP.Top), 12, FPal.Surface2);
  FSurface.StrokeRoundRect(RP.Left, RP.Top, (RP.Right - RP.Left), (RP.Bottom - RP.Top), 12, FPal.BorderSoft, 1);
  X := RP.Left + 18;
  W := (RP.Right - RP.Left) - 36;
  FSurface.Text('在线概览', X, RP.Top + 14, W, 13, FPal.Text, True, zaLeft, False);
  FSurface.Text(IntToStr(Comm.OnlineTotal), X, RP.Top + 38, W, 32, FPal.Accent, True, zaLeft, False);
  FSurface.Text('位用户当前在线', X, RP.Top + 84, W, 10.5, FPal.Muted, False, zaLeft, False);
  FSurface.Line(X, RP.Top + 112, RP.Right - 18, RP.Top + 112, FPal.BorderSoft, 1);
  OnlineFriends := 0;
  for I := 0 to High(Comm.Friends) do
    if Comm.Friends[I].Online then Inc(OnlineFriends);
  Y := RP.Top + 124;
  FSurface.Text('站点总在线', X, Y, 110, 10.5, FPal.Muted, False, zaLeft, False);
  FSurface.Text(IntToStr(Comm.SiteOnlineTotal), RP.Right - 100, Y, 82, 10.5, FPal.Text, True, zaRight, False);
  Inc(Y, 24);
  FSurface.Text('我的好友在线', X, Y, 110, 10.5, FPal.Muted, False, zaLeft, False);
  FSurface.Text(IntToStr(OnlineFriends), RP.Right - 100, Y, 82, 10.5, FPal.Success, True, zaRight, False);
  Inc(Y, 24);
  FSurface.Text('最近刷新', X, Y, 110, 10.5, FPal.Muted, False, zaLeft, False);
  FSurface.Text(Comm.OnlineUpdatedText, RP.Right - 150, Y, 132, 10, FPal.Text2, False, zaRight, True);
  Inc(Y, 36);
  Button('刷新在线列表', 'comm.refresh', X, Y, W, 34, 0, not Comm.Busy);
  Inc(Y, 42);
  Button('搜索并加好友', 'comm.tab', X, Y, W, 34, 1, True, 1);
  Inc(Y, 42);
  Button('打开网页版 im.html', 'comm.open', X, Y, W, 34, 2, True, 0, 'https://zpascal.net/im.html');
  Inc(Y, 54);
  if Y + 74 < RP.Bottom then
  begin
    FSurface.Line(X, Y - 8, RP.Right - 18, Y - 8, FPal.BorderSoft, 1);
    FSurface.FillRoundRect(X, Y, W, 70, 9, FPal.Surface);
    FSurface.StrokeRoundRect(X, Y, W, 70, 9, FPal.BorderSoft, 1);
    FSurface.Text('提示', X + 12, Y + 9, 60, 10, FPal.Accent, True, zaLeft, False);
    FSurface.Text('好友在线时可直接发消息；非好友可先加好友，通过后再发文件与推送卡片。',
      X + 12, Y + 28, W - 24, 10, FPal.Muted, False, zaLeft, True);
  end;
end;

procedure TZShellUI.DrawCommunityFeed(const R: TRect);
var
  Comm: TZCommunity;
  LX, LY, LW, RX, RY, RW, I, LI, RowY, TextW, SumW, H, Y, FieldsW, CW2: Integer;
  MetaText, S: string;
  FI: TZCommunityFeedItem;
  Clip: TRect;
  MaxScroll: Single;
  CardH: Integer;
  Lines: TStringArray;
  Tw: Integer;
begin
  Comm := FModel^.Community;
  if Comm = nil then Exit;
  LX := R.Left;
  LY := R.Top;
  LW := Round((R.Right - R.Left) * 0.56) - 6;
  if R.Right - R.Left < 760 then LW := R.Right - R.Left - 330;
  if LW < 320 then LW := 320;
  FSurface.FillRoundRect(LX, LY, LW, R.Bottom - R.Top, 12, FPal.Surface2);
  FSurface.StrokeRoundRect(LX, LY, LW, R.Bottom - R.Top, 12, FPal.BorderSoft, 1);
  FSurface.Text('官方公告与动态', LX + 16, LY + 13, 200, 13, FPal.Text, True, zaLeft, False);
  if Hover('comm.refresh') then
    FSurface.FillRoundRect(LX + LW - 60, LY + 9, 46, 24, 7, FPal.Hover);
  FSurface.Text('刷新', LX + LW - 60, LY + 13, 46, 10, FPal.Accent, False, zaCenter, False);
  AddRegion('comm.refresh', LX + LW - 62, LY + 7, 50, 28, 0, '', True, True);

  Clip := ZR(LX + 8, LY + 44, LX + LW - 8, R.Bottom - 8);
  FFeedRect := Clip;
  FCompFeedRect := Clip;
  FSurface.PushClipRect(Clip.Left, Clip.Top, (Clip.Right - Clip.Left), (Clip.Bottom - Clip.Top));
  if Length(Comm.Feed) = 0 then
  begin
    if Comm.Busy then
      FSurface.Text('正在读取最新公告与动态…', Clip.Left, Clip.Top + 30, (Clip.Right - Clip.Left), 11.5, FPal.Muted, False, zaCenter, False)
    else
    begin
      FSurface.Text('暂无动态或当前网络不可用', Clip.Left, Clip.Top + 30, (Clip.Right - Clip.Left), 11.5, FPal.Muted, False, zaCenter, False);
      Button('重新加载', 'comm.refresh', Clip.Left + (Clip.Right - Clip.Left) div 2 - 52, Clip.Top + 62, 104, 32, 0);
    end;
  end
  else
  begin
    TextW := LW - 46;
    SumW := TextW - 74;
    if SumW < 160 then SumW := 160;
    MaxScroll := 0;
    for I := 0 to High(Comm.Feed) do
    begin
      WrapTo(Comm.Feed[I].Summary, SumW, 11, False, Lines);
      CardH := 44 + Length(Lines) * 17 + 12;
      MaxScroll := MaxScroll + CardH + 8;
    end;
    MaxScroll := MaxScroll - (Clip.Bottom - Clip.Top);
    if MaxScroll < 0 then MaxScroll := 0;
    FFeedScroll := ClampF(FFeedScroll, 0, MaxScroll);
    RowY := Clip.Top - Round(FFeedScroll);
    for I := 0 to High(Comm.Feed) do
    begin
      FI := Comm.Feed[I];
      WrapTo(FI.Summary, SumW, 11, False, Lines);
      H := 44 + Length(Lines) * 17 + 12;
      if (RowY + H >= Clip.Top) and (RowY <= Clip.Bottom) then
      begin
        FSurface.FillRoundRect(Clip.Left, RowY, (Clip.Right - Clip.Left), H, 10, FPal.Surface);
        FSurface.StrokeRoundRect(Clip.Left, RowY, (Clip.Right - Clip.Left), H, 10, FPal.BorderSoft, 1);
        DrawPill(Clip.Left + 12, RowY + 10, FI.Tag, FPal.AccentSoft, FPal.Accent, 9.5);
        FSurface.Text(FI.Title, Clip.Left + 12, RowY + 32, TextW, 12, FPal.Text, True, zaLeft, True);
        for LI := 0 to High(Lines) do
          FSurface.Text(Lines[LI], Clip.Left + 12, RowY + 52 + LI * 17, SumW, 11, FPal.Text2, False, zaLeft, False);
        if FI.Meta <> '' then
        begin
          MetaText := FI.Meta;
          if (Length(MetaText) >= 16) and (MetaText[11] = 'T') then
          begin
            MetaText := Copy(MetaText, 1, 16);
            MetaText[11] := ' ';
          end;
          FSurface.Text(MetaText, Clip.Right - 156, RowY + 12, 142, 9.5, FPal.Muted, False, zaRight, True);
        end;
        if FI.Url <> '' then
        begin
          FSurface.Text('查看 ↗', Clip.Right - 66, RowY + H - 22, 54, 10, FPal.Accent, True, zaRight, False);
          AddRegion('comm.open', Clip.Left, RowY, (Clip.Right - Clip.Left), H, 0, FI.Url, True, True);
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
  FCompRightRect := ZR(RX, RY, R.Right, R.Bottom);
  FSurface.FillRoundRect(RX, RY, RW, R.Bottom - RY, 12, FPal.Surface2);
  FSurface.StrokeRoundRect(RX, RY, RW, R.Bottom - RY, 12, FPal.BorderSoft, 1);
  FieldsW := RW - 36;
  FSurface.Text('推送到 Z-Studio', RX + 18, RY + 13, RW - 36, 13, FPal.Text, True, zaLeft, False);
  FSurface.Text('把 Demo、工具或文章推荐给 Z 系 COO，审核后进入网站与客户端。',
    RX + 18, RY + 34, RW - 36, 10.5, FPal.Muted, False, zaLeft, True);

  if not Comm.LoggedIn then
  begin
    FSurface.Text('登录网站账号后即可查看协议并推送。', RX + 18, RY + 78, RW - 36, 11.5, FPal.Text2, True, zaLeft, True);
    Button('登录网站账号', 'comm.loginprompt', RX + 18, RY + 108, 140, 36, 1);
    Button('打开网站推送页', 'comm.open', RX + 18, RY + 152, 150, 36, 0, True, 0, 'https://zpascal.net/im.html?push=1');
    Exit;
  end;

  if not Comm.PushAgreementAccepted then
  begin
    Y := RY + 64;
    FSurface.FillRoundRect(RX + 18, Y, RW - 36, 148, 10, FPal.WarningSoft);
    DrawPill(RX + 30, Y + 12, '需要同意协议', FPal.Surface, FPal.Warning, 9.5);
    S := '《' + Comm.PushAgreementTitle + '》';
    FSurface.Text(S, RX + 30, Y + 38, RW - 60, 12, FPal.Text, True, zaLeft, True);
    if Comm.PushAgreementVersion <> '' then
      FSurface.Text('版本 ' + Comm.PushAgreementVersion, RX + 30, Y + 58, RW - 60, 9.5, FPal.Warning, False, zaLeft, False);
    FSurface.Text('所有注册用户默认都可以推送，但提交前必须阅读并同意推送许可协议；提交后由 Z 系 COO 每小时审核一次。',
      RX + 30, Y + 76, RW - 60, 10, FPal.Text2, False, zaLeft, True);
    Button('同意协议并继续', 'comm.agree', RX + 18, Y + 162, 144, 36, 1, not Comm.Busy);
    Button('查看协议全文 ↗', 'comm.open', RX + 170, Y + 162, 142, 36, 0, True, 0, 'https://zpascal.net/push.html');
    FSurface.Text('同意后会记录到你的网站账号，可随时在网页版查看协议版本。',
      RX + 18, Y + 212, RW - 36, 10, FPal.Muted, False, zaLeft, True);
  end
  else
  begin
    Y := RY + 62;
    DrawPill(RX + 18, Y, '✓ 已同意协议 · 可推送', FPal.SuccessSoft, FPal.Success, 9.5);
    Y := Y + 28;
    FSurface.Text('标题', RX + 18, Y, 120, 10.5, FPal.Muted, False, zaLeft, False);
    FSurface.FillRoundRect(RX + 18, Y + 18, RW - 36, 34, 8, FPal.Surface);
    FSurface.StrokeRoundRect(RX + 18, Y + 18, RW - 36, 34, 8, FPal.Border, 1);
    SetInputRect('push.title', RX + 27, Y + 24, RW - 54, 22);
    Y := Y + 62;
    FSurface.Text('内容描述', RX + 18, Y, 120, 10.5, FPal.Muted, False, zaLeft, False);
    H := R.Bottom - (Y + 18) - 128;
    if H > 150 then H := 150;
    if H < 82 then H := 82;
    FSurface.FillRoundRect(RX + 18, Y + 18, RW - 36, H, 8, FPal.Surface);
    FSurface.StrokeRoundRect(RX + 18, Y + 18, RW - 36, H, 8, FPal.Border, 1);
    SetInputRect('push.text', RX + 26, Y + 24, RW - 52, H - 12);
    Y := Y + 18 + H + 10;
    Button('推送到 Z-Studio', 'comm.push', RX + 18, Y, 148, 34, 1, not Comm.Busy);
    CW2 := RW - 36 - 156;
    if CW2 >= 110 then
      Button('打开推送页', 'comm.open', RX + 174, Y, CW2, 34, 0, True, 0, 'https://zpascal.net/im.html?push=1')
    else
      Button('推送页', 'comm.open', RX + 174, Y, 68, 34, 0, True, 0, 'https://zpascal.net/im.html?push=1');
    Y := Y + 42;
    if Comm.PushResult <> '' then
    begin
      WrapTo(Comm.PushResult, RW - 36, 10, False, Lines);
      for LI := 0 to High(Lines) do
      begin
        if Y + 15 > R.Bottom - 8 then Break;
        if Comm.PushOk then
          FSurface.Text(PickStr(LI = 0, '✓ ', '') + Lines[LI], RX + 18, Y, RW - 36, 10, FPal.Success, False, zaLeft, True)
        else
          FSurface.Text(PickStr(LI = 0, '⚠ ', '') + Lines[LI], RX + 18, Y, RW - 36, 10, FPal.Danger, False, zaLeft, True);
        Inc(Y, 15);
      end;
    end;
    Y := Max(Y + 6, R.Bottom - 106);
    if Y + 94 <= R.Bottom - 6 then
    begin
      FSurface.Line(RX + 18, Y - 8, RX + RW - 18, Y - 8, FPal.BorderSoft, 1);
      FSurface.Text('与好友互推（推送卡片）', RX + 18, Y, RW - 36, 10.5, FPal.Text, True, zaLeft, False);
      FSurface.Text('在「消息」进入任一好友会话，点击顶部「推送卡片」，把标题、摘要和链接作为卡片直接发给好友。',
        RX + 18, Y + 20, RW - 36, 10, FPal.Muted, False, zaLeft, True);
      Button('去消息发推送卡片', 'comm.tab', RX + 18, Y + 52, 140, 30, 0, True, 0);
    end;
  end;
end;

procedure TZShellUI.DrawCommunityContact(const R: TRect);
var
  Comm: TZCommunity;
  X, Y, W, H: Integer;
begin
  Comm := FModel^.Community;
  if Comm = nil then Exit;
  W := 600;
  if W > (R.Right - R.Left) - 16 then W := (R.Right - R.Left) - 16;
  H := Min(470, (R.Bottom - R.Top) - 8);
  X := R.Left + ((R.Right - R.Left) - W) div 2;
  Y := R.Top + 4;
  FSurface.FillRoundRect(X, Y, W, H, 14, FPal.Surface2);
  FSurface.StrokeRoundRect(X, Y, W, H, 14, FPal.BorderSoft, 1);
  FSurface.Text('联系老张', X + 24, Y + 16, W - 48, 17, FPal.Text, True, zaLeft, False);
  FSurface.Text('留言会直接投递到老张的站内消息和邮箱；请留下有效联系方式，方便回复。', X + 24, Y + 44, W - 48, 11, FPal.Muted, False, zaLeft, True);

  FSurface.Text('称呼', X + 24, Y + 80, 120, 10.5, FPal.Muted, False, zaLeft, False);
  FSurface.FillRoundRect(X + 24, Y + 100, 250, 36, 9, FPal.Surface);
  FSurface.StrokeRoundRect(X + 24, Y + 100, 250, 36, 9, FPal.Border, 1);
  SetInputRect('contact.name', X + 34, Y + 108, 230, 22);

  FSurface.Text('邮箱（选填，用于接收回执）', X + 286, Y + 80, 250, 10.5, FPal.Muted, False, zaLeft, False);
  FSurface.FillRoundRect(X + 286, Y + 100, W - 310, 36, 9, FPal.Surface);
  FSurface.StrokeRoundRect(X + 286, Y + 100, W - 310, 36, 9, FPal.Border, 1);
  SetInputRect('contact.email', X + 296, Y + 108, W - 330, 22);

  FSurface.Text('主题', X + 24, Y + 150, 120, 10.5, FPal.Muted, False, zaLeft, False);
  FSurface.FillRoundRect(X + 24, Y + 170, W - 48, 36, 9, FPal.Surface);
  FSurface.StrokeRoundRect(X + 24, Y + 170, W - 48, 36, 9, FPal.Border, 1);
  SetInputRect('contact.subject', X + 34, Y + 178, W - 68, 22);

  FSurface.Text('留言内容', X + 24, Y + 220, 120, 10.5, FPal.Muted, False, zaLeft, False);
  FSurface.FillRoundRect(X + 24, Y + 240, W - 48, 112, 9, FPal.Surface);
  FSurface.StrokeRoundRect(X + 24, Y + 240, W - 48, 112, 9, FPal.Border, 1);
  SetInputRect('contact.msg', X + 32, Y + 248, W - 64, 96);

  Button('发送留言', 'comm.contact', X + 24, Y + 366, 140, 38, 1, not Comm.Busy);
  if Comm.ContactResult <> '' then
  begin
    if Comm.ContactOk then
      FSurface.Text('✓ ' + Comm.ContactResult, X + 176, Y + 376, W - 200, 11, FPal.Success, False, zaLeft, True)
    else
      FSurface.Text('⚠ ' + Comm.ContactResult, X + 176, Y + 376, W - 200, 11, FPal.Danger, False, zaLeft, True);
  end;
  FSurface.Text('公开留言接口限流：每 IP 每小时 12 次；请勿重复提交。', X + 24, Y + 416, W - 48, 10, FPal.Muted, False, zaLeft, True);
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
    FModalRect.Left := 0;
    FModalRect.Top := 0;
    FModalRect.Right := W;
    FModalRect.Bottom := H;
    DrawCommunityWorkspace(FModalRect);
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
          else if Copy(IdStr, 1, 5) <> 'comm.' then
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
    case FModel^.Community.Tab of
      0:
        begin
          if (X >= FCompListRect.Left) and (X < FCompListRect.Right) then
            FThreadScroll := Max(0, FThreadScroll + Step)
          else if (X >= FCompMainRect.Left) and (X < FCompMainRect.Right) and
                  (Y < FCompMainRect.Top + FCompMainRect.Bottom - 50) then
            FMsgScroll := Max(0, FMsgScroll + Step);
        end;
      1: FFriendScroll := Max(0, FFriendScroll + Step);
      2:
        if (FCompRightRect.Left = 0) or (X < FCompRightRect.Left) then
          FOnlineScroll := Max(0, FOnlineScroll + Step);
      3:
        if (X >= FCompFeedRect.Left) and (X < FCompFeedRect.Right) and
           (Y >= FCompFeedRect.Top) and (Y < FCompFeedRect.Bottom) then
          FFeedScroll := Max(0, FFeedScroll + Step);
    end;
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
