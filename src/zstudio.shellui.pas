unit ZStudio.ShellUI;

{ Z-Studio 2.15 "Flux Workbench" rendered shell: a vector-drawn,
  animation-aware desktop UI painted by TZSurface (GDI+) over the LCL host
  form. The host keeps native LCL TEdit/TMemo overlays for IME, clipboard and
  password input. 2.15 adds an icon navigation rail, command top bar, SDCPP
  icon set and the indigo / teal Flux palette. }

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
    Bg, Surface, Surface2, Surface3, Sidebar, RailBg, TopBar, Border, BorderSoft: TZColor;
    Text, Text2, Muted, Accent, AccentHover, AccentSoft, Accent2, Violet, OnAccent: TZColor;
    Success, SuccessSoft, Warning, WarningSoft, Danger, DangerSoft, Info, InfoSoft: TZColor;
    Scrim, Shadow, Glow, HeroBg, HeroBorder: TZColor;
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
    FIconDir: string;
    function IconPath(const Name: string; WhiteVariant: Boolean): string;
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
      Enabled: Boolean = True; Data: Integer = 0; S: string = ''; const Glyph: string = ''): Integer;
    function BtnW(const Caption, Glyph: string; SizePx: Single; Bold: Boolean = False): Integer;
    procedure DrawPill(X, Y: Integer; const Caption: string; Bg, Fg: TZColor; SizePx: Single = 11);
    function PillWidth(const Caption: string; SizePx: Single = 11): Integer;
    function KindGlyph(const KindCode: string): string;
    procedure KindGradient(const KindCode: string; out C1, C2: TZColor);
    procedure DrawKindTile(X, Y, Size: Integer; const KindCode: string; Hovered: Boolean);
    procedure DrawGlyph(const Name: string; X, Y, Size: Integer; WhiteVariant: Boolean);
    procedure DrawIconButton(const Id: string; X, Y, Size: Integer; const Glyph: string;
      Hovered, Active: Boolean; Data: Integer = 0; S: string = '');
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
    FPal.Bg := ZRGB($F3, $F5, $FB);
    FPal.Surface := ZRGB($FF, $FF, $FF);
    FPal.Surface2 := ZRGB($F5, $F7, $FC);
    FPal.Surface3 := ZRGB($ED, $F1, $F8);
    FPal.RailBg := ZRGB($FB, $FC, $FF);
    FPal.Sidebar := FPal.RailBg;
    FPal.TopBar := ZRGB($FF, $FF, $FF);
    FPal.Border := ZRGB($DC, $E3, $EF);
    FPal.BorderSoft := ZRGB($ED, $F1, $F7);
    FPal.Text := ZRGB($0F, $17, $2A);
    FPal.Text2 := ZRGB($33, $41, $55);
    FPal.Muted := ZRGB($64, $74, $8B);
    FPal.Accent := ZRGB($43, $38, $CA);
    FPal.AccentHover := ZRGB($37, $30, $A3);
    FPal.AccentSoft := ZRGB($EE, $F2, $FF);
    FPal.Accent2 := ZRGB($0D, $94, $88);
    FPal.Violet := ZRGB($7C, $3A, $ED);
    FPal.OnAccent := ZRGB($FF, $FF, $FF);
    FPal.Success := ZRGB($15, $80, $3D);
    FPal.SuccessSoft := ZRGB($E7, $F7, $EE);
    FPal.Warning := ZRGB($B4, $53, $09);
    FPal.WarningSoft := ZRGB($FE, $F3, $C7);
    FPal.Danger := ZRGB($BE, $12, $3C);
    FPal.DangerSoft := ZRGB($FF, $E4, $E9);
    FPal.Info := ZRGB($03, $69, $A1);
    FPal.InfoSoft := ZRGB($E0, $F2, $FE);
    FPal.Scrim := ZRGB($0F, $17, $2A, 132);
    FPal.Shadow := ZRGB($0F, $17, $2A, 34);
    FPal.Glow := ZRGB($A5, $B4, $FC);
    FPal.HeroBg := ZRGB($F7, $F9, $FF);
    FPal.HeroBorder := ZRGB($DD, $E4, $F5);
    FPal.Hover := ZRGB($F3, $F6, $FC);
    FPal.Pressed := ZRGB($E8, $EE, $F8);
    FPal.Selection := ZRGB($EE, $F2, $FF);
    FPal.RepoBg := ZRGB($E0, $F2, $FE);
    FPal.RepoFg := ZRGB($03, $69, $A1);
    FPal.ModelBg := ZRGB($F3, $E8, $FF);
    FPal.ModelFg := ZRGB($7E, $22, $CE);
    FPal.KnowBg := ZRGB($FE, $F3, $C7);
    FPal.KnowFg := ZRGB($B4, $53, $09);
  end
  else
  begin
    FPal.Bg := ZRGB($0B, $11, $20);
    FPal.Surface := ZRGB($11, $1A, $2E);
    FPal.Surface2 := ZRGB($16, $22, $38);
    FPal.Surface3 := ZRGB($1C, $2C, $47);
    FPal.RailBg := ZRGB($0B, $13, $24);
    FPal.Sidebar := FPal.RailBg;
    FPal.TopBar := ZRGB($0E, $17, $2A);
    FPal.Border := ZRGB($26, $36, $50);
    FPal.BorderSoft := ZRGB($1B, $29, $42);
    FPal.Text := ZRGB($E8, $EF, $F9);
    FPal.Text2 := ZRGB($CB, $D5, $E1);
    FPal.Muted := ZRGB($94, $A3, $B8);
    FPal.Accent := ZRGB($81, $8C, $F8);
    FPal.AccentHover := ZRGB($A5, $B4, $FC);
    FPal.AccentSoft := ZRGB($1E, $2A, $50);
    FPal.Accent2 := ZRGB($2D, $D4, $BF);
    FPal.Violet := ZRGB($C0, $84, $FC);
    FPal.OnAccent := ZRGB($0B, $11, $20);
    FPal.Success := ZRGB($34, $D3, $99);
    FPal.SuccessSoft := ZRGB($11, $33, $28);
    FPal.Warning := ZRGB($FB, $BF, $24);
    FPal.WarningSoft := ZRGB($3A, $2C, $12);
    FPal.Danger := ZRGB($FB, $71, $85);
    FPal.DangerSoft := ZRGB($3E, $1A, $27);
    FPal.Info := ZRGB($38, $BD, $F8);
    FPal.InfoSoft := ZRGB($10, $2D, $42);
    FPal.Scrim := ZRGB($02, $06, $0F, 178);
    FPal.Shadow := ZRGB($00, $00, $00, 96);
    FPal.Glow := ZRGB($63, $66, $F1);
    FPal.HeroBg := ZRGB($13, $20, $3A);
    FPal.HeroBorder := ZRGB($2A, $3D, $61);
    FPal.Hover := ZRGB($17, $25, $3F);
    FPal.Pressed := ZRGB($1F, $31, $50);
    FPal.Selection := ZRGB($1D, $2B, $54);
    FPal.RepoBg := ZRGB($12, $2B, $3E);
    FPal.RepoFg := ZRGB($7D, $D3, $FC);
    FPal.ModelBg := ZRGB($2A, $1C, $4D);
    FPal.ModelFg := ZRGB($C4, $B5, $FD);
    FPal.KnowBg := ZRGB($38, $2C, $12);
    FPal.KnowFg := ZRGB($FC, $D3, $4E);
  end;
end;function TZShellUI.RegionKey(const Id: string; Data: Integer; S: string): string;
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

function TZShellUI.IconPath(const Name: string; WhiteVariant: Boolean): string;
var
  Dir, Suffix: string;
  I: Integer;
begin
  Result := '';
  if Trim(Name) = '' then
    Exit;
  if FIconDir = '' then
  begin
    FIconDir := '-';
    Dir := ExcludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0)));
    for I := 0 to 4 do
    begin
      if DirectoryExists(Dir + '\assets\icons\ui') then
      begin
        FIconDir := Dir + '\assets\icons\ui';
        Break;
      end;
      Dir := ExcludeTrailingPathDelimiter(ExtractFileDir(Dir));
      if Dir = '' then
        Break;
    end;
    if (FIconDir = '-') and DirectoryExists(GetCurrentDir + '\assets\icons\ui') then
      FIconDir := GetCurrentDir + '\assets\icons\ui';
  end;
  if (FIconDir = '') or (FIconDir = '-') then
    Exit;
  if WhiteVariant then
    Suffix := '_w.png'
  else if FPal.Light then
    Suffix := '_d.png'
  else
    Suffix := '_l.png';
  Result := FIconDir + '\' + LowerCase(Trim(Name)) + Suffix;
end;

function TZShellUI.KindGlyph(const KindCode: string): string;
begin
  if KindCode = 'demo' then Result := 'demos'
  else if KindCode = 'repo' then Result := 'repos'
  else if KindCode = 'model' then Result := 'models'
  else if KindCode = 'knowledge' then Result := 'knowledge'
  else if KindCode = 'project' then Result := 'projects'
  else if KindCode = 'update' then Result := 'updates'
  else Result := 'grid';
end;

procedure TZShellUI.KindGradient(const KindCode: string; out C1, C2: TZColor);
begin
  if FPal.Light then
  begin
    if KindCode = 'demo' then
    begin
      C1 := ZRGB($4F, $46, $E5); C2 := ZRGB($7C, $3A, $ED);
    end
    else if KindCode = 'repo' then
    begin
      C1 := ZRGB($02, $84, $C7); C2 := ZRGB($06, $B6, $D4);
    end
    else if KindCode = 'model' then
    begin
      C1 := ZRGB($7C, $3A, $ED); C2 := ZRGB($DB, $27, $77);
    end
    else if KindCode = 'knowledge' then
    begin
      C1 := ZRGB($D9, $77, $06); C2 := ZRGB($F5, $9E, $0B);
    end
    else if KindCode = 'project' then
    begin
      C1 := ZRGB($0D, $94, $88); C2 := ZRGB($16, $A3, $4A);
    end
    else if KindCode = 'update' then
    begin
      C1 := ZRGB($25, $63, $EB); C2 := ZRGB($38, $BD, $F8);
    end
    else
    begin
      C1 := ZRGB($47, $55, $69); C2 := ZRGB($64, $74, $8B);
    end;
  end
  else
  begin
    if KindCode = 'demo' then
    begin
      C1 := ZRGB($81, $8C, $F8); C2 := ZRGB($C0, $84, $FC);
    end
    else if KindCode = 'repo' then
    begin
      C1 := ZRGB($38, $BD, $F8); C2 := ZRGB($2D, $D4, $BF);
    end
    else if KindCode = 'model' then
    begin
      C1 := ZRGB($C0, $84, $FC); C2 := ZRGB($F4, $72, $B6);
    end
    else if KindCode = 'knowledge' then
    begin
      C1 := ZRGB($FB, $BF, $24); C2 := ZRGB($FB, $92, $3C);
    end
    else if KindCode = 'project' then
    begin
      C1 := ZRGB($2D, $D4, $BF); C2 := ZRGB($4A, $DE, $80);
    end
    else if KindCode = 'update' then
    begin
      C1 := ZRGB($60, $A5, $FA); C2 := ZRGB($38, $BD, $F8);
    end
    else
    begin
      C1 := ZRGB($94, $A3, $B8); C2 := ZRGB($64, $74, $8B);
    end;
  end;
end;

procedure TZShellUI.DrawGlyph(const Name: string; X, Y, Size: Integer; WhiteVariant: Boolean);
var
  P: string;
begin
  P := IconPath(Name, WhiteVariant);
  if P <> '' then
    FSurface.DrawImage(P, X, Y, Size, Size, 0);
end;

procedure TZShellUI.DrawKindTile(X, Y, Size: Integer; const KindCode: string; Hovered: Boolean);
var
  C1, C2: TZColor;
  IconSize: Integer;
begin
  KindGradient(KindCode, C1, C2);
  if Hovered then
  begin
    FSurface.FillRoundRect(X - 1, Y - 1, Size + 2, Size + 2, Size div 3 + 2, ZAlpha(FPal.Glow, 70));
    FSurface.FillRoundRectGradient(X, Y, Size, Size, Size div 3,
      ZMix(C1, ZRGB($FF, $FF, $FF), 0.10), ZMix(C2, ZRGB($FF, $FF, $FF), 0.10));
  end
  else
    FSurface.FillRoundRectGradient(X, Y, Size, Size, Size div 3, C1, C2);
  IconSize := Round(Size * 0.55);
  DrawGlyph(KindGlyph(KindCode), X + (Size - IconSize) div 2,
    Y + (Size - IconSize) div 2, IconSize, True);
end;

procedure TZShellUI.DrawIconButton(const Id: string; X, Y, Size: Integer; const Glyph: string;
  Hovered, Active: Boolean; Data: Integer; S: string);
var
  Bg, Fg: TZColor;
  GS: Integer;
begin
  if Active then
  begin
    Bg := FPal.AccentSoft;
    Fg := FPal.Accent;
  end
  else if Hovered then
  begin
    Bg := FPal.Hover;
    Fg := FPal.Text;
  end
  else
  begin
    Bg := FPal.TopBar;
    Fg := FPal.Muted;
  end;
  FSurface.FillRoundRect(X, Y, Size, Size, 10, Bg);
  if Active then
    FSurface.StrokeRoundRect(X + 0.5, Y + 0.5, Size - 1, Size - 1, 10, ZAlpha(FPal.Accent, 90), 1);
  GS := Round(Size * 0.46);
  DrawGlyph(Glyph, X + (Size - GS) div 2, Y + (Size - GS) div 2, GS, False);
  AddRegion(Id, X, Y, Size, Size, Data, S, True, True);
end;

function TZShellUI.PillWidth(const Caption: string; SizePx: Single): Integer;
begin
  Result := Round(FSurface.TextWidth(Caption, SizePx, True)) + 18;
  if Result < 30 then
    Result := 30;
end;

procedure TZShellUI.DrawPill(X, Y: Integer; const Caption: string; Bg, Fg: TZColor; SizePx: Single);
var
  W: Integer;
  H: Single;
begin
  W := PillWidth(Caption, SizePx);
  H := SizePx + 9;
  FSurface.FillRoundRect(X, Y, W, H, H / 2, Bg);
  FSurface.Text(Caption, X, Y + (H - SizePx * 1.32) / 2, W, SizePx, Fg, True, zaCenter, False);
end;

procedure TZShellUI.DrawSpinner(CX, CY, R: Single; Color: TZColor);
var
  A: Single;
begin
  FSurface.StrokeCircle(CX, CY, R, ZAlpha(Color, 48), 2.6);
  if FAnimations then
    A := TickPhase(1500) * 360
  else
    A := 40;
  FSurface.Arc(CX, CY, R, A, 110, Color, 2.8);
  FSurface.Arc(CX, CY, R, A + 180, 55, ZAlpha(Color, 170), 2.4);
end;

function TZShellUI.BtnW(const Caption, Glyph: string; SizePx: Single; Bold: Boolean): Integer;
begin
  Result := Round(FSurface.TextWidth(Caption, SizePx, Bold)) + 30;
  if Glyph <> '' then
    Inc(Result, 19 + 6);
  if Result < 76 then
    Result := 76;
end;

function TZShellUI.Button(const Caption, Id: string; X, Y, W, H: Integer; Style: Integer;
  Enabled: Boolean; Data: Integer; S: string; const Glyph: string): Integer;
var
  Hov, Prs: Boolean;
  Bg, Fg, Bd, ShadowC: TZColor;
  Rad, IconSz, TxtW, TotalW: Single;
  TX, IX, TY, IY: Single;
  IconFile: string;
  WhiteIcon: Boolean;
  HasBorder: Boolean;
begin
  Hov := Enabled and Hover(Id, Data, S);
  Prs := Enabled and Pressed(Id, Data, S);
  Rad := 10;
  if H > 40 then
    Rad := 11;
  HasBorder := True;
  WhiteIcon := False;
  if Style = 1 then
  begin
    HasBorder := False;
    if not Enabled then
    begin
      Bg := FPal.Surface3;
      Fg := FPal.Muted;
      Bd := FPal.Surface3;
      WhiteIcon := False;
    end
    else
    begin
      if Prs then
        Bg := FPal.AccentHover
      else if Hov then
        Bg := FPal.AccentHover
      else
        Bg := FPal.Accent;
      if FPal.Light then
      begin
        Fg := ZRGB($FF, $FF, $FF);
        WhiteIcon := True;
      end
      else
        Fg := ZRGB($0B, $11, $20);
      Bd := Bg;
    end;
    FSurface.FillRoundRect(X, Y + 1, W, H, Rad, ZAlpha(FPal.Accent, 34));
    FSurface.FillRoundRect(X, Y, W, H, Rad, Bg);
  end
  else if Style = 2 then
  begin
    HasBorder := False;
    if Prs then
      Bg := FPal.Pressed
    else if Hov then
      Bg := FPal.Hover
    else
      Bg := FPal.TopBar;
    FSurface.FillRoundRect(X, Y, W, H, Rad, Bg);
    if not Enabled then
      Fg := FPal.Muted
    else if Hov then
      Fg := FPal.Text
    else
      Fg := FPal.Text2;
    Bd := Bg;
  end
  else if Style = 3 then
  begin
    if not Enabled then
    begin
      Bg := FPal.Surface2;
      Bd := FPal.BorderSoft;
      Fg := FPal.Muted;
    end
    else
    begin
      Bg := FPal.DangerSoft;
      if Hov then
        Bg := ZMix(FPal.DangerSoft, FPal.Danger, 0.10);
      Bd := ZAlpha(FPal.Danger, 170);
      Fg := FPal.Danger;
    end;
    FSurface.FillRoundRect(X, Y, W, H, Rad, Bg);
    FSurface.StrokeRoundRect(X + 0.5, Y + 0.5, W - 1, H - 1, Rad, Bd, 1);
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
      begin
        Bg := FPal.AccentSoft;
        Bd := FPal.Accent;
      end
      else if Hov then
      begin
        Bg := FPal.AccentSoft;
        Bd := ZAlpha(FPal.Accent, 150);
      end
      else
      begin
        Bg := FPal.Surface;
        Bd := FPal.Border;
      end;
      Fg := FPal.Text;
    end;
    FSurface.FillRoundRect(X, Y, W, H, Rad, Bg);
    FSurface.StrokeRoundRect(X + 0.5, Y + 0.5, W - 1, H - 1, Rad, Bd, 1);
  end;

  IconFile := '';
  if Glyph <> '' then
    IconFile := IconPath(Glyph, WhiteIcon and Enabled);
  IconSz := 17;
  if H >= 38 then
    IconSz := 18;
  TxtW := 0;
  if Caption <> '' then
    TxtW := FSurface.TextWidth(Caption, 12.5, Style = 1);
  TotalW := TxtW;
  if IconFile <> '' then
  begin
    if Caption <> '' then
      TotalW := TotalW + IconSz + 6
    else
      TotalW := IconSz;
  end;
  IX := X + (W - TotalW) / 2;
  TX := IX;
  if IconFile <> '' then
  begin
    IY := Y + (H - IconSz) / 2;
    FSurface.DrawImage(IconFile, Round(IX), Round(IY), IconSz, IconSz, 0);
    TX := IX + IconSz + 6;
  end;
  if Caption <> '' then
  begin
    TY := Y + (H - 12.5 * 1.32) / 2;
    FSurface.Text(Caption, TX, TY, TxtW + 4, 12.5, Fg, Style = 1, zaLeft, False);
  end;
  if Enabled then
    AddRegion(Id, X, Y, W, H, Data, S, True, True);
  Result := W;
end;procedure TZShellUI.DrawTopBar;
var
  X, Y, TickerX, TickerW, Tx, SearchW, SearchX, ContactsW: Integer;
  TickerText, Badge: string;
  I: Integer;
  ScrollOffset, TextW, DotA: Single;
  Comm: TZCommunity;
  UnreadN: Integer;
begin
  FSurface.FillRect(0, 0, FWidth, FTopH, FPal.TopBar);
  FSurface.Line(0, FTopH - 0.5, FWidth, FTopH - 0.5, FPal.Border, 1);
  { 2px flux accent line at the very top }
  FSurface.FillRoundRectGradient(0, 0, FWidth, 2, 0, FPal.Accent, FPal.Accent2, False);
  { subtle decorative rings behind the right controls }
  FSurface.StrokeCircle(FWidth - 70, 2, 54, ZAlpha(FPal.Accent, 20), 1.2);
  FSurface.StrokeCircle(FWidth - 12, 58, 34, ZAlpha(FPal.Accent2, 22), 1.2);

  { Brand tile }
  FSurface.FillRoundRectGradient(16, 12, 40, 40, 12, FPal.Accent, FPal.Violet);
  FSurface.FillRoundRectGradient(22, 18, 28, 28, 8, ZAlpha(ZRGB($FF, $FF, $FF), 40), ZAlpha(ZRGB($FF, $FF, $FF), 0));
  FSurface.Text('Z', 16, 21, 40, 18, ZRGB($FF, $FF, $FF), True, zaCenter, False);

  { Page title and subtitle }
  X := FSideW + 16;
  FSurface.Text('Z-Studio', X, 12, 280, 20.5, FPal.Text, True, zaLeft, False);
  FSurface.Text('Z 系开源资料库与运行工作台  ·  v' + FModel^.Version, X, 39, 300, 11, FPal.Muted, False, zaLeft, False);

  { Right controls }
  X := FWidth - 16;
  { Menu }
  X := X - 38;
  DrawIconButton('menu', X, 13, 38, 'grid', Hover('menu', 0, ''), False);
  { Theme }
  X := X - 6 - 38;
  DrawIconButton('theme', X, 13, 38, 'theme', Hover('theme', 0, ''), False);
  { Refresh }
  X := X - 6 - 38;
  DrawIconButton('refresh', X, 13, 38, 'refresh', Hover('refresh', 0, ''), False);
  { Contacts with unread badge }
  Comm := FModel^.Community;
  UnreadN := 0;
  if Comm <> nil then
    UnreadN := Comm.Unread + Comm.FriendRequests;
  ContactsW := BtnW('联系人', 'contacts', 12.5, True);
  if ContactsW < 98 then ContactsW := 98;
  X := X - 10 - ContactsW;
  Button('联系人', 'comm.open', X, 13, ContactsW, 38, 0, True, 0, '', 'contacts');
  if UnreadN > 0 then
  begin
    if UnreadN > 99 then Badge := '99+' else Badge := IntToStr(UnreadN);
    FSurface.FillRoundRect(X + ContactsW - 16, 8, PillWidth(Badge, 9) + 4, 16, 8, FPal.Danger);
    FSurface.Text(Badge, X + ContactsW - 16, 10, PillWidth(Badge, 9) + 4, 9,
      ZRGB($FF, $FF, $FF), True, zaCenter, False);
  end;

  { Search capsule }
  if FWidth >= 1280 then SearchW := 320
  else if FWidth >= 1100 then SearchW := 250
  else SearchW := 210;
  SearchX := X - 12 - SearchW;
  if SearchX < 430 then
  begin
    SearchX := 430;
    SearchW := Max(160, X - 12 - SearchX);
  end;
  FSurface.FillRoundRect(SearchX, 14, SearchW, 36, 18, FPal.Surface2);
  if FActiveInput = 'search' then
    FSurface.StrokeRoundRect(SearchX + 0.5, 14.5, SearchW - 1, 35, 18, FPal.Accent, 1.4)
  else
    FSurface.StrokeRoundRect(SearchX + 0.5, 14.5, SearchW - 1, 35, 18, FPal.BorderSoft, 1);
  DrawGlyph('search', SearchX + 13, 24, 16, False);
  if Trim(FModel^.SearchText) <> '' then
    FSurface.Text(FModel^.SearchText, SearchX + 37, 23, SearchW - 70, 12.5, FPal.Text, False, zaLeft, True)
  else
    FSurface.Text('搜索资料、项目或分类  Ctrl+K', SearchX + 37, 23, SearchW - 48, 12,
      FPal.Muted, False, zaLeft, True);
  if Trim(FModel^.SearchText) <> '' then
    DrawIconButton('search.clear', SearchX + SearchW - 30, 19, 26, 'close',
      Hover('search.clear', 0, ''), False);
  FSearchRect := ZR(SearchX, 14, SearchX + SearchW, 50);
  AddRegion('focus.search', SearchX, 14, SearchW, 36, 0, '', True, True);
  SetInputRect('search', SearchX + 36, 21, SearchW - 68, 22);

  { Dynamic ticker between title and search }
  TickerX := 380;
  TickerW := SearchX - TickerX - 14;
  if TickerW >= 150 then
  begin
    FSurface.FillRoundRect(TickerX, 17, TickerW, 30, 15, FPal.Surface2);
    DotA := 255;
    if FAnimations then
      DotA := 150 + 105 * (0.5 + 0.5 * Cos(TickPhase(1700) * 2 * Pi));
    FSurface.FillCircle(TickerX + 15, 32, 3.6, ZAlpha(FPal.Success, Round(DotA)));
    if FAnimations then
      FSurface.StrokeCircle(TickerX + 15, 32, 4.5 + 3 * TickPhase(1700),
        ZAlpha(FPal.Success, Round(70 * (1 - TickPhase(1700)))), 1.2);
    FSurface.Text('动态', TickerX + 25, 24.5, 30, 10.5, FPal.Accent, True, zaLeft, False);
    FSurface.Line(TickerX + 55, 24, TickerX + 55, 40, FPal.Border, 1);
    TickerText := '';
    if (FModel <> nil) and (Length(FModel^.Ticker) > 0) then
    begin
      TickerText := FModel^.Ticker[0];
      for I := 1 to High(FModel^.Ticker) do
        TickerText := TickerText + '     ·     ' + FModel^.Ticker[I];
    end;
    if TickerText = '' then
      TickerText := 'Z-Studio 已连接 zpascal.net · 资料来自官方运营数据';
    FSurface.PushClipRect(TickerX + 63, 17, TickerW - 72, 30);
    TextW := FSurface.TextWidth(TickerText, 11.5, False);
    if FAnimations and (TextW > TickerW - 80) then
    begin
      ScrollOffset := Frac((AnimNow / 1000.0) * 38 / (TextW + 80)) * (TextW + 80);
      Tx := TickerX + 63 - Round(ScrollOffset);
      FSurface.Text(TickerText, Tx, 25, TextW + 40, 11.5, FPal.Text2, False, zaLeft, False);
    end
    else
      FSurface.Text(TickerText, TickerX + 63, 25, TickerW - 74, 11.5, FPal.Text2, False, zaLeft, True);
    FSurface.ResetClip;
    AddRegion('comm.feed', TickerX, 17, TickerW, 30, 0, '', True, True);
  end;
end;procedure TZShellUI.DrawSidebar;
var
  X, W, I, ItemH, ItemY, IconSize, IconX, Y, LabsY: Integer;
  Active, Hov: Boolean;
  Comm: TZCommunity;
  UnreadN, BadgeW: Integer;
  Counts: array[0..4] of string;
  Codes: array[0..4] of string;
  Icons: array[0..4] of string;
  Labels: array[0..4] of string;
  Short: string;
  Code: string;
begin
  FSurface.FillRect(0, FTopH, FSideW, FHeight - FTopH - FStatusH, FPal.RailBg);
  FSurface.Line(FSideW - 0.5, FTopH, FSideW - 0.5, FHeight - FStatusH, FPal.Border, 1);

  W := FSideW - 16;
  X := 8;
  Y := FTopH + 10;
  FSurface.Text('资料库', 0, Y, FSideW, 9.5, FPal.Muted, True, zaCenter, False);
  Inc(Y, 20);

  { Keep all library + tool items inside the available rail height. }
  ItemH := 46;
  if FHeight - FTopH - FStatusH < 760 then
    ItemH := 42;
  IconSize := 28;
  IconX := (FSideW - IconSize) div 2;

  for I := 0 to High(FModel^.Kinds) do
  begin
    ItemY := Y + I * ItemH;
    Code := FModel^.Kinds[I].Code;
    Active := Code = FModel^.ActiveKind;
    Hov := Hover('nav', I, Code);
    if Active then
      FSurface.FillRoundRect(6, ItemY + 2, FSideW - 12, ItemH - 4, 13, FPal.AccentSoft)
    else if Hov then
      FSurface.FillRoundRect(6, ItemY + 2, FSideW - 12, ItemH - 4, 13, FPal.Hover);
    if Active then
    begin
      FSurface.FillRoundRect(0, ItemY + ItemH / 2 - 11, 3, 22, 1.5, FPal.Accent);
      FSurface.FillCircle(3, ItemY + ItemH / 2, 2, FPal.Accent);
    end;
    if Active or Hov then
      DrawKindTile(IconX, ItemY + 4, IconSize, Code, Hov and not Active)
    else
    begin
      FSurface.FillRoundRect(IconX, ItemY + 4, IconSize, IconSize, 9, FPal.Surface2);
      DrawGlyph(KindGlyph(Code), IconX + 6, ItemY + 10, IconSize - 12, False);
    end;
    Short := FModel^.Kinds[I].Caption;
    if KindGlyph(Code) = 'demos' then Short := '演示'
    else if KindGlyph(Code) = 'repos' then Short := '仓库'
    else if KindGlyph(Code) = 'models' then Short := '模型'
    else if KindGlyph(Code) = 'knowledge' then Short := '知识'
    else if KindGlyph(Code) = 'projects' then Short := '项目'
    else if KindGlyph(Code) = 'updates' then Short := '动态';
    LabsY := ItemY + IconSize + 6;
    FSurface.Text(Short, 0, LabsY, FSideW, 9.5,
      FPal.Accent, Active, zaCenter, True);
    LabsY := 0;
    AddRegion('nav', 6, ItemY + 2, FSideW - 12, ItemH - 4, I, Code, True, True);
  end;

  Inc(Y, Length(FModel^.Kinds) * ItemH + 6);
  FSurface.Line(12, Y, FSideW - 12, Y, FPal.BorderSoft, 1);
  Inc(Y, 5);
  FSurface.Text('工作台', 0, Y, FSideW, 9.5, FPal.Muted, True, zaCenter, False);
  Inc(Y, 18);

  Labels[0] := '依赖'; Codes[0] := 'deps'; Icons[0] := 'deps'; Counts[0] := '';
  Labels[1] := '接入'; Codes[1] := 'wizard'; Icons[1] := 'wizard'; Counts[1] := '';
  Labels[2] := 'AI / MCP'; Codes[2] := 'ai'; Icons[2] := 'ai'; Counts[2] := '';
  Labels[3] := '联系人'; Codes[3] := 'community'; Icons[3] := 'contacts'; Counts[3] := '';
  Labels[4] := '设置'; Codes[4] := 'settings'; Icons[4] := 'settings'; Counts[4] := '';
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
    ItemY := Y + I * ItemH;
    Hov := Hover('tool', I, Codes[I]);
    Active := (Comm <> nil) and (Codes[I] = 'community') and Comm.Open;
    if Active then
      FSurface.FillRoundRect(6, ItemY + 2, FSideW - 12, ItemH - 4, 13, FPal.AccentSoft)
    else if Hov then
      FSurface.FillRoundRect(6, ItemY + 2, FSideW - 12, ItemH - 4, 13, FPal.Hover);
    if Active then
      FSurface.FillRoundRect(0, ItemY + ItemH / 2 - 11, 3, 22, 1.5, FPal.Accent);
    if Active then
    begin
      FSurface.FillRoundRectGradient(IconX, ItemY + 4, IconSize, IconSize, 9, FPal.Accent, FPal.Violet);
      DrawGlyph(Icons[I], IconX + 6, ItemY + 10, IconSize - 12, True);
    end
    else if Hov then
    begin
      FSurface.FillRoundRect(IconX, ItemY + 4, IconSize, IconSize, 9, FPal.AccentSoft);
      DrawGlyph(Icons[I], IconX + 6, ItemY + 10, IconSize - 12, False);
    end
    else
    begin
      FSurface.FillRoundRect(IconX, ItemY + 4, IconSize, IconSize, 9, FPal.Surface2);
      DrawGlyph(Icons[I], IconX + 6, ItemY + 10, IconSize - 12, False);
    end;
    FSurface.Text(Labels[I], 0, ItemY + IconSize + 6, FSideW, 9,
      FPal.Accent, Active, zaCenter, True);
    if Counts[I] <> '' then
    begin
      BadgeW := 16;
      if Length(Counts[I]) > 1 then BadgeW := 22;
      FSurface.FillRoundRect(IconX + IconSize - 8, ItemY + 1, BadgeW, 14, 7, FPal.Danger);
      FSurface.Text(Counts[I], IconX + IconSize - 8, ItemY + 2.5, BadgeW, 8.5,
        ZRGB($FF, $FF, $FF), True, zaCenter, False);
    end;
    AddRegion('tool', 6, ItemY + 2, FSideW - 12, ItemH - 4, I, Codes[I], True, True);
  end;

  { Bottom source card (omitted on short screens). }
  Inc(Y, 5 * ItemH + 6);
  if Y + 56 <= FHeight - FStatusH - 8 then
  begin
    FSurface.FillRoundRect(8, Y, FSideW - 16, 54, 12, FPal.Surface);
    FSurface.StrokeRoundRect(8.5, Y + 0.5, FSideW - 17, 53, 12, FPal.Border, 1);
    FSurface.FillCircle(FSideW / 2, Y + 13, 5, ZAlpha(FPal.Success, 50));
    FSurface.FillCircle(FSideW / 2, Y + 13, 3, FPal.Success);
    FSurface.Text('下载源', 8, Y + 22, FSideW - 16, 8.5, FPal.Muted, False, zaCenter, False);
    FSurface.Text(FModel^.SourceName, 10, Y + 35, FSideW - 20, 8.5,
      FPal.Text2, True, zaCenter, True);
    AddRegion('site', 8, Y, FSideW - 16, 54, 0, '', True, True);
  end;
end;

procedure TZShellUI.DrawMainHeader;
begin
  { 2.15: page title, ticker and search live in the unified top command bar. }
end;procedure TZShellUI.DrawListCard;
var
  RowClip: TRect;
  X, Y, W, H, HeadH, SortH, RowY, RowH, FirstVis, VisCount, I, TextMax, RightX: Integer;
  MaxScroll, ThumbH, ThumbY: Single;
  Row: TZShellRow;
  Selected, Hov, Prs: Boolean;
  Caption, ListTitle: string;
  PW, SegW, BtnX, TxtW: Integer;
  SortIdx, Seg: Integer;
begin
  X := FListX;
  Y := FListY;
  W := FListW;
  H := FListH;
  FSurface.FillRoundRect(X, Y + 1, W, H, 16, ZAlpha(FPal.Shadow, 16));
  FSurface.FillRoundRect(X, Y, W, H, 16, FPal.Surface);
  FSurface.StrokeRoundRect(X + 0.5, Y + 0.5, W - 1, H - 1, 16, FPal.Border, 1);

  HeadH := 46;
  SortH := 38;
  if FModel^.ActiveKind = '' then
    ListTitle := '全部资料'
  else
  begin
    ListTitle := '资料';
    for I := 0 to High(FModel^.Kinds) do
      if FModel^.Kinds[I].Code = FModel^.ActiveKind then
        ListTitle := FModel^.Kinds[I].Caption;
  end;
  if ListTitle = '' then ListTitle := '全部资料';
  FSurface.Text(ListTitle, X + 16, Y + 13, W - 160, 13.5, FPal.Text, True, zaLeft, False);
  PW := PillWidth(IntToStr(FModel^.ResultCount), 10);
  FSurface.FillRoundRect(X + 16 + Round(FSurface.TextWidth(ListTitle, 13.5, True)) + 8, Y + 12, PW, 20, 10, FPal.AccentSoft);
  FSurface.Text(IntToStr(FModel^.ResultCount), X + 16 + Round(FSurface.TextWidth(ListTitle, 13.5, True)) + 8, Y + 15, PW, 10, FPal.Accent, True, zaCenter, False);
  if FModel^.SearchText <> '' then
    FSurface.Text('搜索 “' + FModel^.SearchText + '”', X + W - 180, Y + 16, 164, 10.5, FPal.Muted, False, zaRight, True)
  else
    FSurface.Text('双击运行 · ↑↓ 浏览', X + W - 170, Y + 16, 154, 10, FPal.Muted, False, zaRight, False);
  FSurface.Line(X + 1, Y + HeadH - 0.5, X + W - 1, Y + HeadH - 0.5, FPal.BorderSoft, 1);

  { Segmented sort control: 名称 / 类型 / 更新 }
  SegW := 58;
  BtnX := X + 12;
  FSurface.FillRoundRect(BtnX, Y + HeadH + 6, SegW * 3 + 4, 26, 9, FPal.Surface2);
  SortIdx := FModel^.SortColumn;
  for Seg := 0 to 2 do
  begin
    if Seg = SortIdx then
    begin
      FSurface.FillRoundRect(BtnX + 2 + Seg * SegW, Y + HeadH + 8, SegW, 22, 7, FPal.Surface);
      FSurface.StrokeRoundRect(BtnX + 2.5 + Seg * SegW, Y + HeadH + 8.5, SegW - 1, 21, 7, FPal.Border, 1);
    end;
    if Seg = 0 then Caption := '名称'
    else if Seg = 1 then Caption := '类型'
    else Caption := '更新';
    FSurface.Text(Caption, BtnX + 2 + Seg * SegW, Y + HeadH + 12, SegW, 10.5,
      FPal.Accent, Seg = SortIdx, zaCenter, False);
    AddRegion('sort', BtnX + 2 + Seg * SegW, Y + HeadH + 8, SegW, 22, Seg, '', True, True);
  end;
  FSurface.Text('按当前筛选排序', X + W - 130, Y + HeadH + 13, 118, 10, FPal.Muted, False, zaRight, False);
  FSurface.Line(X + 1, Y + HeadH + SortH - 0.5, X + W - 1, Y + HeadH + SortH - 0.5, FPal.BorderSoft, 1);

  RowClip := ZR(X + 1, Y + HeadH + SortH, W - 2, H - HeadH - SortH - 6);
  RowH := 62;
  MaxScroll := Length(FModel^.Rows) * RowH - RowClip.Bottom + RowClip.Top;
  if MaxScroll < 0 then
    MaxScroll := 0;
  FListScroll := ClampF(FListScroll, 0, MaxScroll);

  FSurface.PushClipRect(RowClip.Left, RowClip.Top, RowClip.Right - RowClip.Left, RowClip.Bottom - RowClip.Top);
  FirstVis := Max(0, Floor(FListScroll / RowH));
  VisCount := Ceil((RowClip.Bottom - RowClip.Top) / RowH) + 1;
  for I := 0 to Length(FModel^.Rows) - 1 do
  begin
    if I < FirstVis then Continue;
    if I >= FirstVis + VisCount then Break;
    Row := FModel^.Rows[I];
    RowY := RowClip.Top + Round(I * RowH - FListScroll);
    Selected := Row.ListIndex = FModel^.SelectedListIndex;
    Hov := Hover('row', Row.ListIndex);
    Prs := Pressed('row', Row.ListIndex);
    if Selected then
    begin
      FSurface.FillRoundRect(X + 7, RowY + 3, W - 14, RowH - 6, 11, FPal.Selection);
      FSurface.FillRoundRect(X + 7, RowY + 15, 3, RowH - 30, 2, FPal.Accent);
      FSurface.StrokeRoundRect(X + 7.5, RowY + 3.5, W - 15, RowH - 7, 11, FPal.Border, 1);
    end
    else if Prs then
      FSurface.FillRoundRect(X + 7, RowY + 3, W - 14, RowH - 6, 11, FPal.Pressed)
    else if Hov then
      FSurface.FillRoundRect(X + 7, RowY + 3, W - 14, RowH - 6, 11, FPal.Hover);

    DrawKindTile(X + 14, RowY + 14, 34, Row.KindCode, Hov);
    if Row.Ready then
    begin
      FSurface.FillCircle(X + 46, RowY + 46, 4.2, FPal.Surface);
      FSurface.FillCircle(X + 46, RowY + 46, 3, FPal.Success);
    end;

    RightX := X + W - 124;
    TextMax := RightX - (X + 58) - 8;
    if TextMax < 80 then TextMax := 80;
    FSurface.Text(Row.Title, X + 58, RowY + 10, TextMax, 13, FPal.Text, True, zaLeft, True);
    FSurface.Text(Row.Subtitle, X + 58, RowY + 30, TextMax, 10.5, FPal.Muted, False, zaLeft, True);

    { Kind pill and updated time on the right }
    Caption := Row.KindLabel;
    if Caption <> '' then
      FSurface.Text(Caption, RightX - 16, RowY + 12, 48, 10, FPal.Muted, False, zaRight, True);
    FSurface.Text(Row.ShortWhen, X + W - 82, RowY + 12, 66, 10, FPal.Muted, False, zaRight, True);
    if Row.KindCode = 'demo' then
    begin
      if Row.Ready then
        FSurface.Text('● 已就绪', X + W - 84, RowY + 34, 72, 10, FPal.Success, True, zaRight, False)
      else
        FSurface.Text('可下载', X + W - 84, RowY + 34, 72, 10, FPal.Muted, False, zaRight, False);
    end;
    AddRegion('row', X, RowY, W, RowH, Row.ListIndex, '', True, True);
  end;
  FSurface.ResetClip;

  if Length(FModel^.Rows) = 0 then
  begin
    FSurface.FillRoundRectGradient(X + W div 2 - 28, RowClip.Top + 46, 56, 56, 17, FPal.Surface3, FPal.Surface2);
    DrawGlyph('search', X + W div 2 - 12, RowClip.Top + 62, 24, False);
    FSurface.Text('没有符合条件的资料', X + 20, RowClip.Top + 116, W - 40, 14, FPal.Text2, True, zaCenter, False);
    FSurface.Text('试试清空搜索词或切换左侧资料分类', X + 20, RowClip.Top + 142, W - 40, 11, FPal.Muted, False, zaCenter, False);
    if FModel^.SearchText <> '' then
    begin
      TxtW := BtnW('清空搜索', 'close', 12.5, False);
      Button('清空搜索', 'search.clear', X + (W - TxtW) div 2, RowClip.Top + 170, TxtW, 34, 0, True, 0, '', 'close');
    end;
  end;

  if MaxScroll > 0 then
  begin
    ThumbH := (RowClip.Bottom - RowClip.Top) * (RowClip.Bottom - RowClip.Top) / (Length(FModel^.Rows) * RowH);
    if ThumbH < 34 then ThumbH := 34;
    ThumbY := RowClip.Top + (FListScroll / MaxScroll) * ((RowClip.Bottom - RowClip.Top) - ThumbH);
    FSurface.FillRoundRect(X + W - 9, RowClip.Top + 4, 5, RowClip.Bottom - RowClip.Top - 8, 2.5, ZAlpha(FPal.Border, 90));
    FSurface.FillRoundRect(X + W - 9, ThumbY, 5, ThumbH, 2.5, FPal.Muted);
  end;
end;procedure TZShellUI.WrapTo(const S: string; MaxW, SizePx: Single; Bold: Boolean; out OutLines: TStringArray);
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
  I, K, Y, TextY, X: Integer;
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
        FSurface.FillRoundRect(X, Y, W, Round(B.H) - 4, 10, FPal.Surface2);
        FSurface.StrokeRoundRect(X + 0.5, Y + 0.5, W - 1, Round(B.H) - 5, 10, FPal.BorderSoft, 1);
        FSurface.Text(B.LabelText, X + 13, Y + 11, 86, 10.5, FPal.Muted, True, zaLeft, True);
        TextY := Y + 8;
        for K := 0 to High(B.Lines) do
        begin
          FSurface.Text(B.Lines[K], X + 100, TextY, W - 112, 11.5, FPal.Text2, False, zaLeft, False);
          Inc(TextY, 19);
        end;
      end
      else if B.Kind = 2 then
      begin
        FSurface.FillRoundRect(X + 1, Y + 8, 5, 5, 2.5, FPal.Accent);
        TextY := Y + 2;
        for K := 0 to High(B.Lines) do
        begin
          FSurface.Text(B.Lines[K], X + 18, TextY, W - 18, 12, FPal.Text2, False, zaLeft, False);
          Inc(TextY, 20);
        end;
      end
      else
      begin
        TextY := Y + 2;
        for K := 0 to High(B.Lines) do
        begin
          FSurface.Text(B.Lines[K], X, TextY, W, 12, FPal.Text2, False, zaLeft, False);
          Inc(TextY, 20);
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
  StatusBg, StatusFg, ToneBg, ToneFg, NoticeFg: TZColor;
  BodyTop, BodyBottom: Single;
  GalleryMax: Integer;
  FileName: string;
  Hov: Boolean;
  NoticeRect: TRect;
  BX, BW, NoticeMaxW, BtnTotal, HeroH, Bw3, Bw2, Bw1, Bw0, PW, TX: Integer;
  C, PGlyph: string;
  PWidth: Single;
begin
  X := FDetailX;
  Y := FDetailY;
  W := FDetailW;
  H := FDetailH;
  FSurface.FillRoundRect(X, Y + 1, W, H, 16, ZAlpha(FPal.Shadow, 16));
  FSurface.FillRoundRect(X, Y, W, H, 16, FPal.Surface);
  FSurface.StrokeRoundRect(X + 0.5, Y + 0.5, W - 1, H - 1, 16, FPal.Border, 1);
  D := FModel^.Detail;

  if not D.HasItem then
  begin
    GX := X + W div 2;
    GY := Y + H div 2 - 62;
    FSurface.FillRoundRect(GX - 46 + 2, GY - 26 + 3, 92, 62, 14, ZAlpha(FPal.Shadow, 20));
    FSurface.FillRoundRect(GX - 46, GY - 26, 92, 62, 14, FPal.Surface2);
    FSurface.StrokeRoundRect(GX - 45.5, GY - 25.5, 91, 61, 14, FPal.Border, 1);
    FSurface.FillRoundRectGradient(GX - 30, GY - 46, 56, 56, 16, FPal.Accent, FPal.Violet);
    DrawGlyph('grid', GX - 18, GY - 34, 32, True);
    FSurface.Text('选择一个资料开始', GX - 180, GY + 44, 360, 16.5, FPal.Text, True, zaCenter, False);
    FSurface.Text('可浏览预览图、依赖说明，并直接运行或打开下载入口', GX - 230, GY + 74, 460, 11.5, FPal.Muted, False, zaCenter, True);
    Exit;
  end;

  Pad := 20;
  HeroH := 112;
  KindGradient(D.KindCode, ToneBg, ToneFg);
  { Hero panel }
  FSurface.FillRoundRectGradient(X + 1, Y + 1, W - 2, HeroH, 15, FPal.HeroBg, FPal.Surface, False);
  FSurface.StrokeCircle(X + W - 36, Y + 8, 58, ZAlpha(FPal.Accent, 18), 1.4);
  FSurface.StrokeCircle(X + W - 12, Y + 74, 30, ZAlpha(FPal.Accent2, 22), 1.2);
  DrawKindTile(X + Pad, Y + 20, 54, D.KindCode, False);

  { Kind pill + status pill }
  FSurface.FillRoundRect(X + Pad + 68, Y + 14, PillWidth(D.KindLabel, 10), 19, 9.5, FPal.AccentSoft);
  FSurface.Text(D.KindLabel, X + Pad + 68, Y + 17, PillWidth(D.KindLabel, 10), 10, FPal.Accent, True, zaCenter, False);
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
    DrawPill(X + W - Pad - PillWidth(C, 10), Y + 14, C, StatusBg, StatusFg, 10);
  end;

  HeroH := 112;
  FSurface.Text(D.Title, X + Pad + 68, Y + 38, W - Pad * 2 - 68, 20, FPal.Text, True, zaLeft, True);
  FSurface.Text(D.Subtitle, X + Pad + 68, Y + 71, W - Pad * 2 - 68, 11.5, FPal.Muted, False, zaLeft, True);
  FSurface.Line(X + Pad, Y + HeroH - 0.5, X + W - Pad, Y + HeroH - 0.5, FPal.BorderSoft, 1);

  HeaderH := HeroH;

  { Gallery }
  ImgCount := Length(D.GalleryFiles);
  if ImgCount > 6 then ImgCount := 6;
  if ImgCount > 0 then
  begin
    Cols := 3;
    if ImgCount = 1 then Cols := 1
    else if ImgCount = 2 then Cols := 2;
    GX := X + Pad;
    GY := Y + HeaderH + 10;
    GW := W - Pad * 2;
    ThumbW := (GW - (Cols - 1) * 10) div Cols;
    if ImgCount = 1 then ThumbH := 148
    else if ImgCount = 2 then ThumbH := 122
    else ThumbH := 92;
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
        FSurface.FillRoundRectGradient(GX, RestY, ThumbW, ThumbH, 10, FPal.Surface3, FPal.Surface2);
        DrawGlyph('demos', GX + ThumbW div 2 - 14, RestY + ThumbH div 2 - 14, 28, False);
      end;
      if Hov then
        FSurface.StrokeRoundRect(GX + 0.5, RestY + 0.5, ThumbW - 1, ThumbH - 1, 10, FPal.Accent, 1.8)
      else
        FSurface.StrokeRoundRect(GX + 0.5, RestY + 0.5, ThumbW - 1, ThumbH - 1, 10, FPal.Border, 1);
      if (I = ImgCount - 1) and (D.GalleryTotal > ImgCount) then
      begin
        C := '+' + IntToStr(D.GalleryTotal - ImgCount);
        FSurface.FillRoundRect(GX + ThumbW - 42, RestY + 8, 34, 20, 10, ZRGB($0F, $17, $2A, 180));
        FSurface.Text(C, GX + ThumbW - 42, RestY + 11, 34, 10, ZRGB($FF, $FF, $FF), True, zaCenter, False);
      end;
      if Hov then
      begin
        FSurface.FillRoundRect(GX + 8, RestY + ThumbH - 27, 68, 19, 9.5, ZRGB($0F, $17, $2A, 190));
        FSurface.Text('查看大图', GX + 8, RestY + ThumbH - 23.5, 68, 9.5, ZRGB($FF, $FF, $FF), True, zaCenter, False);
      end;
      AddRegion('gallery', GX, RestY, ThumbW, ThumbH, I, '', True, True);
    end;
    Inc(HeaderH, GH + 18);
  end;

  RestY := Y + HeaderH;
  FSurface.Line(X + Pad, RestY - 0.5, X + W - Pad, RestY - 0.5, FPal.BorderSoft, 1);

  { Bottom action bar (66px) }
  FDetailActionY := Y + H - 66;
  FSurface.Line(X + 1, FDetailActionY - 0.5, X + W - 1, FDetailActionY - 0.5, FPal.BorderSoft, 1);
  FSurface.FillRoundRect(X + 1, FDetailActionY + 1, W - 2, 64, 0, FPal.Surface);

  Bw3 := 0; Bw2 := 0; Bw1 := 0; Bw0 := 0;
  if (D.BtnCaption[3] <> '') and D.BtnEnabled[3] then Bw3 := BtnW(D.BtnCaption[3], 'external', 12.5, False);
  if (D.BtnCaption[2] <> '') and D.BtnEnabled[2] then Bw2 := BtnW(D.BtnCaption[2], 'folder', 12.5, False);
  if (D.BtnCaption[1] <> '') and D.BtnEnabled[1] then Bw1 := BtnW(D.BtnCaption[1], 'folder', 12.5, False);
  if D.BtnCaption[0] <> '' then
  begin
    PGlyph := KindGlyph(D.KindCode);
    if D.KindCode = 'repo' then PGlyph := 'download';
    if D.KindCode = 'model' then PGlyph := 'download';
    Bw0 := BtnW(D.BtnCaption[0], PGlyph, 12.5, True);
    if Bw0 < 112 then Bw0 := 112;
  end;
  BtnTotal := 0;
  if Bw3 > 0 then Inc(BtnTotal, Bw3 + 8);
  if Bw2 > 0 then Inc(BtnTotal, Bw2 + 8);
  if Bw1 > 0 then Inc(BtnTotal, Bw1 + 8);
  if Bw0 > 0 then Inc(BtnTotal, Bw0 + 8);

  NoticeRect := ZR(X + Pad, FDetailActionY + 12, X + W - Pad, FDetailActionY + 54);
  NoticeFg := FPal.Muted;
  if D.NoticeTone = 1 then NoticeFg := FPal.Success
  else if D.NoticeTone = 2 then NoticeFg := FPal.Warning
  else if D.NoticeTone = 3 then NoticeFg := FPal.Info;
  if D.Notice <> '' then
  begin
    if D.NoticeTone > 0 then
    begin
      FSurface.FillCircle(X + Pad + 5, FDetailActionY + 32, 7, ZAlpha(NoticeFg, 30));
      FSurface.FillCircle(X + Pad + 5, FDetailActionY + 32, 3.2, NoticeFg);
    end;
    NoticeMaxW := W - Pad * 2 - 16 - BtnTotal - 12;
    if NoticeMaxW < 80 then NoticeMaxW := 80;
    FSurface.PushClipRect(X + Pad + 14, FDetailActionY + 12, NoticeMaxW, 44);
    FSurface.Text(D.Notice, X + Pad + 14, FDetailActionY + 24, NoticeMaxW, 11, NoticeFg, False, zaLeft, True);
    FSurface.ResetClip;
  end;

  BX := X + W - Pad;
  if Bw3 > 0 then
  begin
    Dec(BX, Bw3);
    Button(D.BtnCaption[3], 'openurl', BX, FDetailActionY + 17, Bw3, 34, 0, True, 0, '', 'external');
    Dec(BX, 8);
  end;
  if Bw2 > 0 then
  begin
    Dec(BX, Bw2);
    Button(D.BtnCaption[2], 'openfolder', BX, FDetailActionY + 17, Bw2, 34, 0, True, 0, '', 'folder');
    Dec(BX, 8);
  end;
  if Bw1 > 0 then
  begin
    Dec(BX, Bw1);
    Button(D.BtnCaption[1], 'secondary', BX, FDetailActionY + 17, Bw1, 34, 0, True, 0, '', 'folder');
    Dec(BX, 8);
  end;
  if D.BtnCaption[0] <> '' then
  begin
    PGlyph := KindGlyph(D.KindCode);
    if D.KindCode = 'repo' then PGlyph := 'download';
    if D.KindCode = 'model' then PGlyph := 'download';
    Dec(BX, Bw0);
    Button(D.BtnCaption[0], 'primary', BX, FDetailActionY + 15, Bw0, 38, 1, D.BtnEnabled[0], 0, '', PGlyph);
  end;

  BodyTop := Y + HeaderH + 10;
  BodyBottom := FDetailActionY - 6;
  FDetailBodyRect := ZR(X + Pad, Round(BodyTop), X + W - Pad, Round(BodyBottom));
  if BodyBottom - BodyTop < 24 then
    Exit;
  BuildDetailBlocks(W - Pad * 2);
  FDetailScroll := ClampF(FDetailScroll, 0, Max(0, FBodyTotalH - (BodyBottom - BodyTop)));
  AddRegion('detail.body', FDetailBodyRect.Left, FDetailBodyRect.Top,
    FDetailBodyRect.Right - FDetailBodyRect.Left, FDetailBodyRect.Bottom - FDetailBodyRect.Top, 0, '', False, True);
  DrawDetailBlocks(FDetailBodyRect, BodyTop, W - Pad * 2);

  if FBodyTotalH > (BodyBottom - BodyTop) then
  begin
    GalleryMax := Round(BodyBottom - BodyTop);
    ThumbH := Round(GalleryMax * (BodyBottom - BodyTop) / FBodyTotalH);
    if ThumbH < 28 then ThumbH := 28;
    ThumbW := 5;
    RestY := Round(BodyTop + (FDetailScroll / (FBodyTotalH - (BodyBottom - BodyTop))) * (GalleryMax - ThumbH));
    FSurface.FillRoundRect(X + W - 10, RestY, ThumbW, ThumbH, 2.5, ZAlpha(FPal.Muted, 170));
  end;
end;procedure TZShellUI.DrawStatusBar;
var
  Y: Integer;
  LeftText, RightText: string;
  DotA: Single;
begin
  Y := FHeight - FStatusH;
  FSurface.FillRect(0, Y, FWidth, FStatusH, FPal.TopBar);
  FSurface.Line(0, Y + 0.5, FWidth, Y + 0.5, FPal.Border, 1);
  LeftText := FModel^.Activity;
  if LeftText = '' then LeftText := '就绪';
  DotA := 255;
  if FAnimations then
    DotA := 150 + 105 * (0.5 + 0.5 * Cos(TickPhase(2200) * 2 * Pi));
  FSurface.FillCircle(15, Y + FStatusH / 2, 3.2, ZAlpha(FPal.Success, Round(DotA)));
  FSurface.Text(LeftText, 25, Y + 6, FWidth - 560, 10, FPal.Text2, False, zaLeft, True);
  RightText := '仓库 ' + IntToStr(FModel^.CountRepos) + '   ·   Demo ' + IntToStr(FModel^.CountDemos) +
    '   ·   模型 ' + IntToStr(FModel^.CountModels) + '   ·   知识 ' + IntToStr(FModel^.CountKnowledge);
  FSurface.Text(RightText, FWidth - 510, Y + 6, 410, 10, FPal.Muted, False, zaRight, True);
  DrawGlyph('external', FWidth - 100, Y + 7, 12, False);
  FSurface.Text('zpascal.net', FWidth - 84, Y + 6, 70, 10.5, FPal.Accent, True, zaRight, False);
  AddRegion('site', FWidth - 102, Y + 2, 94, FStatusH - 4, 0, '', True, True);
end;

procedure TZShellUI.DrawTaskDock;
var
  W, H, X, Y, BarW, FillW, Pct, BtnWid: Integer;
  C: string;
  Phase: Single;
begin
  if not FModel^.Busy then Exit;
  W := 440;
  H := 92;
  X := FWidth - W - 24;
  Y := FHeight - FStatusH - H - 14;
  FSurface.FillRoundRect(X, Y + 4, W, H, 16, ZAlpha(FPal.Shadow, 34));
  FSurface.FillRoundRect(X, Y, W, H, 16, FPal.Surface);
  FSurface.StrokeRoundRect(X + 0.5, Y + 0.5, W - 1, H - 1, 16, FPal.Border, 1);
  FSurface.FillRoundRectGradient(X + 16, Y + 1, W - 32, 2, 1, FPal.Accent, FPal.Accent2, False);
  FSurface.Text(FModel^.TaskTitle, X + 18, Y + 13, W - 120, 13.5, FPal.Text, True, zaLeft, True);
  C := IntToStr(ClampI(FModel^.TaskPercent, 0, 100)) + '%';
  FSurface.Text(C, X + W - 86, Y + 13, 48, 13, FPal.Accent, True, zaRight, False);
  if FModel^.TaskCanCancel then
    DrawIconButton('task.cancel', X + W - 34, Y + 9, 24, 'close', Hover('task.cancel', 0, ''), False);
  FSurface.Text(FModel^.TaskStage, X + 18, Y + 36, W - 96, 11, FPal.Muted, False, zaLeft, True);

  BarW := W - 36;
  FSurface.FillRoundRect(X + 18, Y + 66, BarW, 6, 3, FPal.Surface3);
  Pct := ClampI(FModel^.TaskPercent, 0, 100);
  FillW := Round(BarW * Pct / 100);
  if FillW > 0 then
    FSurface.FillRoundRectGradient(X + 18, Y + 66, Max(6, FillW), 6, 3, FPal.Accent, FPal.Accent2, False);
  if FAnimations and (Pct < 100) then
  begin
    Phase := TickPhase(1600);
    FSurface.PushClipRect(X + 18, Y + 66, BarW, 6);
    if FillW > 0 then
      FSurface.FillRoundRect(X + 18 - 40 + Round((FillW + 80) * Phase), Y + 66, 30, 6, 3, ZAlpha(ZRGB($FF, $FF, $FF), 90));
    FSurface.ResetClip;
  end;
  BtnWid := 0;
end;

procedure TZShellUI.DrawToast;
var
  Age: QWord;
  W, H, X, Y, Slide, TileX, TileY: Integer;
  A: Byte;
  Bg, Tone, TileBg: TZColor;
  Glyph: string;
  G: string;
begin
  if (FModel^.ToastText = '') or (FModel^.ToastTick = 0) then Exit;
  Age := GetTickCount64 - FModel^.ToastTick;
  if Age > 4200 then Exit;
  W := 380;
  H := 58;
  X := FWidth - W - 24;
  Y := FHeight - FStatusH - H - 18;
  if FModel^.Busy then Dec(Y, 102);
  Slide := 0;
  A := 255;
  if Age < 200 then
  begin
    Slide := Round(36 * (1 - Age / 200));
    A := Byte(Round(255 * Age / 200));
  end
  else if Age > 3700 then
  begin
    Slide := Round(36 * ((Age - 3700) / 500));
    A := Byte(Round(255 * (1 - (Age - 3700) / 500)));
  end;
  X := X + Slide;
  Bg := FPal.Surface;
  TileBg := FPal.InfoSoft;
  Tone := FPal.Info;
  Glyph := 'link';
  case FModel^.ToastTone of
    1: begin TileBg := FPal.SuccessSoft; Tone := FPal.Success; Glyph := 'check'; end;
    2: begin TileBg := FPal.WarningSoft; Tone := FPal.Warning; Glyph := 'updates'; end;
    3: begin TileBg := FPal.DangerSoft; Tone := FPal.Danger; Glyph := 'close'; end;
  else
    begin TileBg := FPal.InfoSoft; Tone := FPal.Info; Glyph := 'link'; end;
  end;
  FSurface.FillRoundRect(X + 2, Y + 4, W, H, 15, ZAlpha(FPal.Shadow, Byte((FPal.Shadow shr 24) * A div 255)));
  FSurface.FillRoundRect(X, Y, W, H, 15, ZAlpha(Bg, A));
  FSurface.StrokeRoundRect(X + 0.5, Y + 0.5, W - 1, H - 1, 15, ZAlpha(FPal.Border, A), 1);
  FSurface.FillRoundRect(X + 1, Y + 1, 4, H - 2, 2, ZAlpha(Tone, A));
  TileX := X + 16;
  TileY := Y + 13;
  FSurface.FillRoundRect(TileX, TileY, 32, 32, 10, ZAlpha(TileBg, A));
  G := IconPath(Glyph, False);
  if G <> '' then
    FSurface.DrawImage(G, TileX + 7, TileY + 7, 18, 18, 0);
  FSurface.Text(FModel^.ToastText, X + 58, Y + 16, W - 74, 12, ZAlpha(FPal.Text, A), False, zaLeft, True);
end;

procedure TZShellUI.DrawStartupOverlay;
var
  W, H, X, Y, BarW, FillW: Integer;
  Phase: Single;
  T: Single;
begin
  if not FModel^.StartupSyncing then Exit;
  FSurface.FillRect(0, FTopH, FWidth, FHeight - FTopH, FPal.Scrim);
  W := 440;
  H := 200;
  X := (FWidth - W) div 2;
  Y := (FHeight - H) div 2;
  FSurface.FillRoundRect(X + 3, Y + 7, W, H, 18, ZAlpha(FPal.Shadow, 70));
  FSurface.FillRoundRect(X, Y, W, H, 18, FPal.Surface);
  FSurface.StrokeRoundRect(X + 0.5, Y + 0.5, W - 1, H - 1, 18, FPal.Border, 1);
  FSurface.FillRoundRectGradient(X + 16, Y + 1, W - 32, 3, 1.5, FPal.Accent, FPal.Accent2, False);

  FSurface.FillRoundRectGradient(X + W div 2 - 27, Y + 23, 54, 54, 16, FPal.Accent, FPal.Violet);
  DrawGlyph('refresh', X + W div 2 - 13, Y + 37, 26, True);
  if FAnimations then
  begin
    T := TickPhase(1800);
    FSurface.Arc(X + W div 2, Y + 50, 34 + 5 * T, 0, 270, ZAlpha(FPal.Accent2, Round(200 * (1 - T))), 2.2);
  end;

  FSurface.Text('正在同步 zpascal.net 数据', X + 20, Y + 94, W - 40, 16, FPal.Text, True, zaCenter, False);
  if FModel^.StartupText <> '' then
    FSurface.Text(FModel^.StartupText, X + 24, Y + 123, W - 48, 11.5, FPal.Text2, False, zaCenter, True);
  if FModel^.StartupDetail <> '' then
    FSurface.Text(FModel^.StartupDetail, X + 24, Y + 144, W - 48, 10.5, FPal.Muted, False, zaCenter, True);

  BarW := 180;
  FSurface.FillRoundRect(X + (W - BarW) div 2, Y + 177, BarW, 4, 2, FPal.Surface3);
  if FAnimations then
  begin
    Phase := TickPhase(1500);
    FillW := 54;
    FSurface.PushClipRect(X + (W - BarW) div 2, Y + 177, BarW, 4);
    FSurface.FillRoundRectGradient(X + (W - BarW) div 2 - FillW + Round((BarW + FillW) * Phase), Y + 177,
      FillW, 4, 2, FPal.Accent, FPal.Accent2, False);
    FSurface.ResetClip;
  end
  else
    FSurface.FillRoundRect(X + (W - BarW) div 2, Y + 177, BarW div 2, 4, 2, FPal.Accent);
end;

{ ---------------- Community centre (2.14 full workspace) ---------------- }{ ---------------- Community centre (2.14 full workspace) ---------------- }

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
  X, PillW, BW: Integer;
  S: string;
begin
  Comm := FModel^.Community;
  if Comm = nil then Exit;
  FSurface.FillRoundRectGradient(R.Left + 20, R.Top + 13, 38, 38, 12, FPal.Accent, FPal.Violet);
  DrawGlyph('contacts', R.Left + 30, R.Top + 23, 18, True);
  FSurface.Text('联系人中心', R.Left + 70, R.Top + 10, 180, 15, FPal.Text, True, zaLeft, False);
  FSurface.Text('站内消息 · 好友 · 在线 · 文件与动态推送', R.Left + 70, R.Top + 34,
    Min(330, R.Right - R.Left - 420), 10, FPal.Muted, False, zaLeft, True);
  X := R.Right - 18;
  BW := BtnW('返回应用', 'back', 12.5, False);
  Button('返回应用', 'comm.close', X - BW, R.Top + 15, BW, 34, 0, True, 0, '', 'back');
  Dec(X, BW + 8);
  DrawIconButton('comm.refresh', X - 34, R.Top + 15, 34, 'refresh',
    Hover('comm.refresh', 0, ''), Comm.Busy, 0, '');
  Dec(X, 42);
  DrawIconButton('comm.open', X - 34, R.Top + 15, 34, 'external',
    Hover('comm.open', 0, ''), False, 0, 'https://zpascal.net/im.html');
  Dec(X, 44);
  if X - (R.Left + 250) > 70 then
  begin
    PillW := Min(196, X - (R.Left + 250));
    if PillW >= 86 then
    begin
      FSurface.FillRoundRect(X - PillW, R.Top + 17, PillW, 30, 15, FPal.Surface2);
      if Comm.LoggedIn then
      begin
        FSurface.FillCircle(X - PillW + 15, R.Top + 32, 3.8, FPal.Success);
        S := '已登录 · ' + Comm.DisplayName;
        FSurface.Text(S, X - PillW + 25, R.Top + 25, PillW - 33, 10.5, FPal.Text2, False, zaLeft, True);
      end
      else
      begin
        FSurface.FillCircle(X - PillW + 15, R.Top + 32, 3.8, FPal.Muted);
        FSurface.Text('未登录', X - PillW + 25, R.Top + 25, PillW - 33, 10.5, FPal.Muted, False, zaLeft, False);
      end;
    end;
  end;
  FSurface.Line(R.Left + 1, R.Top + 63.5, R.Right - 1, R.Top + 63.5, FPal.BorderSoft, 1);
end;

procedure TZShellUI.DrawCommunityNav(const R: TRect);
var
  Comm: TZCommunity;
  I, X, Y, W, ItemH, IconSize, TileX: Integer;
  Labels: array[0..4] of string;
  Icons: array[0..4] of string;
  Active, Hov: Boolean;
  BadgeW: Integer;
  Badge: string;
  C: string;
  CW: Integer;
  CardY: Integer;
begin
  Comm := FModel^.Community;
  if Comm = nil then Exit;
  FSurface.FillRoundRect(R.Left, R.Top, R.Right - R.Left, R.Bottom - R.Top, 14, FPal.Surface);
  FSurface.StrokeRoundRect(R.Left + 0.5, R.Top + 0.5, R.Right - R.Left - 1, R.Bottom - R.Top - 1, 14, FPal.BorderSoft, 1);
  X := R.Left + 8;
  W := R.Right - R.Left - 16;
  Y := R.Top + 10;
  ItemH := 46;
  IconSize := 28;
  TileX := X + 8;
  Labels[0] := '消息'; Labels[1] := '好友'; Labels[2] := '在线';
  Labels[3] := '动态推送'; Labels[4] := '联系老张';
  Icons[0] := 'send'; Icons[1] := 'contacts'; Icons[2] := 'grid';
  Icons[3] := 'updates'; Icons[4] := 'ai';
  for I := 0 to 4 do
  begin
    Active := Comm.Tab = I;
    Hov := Hover('comm.tab', I);
    if Active then
      FSurface.FillRoundRect(X, Y, W, ItemH, 11, FPal.AccentSoft)
    else if Hov then
      FSurface.FillRoundRect(X, Y, W, ItemH, 11, FPal.Hover);
    if Active then
      FSurface.FillRoundRect(X, Y + 12, 3, 22, 1.5, FPal.Accent);
    if Active then
    begin
      FSurface.FillRoundRectGradient(TileX, Y + 9, IconSize, IconSize, 9, FPal.Accent, FPal.Violet);
      DrawGlyph(Icons[I], TileX + 6, Y + 15, IconSize - 12, True);
    end
    else
    begin
      FSurface.FillRoundRect(TileX, Y + 9, IconSize, IconSize, 9, FPal.Surface2);
      DrawGlyph(Icons[I], TileX + 6, Y + 15, IconSize - 12, False);
    end;
    FSurface.Text(Labels[I], X + 44, Y + 14, W - 78, 12,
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
        FSurface.FillRoundRect(X + W - BadgeW - 8, Y + 14, BadgeW, 18, 9, FPal.Danger);
        FSurface.Text(Badge, X + W - BadgeW - 8, Y + 16, BadgeW, 9.5, FPal.OnAccent, True, zaCenter, False);
      end
      else
      begin
        FSurface.FillRoundRect(X + W - BadgeW - 8, Y + 14, BadgeW, 18, 9, FPal.AccentSoft);
        FSurface.Text(Badge, X + W - BadgeW - 8, Y + 16, BadgeW, 9.5, FPal.Accent, True, zaCenter, False);
      end;
    end;
    AddRegion('comm.tab', X, Y, W, ItemH, I, '', True, True);
    Inc(Y, ItemH + 3);
  end;

  CardY := R.Bottom - 104;
  if CardY < Y + 8 then
    Exit;
  FSurface.FillRoundRect(X, CardY, W, 94, 12, FPal.Surface2);
  FSurface.StrokeRoundRect(X + 0.5, CardY + 0.5, W - 1, 93, 12, FPal.BorderSoft, 1);
  if Comm.LoggedIn then
  begin
    DrawAvatar(X + 26, CardY + 26, 15, Comm.DisplayName, False, FPal.AccentSoft, FPal.Accent);
    FSurface.Text(Comm.DisplayName, X + 48, CardY + 13, W - 54, 11.5, FPal.Text, True, zaLeft, True);
    FSurface.Text('@' + Comm.UserName, X + 48, CardY + 31, W - 54, 9.5, FPal.Muted, False, zaLeft, True);
    if Comm.IdentityStatus = 'verified' then
      C := '身份已核验'
    else if Comm.IdentityStatus = 'unverified' then
      C := '身份待补全'
    else
      C := Comm.IdentityLabel;
    if C = '' then C := '已连接 zpascal.net';
    FSurface.Text(C, X + 12, CardY + 58, W - 64, 10,
      PickColor(Comm.IdentityStatus = 'verified', FPal.Success, FPal.Warning), False, zaLeft, True);
    if Hover('comm.logout') then
      FSurface.FillRoundRect(X + W - 54, CardY + 53, 44, 22, 6, FPal.Hover);
    FSurface.Text('退出', X + W - 54, CardY + 57, 44, 10, FPal.Muted, False, zaCenter, False);
    AddRegion('comm.logout', X + W - 56, CardY + 51, 48, 26, 0, '', True, True);
  end
  else
  begin
    FSurface.Text('未登录', X + 12, CardY + 12, W - 24, 11.5, FPal.Text2, True, zaLeft, False);
    FSurface.Text('登录后同步消息、好友与文件', X + 12, CardY + 31, W - 20, 9.5, FPal.Muted, False, zaLeft, True);
    Button('去登录', 'comm.loginprompt', X + 10, CardY + 54, W - 20, 30, 1, True, 0);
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
    FSurface.Text('联系人 · 渲染主壳 v2.15', R.Right - 170, Y, 152, 10, FPal.Muted, False, zaRight, False);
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
  NavW := 176;
  if R.Right - R.Left < 900 then
    NavW := 156;
  Body := ZR(R.Left + 12, R.Top + 66, R.Right - 12, R.Bottom - 38);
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
  FSideW := 76;
  FTopH := 64;
  FStatusH := 28;
  BuildPalette(FModel^.ThemeLight);

  SetLength(FRegions, 0);
  SetLength(FInputRects, 0);

  FSurface.Resize(W, H);
  FSurface.BeginFrame;
  FSurface.Clear(FPal.Bg);

  { Main geometry }
  FListX := FSideW + 16;
  FListY := FTopH + 16;
  FListW := ClampI(Round((W - FSideW - 32) * 0.39), 360, 470);
  if W - FSideW - 32 < 660 then
    FListW := (W - FSideW - 32) - 280;
  FDetailX := FListX + FListW + 14;
  FDetailY := FListY;
  FDetailW := W - FDetailX - 16;
  if FDetailW < 260 then FDetailW := 260;
  FListH := H - FStatusH - FListY - 14;
  FDetailH := FListH;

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
