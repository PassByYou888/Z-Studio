unit ZStudio.Main;

{ Z-Studio 2.7 main window.

  Design note (UI self-draw exception):
  Every visible element of this window is drawn by the embedded ZStudio.Render
  layer (double-buffered GDI+ vector surface) inside a single TForm.OnPaint.
  No standard LCL visual widget is created or placed on this form. The form
  itself is only a native window + input host; therefore there is no .lfm
  design file for this unit. See docs/UI_DESIGN.md for the full rationale. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ExtCtrls, Clipbrd,
  Math, Windows, LazUTF8, LCLType, fpjson,
  ZStudio.Config, ZStudio.Store, ZStudio.Engine, ZStudio.Env, ZStudio.Online, ZStudio.Util,
  ZStudio.Projects, ZStudio.Share, ZStudio.Render, ZStudio.GdiPlus;

type
  TZRectF = record
    X, Y, W, H: Single;
  end;

  TZStudioMainForm = class(TForm)
  private
    FSurface: TZSurface;
    FStore: TZStudioStore;
    FDbFile: string;
    FPaths: TZStudioPaths;
    FResults: TList;
    FSelected: TSearchItem;
    FTotal: Integer;
    FLoading: Boolean;

    { data counts }
    FCountRepos, FCountDemos, FCountModels, FCountKnowledge, FCountProjects, FCountUpdates: Integer;

    { navigation / filter state }
    FSearchText: string;
    FSearchCaret: Integer;
    FActiveEdit: Integer; { 0 none, 1 search, 2..8 settings field, 20..22 project wizard field }
    FKindIndex: Integer;
    FCategories: TStringList;
    FCategoryIndex: Integer;
    FSelectedIndex: Integer;
    FListScroll: Integer;
    FDetailScroll: Single;
    FDetailContentH: Single;
    FDetailViewH: Single;
    FPopupCategory: Boolean;
    FPopupScroll: Integer;
    FSettingIndex: Integer;
    FSettings: array[0..6] of string;
    FSettingsEnvInfo: TZStudioEnvInfo;
    FReadyCache: TStringList;
    FHoverId: string;
    FLastActivity: string;

    { detail model }
    FSelExePath, FSelRepoPath, FSelModelPath: string;
    FDetailKind: string;
    FDetailTitle: string;
    FDetailSubtitle: string;
    FDetailStatus: string;
    FDetailImage: string;
    FDetailText: string;
    FSelectedModelId: string;
    FPrimaryCaption, FSecondaryCaption, FOpenFolderCaption, FOpenUrlCaption: string;
    FPrimaryHint: string;
    FPrimaryHintKind: Integer;
    FPrimaryEnabled, FSecondaryEnabled, FOpenFolderEnabled, FOpenUrlEnabled: Boolean;

    { layout rects }
    FRectChips: array[0..6] of TZRectF;
    FRectSearch, FRectClear, FRectCategory, FRectShare, FRectSync, FRectSettings: TZRectF;
    FRectTheme, FRectThemeDark, FRectThemeLight, FRectSource: TZRectF;
    FRectDl: array[0..2] of TZRectF;
    FDlChannels: TZDownloadChannels;
    FDownloadSource: string;
    FRectListCard, FRectDetailCard: TZRectF;
    FRectPrimary, FRectRunHint, FRectSecondary, FRectOpenFolder, FRectOpenUrl: TZRectF;
    FRectTaskCancel: TZRectF;
    FRectSettingsCard, FRectSettingsSave, FRectSettingsCancel, FRectSettingsPrepare, FRectSettingsMirror: TZRectF;
    FRectSettingsFields: array[0..6] of TZRectF;
    FRectSettingsBrowse: array[0..6] of TZRectF;
    FRectPopup: TZRectF;
    FPopupItemsTop, FPopupVisibleRows: Integer;

    { user project integration wizard + result overlay }
    FWizardOpen: Boolean;
    FResultOpen: Boolean;
    FWizardName, FWizardProjectDir, FWizardRepoDir: string;
    FWizardRepoId, FWizardRepoName: string;
    FWizardRepoIds, FWizardRepoTitles: TStringList;
    FLastIntegration: TZProjectIntegrationResult;
    FLastIntegrationOk: Boolean;
    FRectAccess: TZRectF;
    FRectWizardCard, FRectWizardGo, FRectWizardCancel: TZRectF;
    FRectWizardFields: array[0..2] of TZRectF;
    FRectWizardBrowse: array[0..2] of TZRectF;
    FRectWizardRepoPanel: TZRectF;
    FRectResultCard, FRectResultOpen, FRectResultCopy, FRectResultAgain, FRectResultDone: TZRectF;

    { 2.8 dependency center: LingoFuse/C++ assets, Python/Torch isolated env, arbitrary URL }
    FDepsOpen: Boolean;
    FDepsTab, FDepsSelAsset, FDepsItemMapCount: Integer;
    FDepsPreferredSource, FDepsProjectPath, FDepsPythonVersion, FDepsUrl: string;
    FDepsToProject: Boolean;
    FDepsResultText: string;
    FDepsResultOk, FDepsResultIsError: Boolean;
    FDepsProjectPaths, FDepsProjectNames: TStringList;
    FDepsProjectIdx: Integer;
    FRectDeps, FRectDepsCard, FRectDepsClose, FRectDepsGo, FRectDepsCancel: TZRectF;
    FRectDepsTabs: array[0..3] of TZRectF;
    FRectDepsItems: array[0..15] of TZRectF;
    FDepsItemIndex: array[0..15] of Integer;
    FRectDepsChannels: array[0..3] of TZRectF;
    FDepsChannelKeys: array[0..3] of string;
    FRectDepsDestGlobal, FRectDepsDestProject: TZRectF;
    FRectDepsUrlField, FRectDepsUrlPaste, FRectDepsUrlClear: TZRectF;
    FRectDepsPyProjField, FRectDepsPyVerField, FRectDepsPyTorch, FRectDepsPyProjCycle,
      FRectDepsPyProjPaste: TZRectF;

    { background worker / task center }
    FWorker: TZStudioWorker;
    FBusy: Boolean;
    FSharing: Boolean;
    FShareEnabled: Boolean;
    FLastShareOk, FLastShareRemote: Boolean;
    FLastShareFile, FLastSharePage, FLastShareMessage, FLastShareError: string;
    FWorkerJobId: Integer;
    FWorkerLogFile, FWorkerJobKind, FWorkerEntityId, FWorkerRelatedRepo: string;
    FTaskTitle, FTaskStage, FTaskDetail, FTaskKind: string;
    FTaskStageCode: Integer;
    FTaskRatePct: Double;
    FTaskLastPercent: Integer;
    FTaskLastRateTick: QWord;
    FTaskPercent: Integer;
    FTaskBytesDone, FTaskBytesTotal: Int64;
    FTaskStartTick, FTaskUpdatedTick: QWord;
    FTaskCancelPending: Boolean;

    { toast + timers }
    FToastText: string;
    FToastKind: Integer;
    FToastUntil: QWord;
    tmrPoll: TTimer;
    tmrAnim: TTimer;
    tmrAuto: TTimer;

    { smoke }
    FSmokeMode: Boolean;
    FSmokeFinished: Boolean;
    FSmokeExitCode: Integer;
    FSmokeShotDir: string;
    FSmokeOutFile: string;
    FSmokeStep: Integer;
    FSmokeInTick: Boolean;
    FSmokeErrors: TStringList;
    FSmokeRepos, FSmokeDemos, FSmokeModels, FSmokeKnowledge, FSmokeProjects, FSmokeUpdates: Integer;
    FSmokeDefaultVisible, FSmokeSearchTotal, FSmokeSearchVisible: Integer;
    FSmokeDetailOpened, FSmokeModelOpened, FSmokeKnowledgeOpened, FSmokeProjectOpened, FSmokeUpdateOpened: Boolean;
    FSmokeSettingsOpened, FSmokeThemeToggled, FSmokeRunHintOk, FSmokeShareOk, FSmokeShareRemote: Boolean;
    FSmokeSourceToggled, FSmokeBundleHintOk: Boolean;
    FSmokeWizardOpened, FSmokeIntegrateOk: Boolean;
    FSmokeIntegrateProject, FSmokeIntegrateRepo: string;
    FSmokeShareError: string;

    procedure BindEvents;
    procedure InitTimers;
    procedure UpdateLayout;
    procedure RebuildCategories(const Kind: string);
    procedure RefreshStats;
    procedure ApplySearch;
    procedure ShowEmptyDetail;
    procedure ShowSelected;
    procedure UpdateDetail;
    procedure UpdateButtons;
    function BuildDetailText(Item: TSearchItem): string;
    function CurrentCategory: string;
    function KindCodeForChip(Idx: Integer): string;
    function LocalHintFor(Item: TSearchItem): string;
    function ItemReadyCached(Item: TSearchItem): Boolean;
    function RowToneFor(Item: TSearchItem): Integer;
    procedure ToggleTheme;
    procedure SetThemeLight(ALight: Boolean; Persist: Boolean);
    function RepoPathFor(const RepoId: string): string;
    function ModelPathFor(const ModelId: string): string;
    procedure SetKindIndex(Idx: Integer);
    procedure SelectIndex(Idx: Integer);
    procedure MoveSelection(Delta: Integer);
    procedure ClampListScroll;
    procedure EnsureSelectedVisible;
    function ListRowsTop: Integer;
    function ListRowsHeight: Integer;
    function MaxListScroll: Integer;

    procedure LaunchOrQueueDemo(Item: TSearchItem);
    procedure StartRepoWorker(const RepoId, RepoUrl, GiteeUrl: string; Force: Boolean);
    procedure StartBundleWorker(Item: TSearchItem; Force: Boolean);
    procedure StartModelWorker(const ModelId, IncludePattern: string);
    procedure StartEnvWorker;
    procedure ToggleDownloadSource;
    function ModelReadyFor(const ModelId: string): Boolean;
    function RecommendedModelFor(const Item: TSearchItem): string;
    procedure StartWorker(Worker: TZStudioWorker; const JobKind, EntityId, RelatedRepo: string);
    procedure WorkerFinished;
    procedure DoPrimary;
    procedure DoSecondary;
    procedure DoOpenFolder;
    procedure DoOpenUrl;
    procedure DoSync;
    procedure DoShare(OpenBrowser, Quiet: Boolean);
    procedure SetActivity(const Msg: string);
    procedure Notify(const Msg: string; Kind: Integer = 0);
    procedure ShowToast(const Msg: string; Kind: Integer = 0);
    procedure CopyText(const BodyText, Confirm: string);
    procedure OpenSettings;
    procedure CloseSettings;
    procedure SaveSettingsFromOverlay;
    procedure BrowseSetting(Idx: Integer);
    procedure SelectByKindId(const Kind, Id: string; out Found: Boolean);
    procedure OpenWizard(ReuseProject: Boolean);
    procedure CloseWizard;
    procedure RefreshWizardRepos;
    procedure WizardBrowse(Idx: Integer);
    procedure SyncRepoIdentityFromDir;
    procedure StartIntegrateFromWizard;
    procedure HandleWizardClick(X, Y: Integer);
    procedure HandleResultClick(X, Y: Integer);
    procedure CloseResult;
    function WizardProjectHint: string;
    function WizardPmmakeReady: Boolean;
    procedure OpenDeps;
    procedure CloseDeps;
    procedure RefreshDepsProjects;
    function DepsDestDir: string;
    procedure DepsSetResult(Ok: Boolean; const Msg: string; IsError: Boolean = False);
    procedure StartDepsAssetDownload;
    procedure StartDepsProjectEnv;
    procedure HandleDepsClick(X, Y: Integer);
    procedure PaintDeps(W, H: Integer);

    { input + painting }
    procedure DoPaint(Sender: TObject);
    procedure DoResize(Sender: TObject);
    procedure DoMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure DoMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
    procedure DoMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure DoMouseWheel(Sender: TObject; Shift: TShiftState; WheelDelta: Integer; MousePos: TPoint; var Handled: Boolean);
    procedure DoKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure DoUTF8KeyPress(Sender: TObject; var UTF8Key: TUTF8Char);
    procedure DoShow(Sender: TObject);
    procedure DoDestroy(Sender: TObject);
    procedure DoPollTimer(Sender: TObject);
    procedure DoAnimTimer(Sender: TObject);
    procedure DoAutoTimer(Sender: TObject);

    function HoverIdAt(X, Y: Integer): string;
    procedure HandleClick(X, Y: Integer);
    procedure HandleSettingsClick(X, Y: Integer);
    procedure HandlePopupClick(X, Y: Integer);
    function ActiveEditText: string;
    procedure SetActiveEditText(V: string);
    procedure InsertIntoActiveEdit(const S: string);
    procedure DeleteActiveEdit(Backspace: Boolean);
    procedure MoveCaret(Delta: Integer);
    function SettingLabel(Idx: Integer): string;
    function SettingPlaceholder(Idx: Integer): string;
    function SettingDisplayValue(Idx: Integer): string;

    procedure PaintBackground(W, H: Integer);
    procedure PaintHeader(W: Integer);
    procedure PaintToolbar(W: Integer);
    procedure PaintList;
    procedure PaintRow(Item: TSearchItem; Idx: Integer; X, Y, W, H: Single; Selected, Hovered: Boolean);
    procedure PaintDetail;
    procedure PaintTask(W, H: Integer);
    procedure PaintStatus(W, H: Integer);
    procedure PaintPopup;
    procedure PaintSettings(W, H: Integer);
    procedure PaintWizard(W, H: Integer);
    procedure PaintResult(W, H: Integer);
    procedure PaintToast(W, H: Integer);
    function MeasureDetailHeight(MaxWidth: Single): Single;

    function CaptureWindowToFile(AHandle: HWND; const FileName: string): Boolean;
    procedure StartSmoke;
    procedure WriteSmokeResult;
    procedure SettleUI;
  public
    constructor Create(AOwner: TComponent); override;
    property SmokeFinished: Boolean read FSmokeFinished;
    property SmokeExitCode: Integer read FSmokeExitCode;
  end;

var
  frmMain: TZStudioMainForm;

implementation

var
  GThemeLight: Boolean = False;

  { Theme-aware core palette }
  C_VOID, C_BG0, C_BG1, C_BG2: TZColor;
  C_CARD0, C_CARD1, C_CARD_BORDER: TZColor;
  C_ROW, C_ROW_HOVER: TZColor;
  C_TEXT, C_BODY, C_MUTED, C_DIM: TZColor;
  C_CYAN, C_VIOLET, C_BLUE, C_GREEN, C_AMBER, C_RED, C_GOLD, C_PINK: TZColor;
  C_GRAD_A, C_GRAD_B, C_GRAD_A_HOVER, C_GRAD_B_HOVER, C_ON_GRAD: TZColor;
  C_LABEL, C_SCROLL_THUMB: TZColor;

  { Composite surfaces }
  P_SHADOW, P_GLOW_CYAN, P_GLOW_VIOLET: TZColor;
  P_LOGO_SHADOW, P_LOGO_BORDER, P_TILE_BG, P_TILE_BORDER: TZColor;
  P_DIVIDER, P_DIVIDER_SOFT: TZColor;
  P_INPUT_BG, P_INPUT_FOCUS_BG, P_INPUT_BORDER, P_INPUT_FOCUS_BORDER: TZColor;
  P_CLEAR_BG, P_CLEAR_HOVER: TZColor;
  P_CHIP_BG, P_CHIP_HOVER, P_CHIP_BORDER: TZColor;
  P_SYNC_BG, P_SYNC_HOVER, P_SYNC_DIS_BG, P_SYNC_BORDER, P_SYNC_DIS_BORDER, P_SYNC_TEXT: TZColor;
  P_TRACK_BG, P_SEL_BG_A, P_SEL_BG_B, P_SEL_BORDER: TZColor;

  { List readiness tones }
  P_ROW_READY, P_ROW_READY_HOVER, P_ROW_READY_BORDER: TZColor;
  P_ROW_DIM, P_ROW_DIM_HOVER, P_ROW_DIM_BORDER: TZColor;
  P_ROW_DIM_TITLE, P_ROW_DIM_SUB, P_BADGE_DIM: TZColor;

  { Detail and action bar }
  P_EMPTY_STROKE, P_IMG_BORDER: TZColor;
  P_PRIMARY_DIS_BG, P_PRIMARY_DIS_TEXT: TZColor;
  P_SECONDARY_BG, P_SECONDARY_HOVER, P_SECONDARY_BORDER, P_SECONDARY_DIS_BG: TZColor;
  P_OUTLINE_BG, P_OUTLINE_HOVER, P_OUTLINE_DIS_TEXT: TZColor;

  { Task center, status bar, popup }
  P_TASK_SHADOW, P_TASK_BG1, P_TASK_BG2, P_TASK_BORDER: TZColor;
  P_TASK_CANCEL_PENDING, P_TASK_CANCEL_BG, P_TASK_CANCEL_HOVER, P_TASK_CANCEL_BORDER, P_TASK_CANCEL_TEXT: TZColor;
  P_TASK_TRACK, P_SHEEN_END: TZColor;
  P_STATUS_BG, P_STATUS_LINE: TZColor;
  P_POPUP_SHADOW, P_POPUP_BG1, P_POPUP_BG2, P_POPUP_BORDER, P_POPUP_SEL, P_POPUP_HOVER: TZColor;

  { Settings overlay and toast }
  P_OVERLAY, P_SETTINGS_SHADOW, P_SETTINGS_BG1, P_SETTINGS_BG2, P_SETTINGS_BORDER: TZColor;
  P_FIELD_BG, P_FIELD_FOCUS_BG, P_FIELD_BORDER, P_FIELD_FOCUS_BORDER: TZColor;
  P_BROWSE_BG, P_BROWSE_HOVER, P_BROWSE_BORDER: TZColor;
  P_ENV_BG, P_ENV_BORDER, P_ENV_BORDER_HOVER: TZColor;
  P_PREP_BG, P_PREP_HOVER, P_PREP_BORDER: TZColor;
  P_SETCANCEL_BG, P_SETCANCEL_HOVER, P_SETCANCEL_BORDER: TZColor;
  P_TOAST_SHADOW, P_TOAST_BG1, P_TOAST_BG2: TZColor;

  { Header chrome }
  P_VERSION_BG, P_VERSION_BORDER: TZColor;
  P_TOGGLE_BG, P_TOGGLE_BORDER, P_TOGGLE_HOVER: TZColor;
  P_TOGGLE_ACTIVE_BG, P_TOGGLE_ACTIVE_BORDER: TZColor;

procedure ApplyThemePalette(ALight: Boolean);
begin
  GThemeLight := ALight;
  if not ALight then
  begin
    C_VOID := TZColor($FF060A14);
    C_BG0 := TZColor($FF070C18);
    C_BG1 := TZColor($FF0D162A);
    C_BG2 := TZColor($FF09101F);
    C_CARD0 := TZColor($FA111B30);
    C_CARD1 := TZColor($FA0C1425);
    C_CARD_BORDER := TZColor($26FFFFFF);
    C_ROW := TZColor($A6152238);
    C_ROW_HOVER := TZColor($FF172743);
    C_TEXT := TZColor($FFF1F6FF);
    C_BODY := TZColor($FFD7E1F0);
    C_MUTED := TZColor($FF93A4BF);
    C_DIM := TZColor($FF657793);
    C_CYAN := TZColor($FF22D3EE);
    C_VIOLET := TZColor($FF7C5CFF);
    C_BLUE := TZColor($FF4F8DFF);
    C_GREEN := TZColor($FF34D399);
    C_AMBER := TZColor($FFFBBF24);
    C_RED := TZColor($FFF87171);
    C_GOLD := TZColor($FFF6C453);
    C_PINK := ZRGB(244, 114, 182);
    C_GRAD_A := C_CYAN;
    C_GRAD_B := C_VIOLET;
    C_GRAD_A_HOVER := ZRGB(103, 232, 249);
    C_GRAD_B_HOVER := ZRGB(139, 92, 246);
    C_ON_GRAD := ZRGB(8, 14, 28);
    C_LABEL := ZRGB(125, 211, 252);
    C_SCROLL_THUMB := ZRGB(125, 211, 252, 120);

    P_SHADOW := ZRGB(0, 0, 0, 62);
    P_GLOW_CYAN := ZRGB(34, 211, 238);
    P_GLOW_VIOLET := ZRGB(124, 92, 255);
    P_LOGO_SHADOW := ZRGB(0, 0, 0, 70);
    P_LOGO_BORDER := ZAlpha(TZColor($FFFFFFFF), 60);
    P_TILE_BG := ZRGB(18, 28, 48, 185);
    P_TILE_BORDER := ZRGB(255, 255, 255, 20);
    P_DIVIDER := ZRGB(255, 255, 255, 18);
    P_DIVIDER_SOFT := ZRGB(255, 255, 255, 12);
    P_INPUT_BG := ZRGB(16, 26, 45, 235);
    P_INPUT_FOCUS_BG := ZRGB(22, 36, 62, 245);
    P_INPUT_BORDER := ZRGB(255, 255, 255, 28);
    P_INPUT_FOCUS_BORDER := ZRGB(34, 211, 238, 185);
    P_CLEAR_BG := ZRGB(255, 255, 255, 16);
    P_CLEAR_HOVER := ZRGB(255, 255, 255, 28);
    P_CHIP_BG := ZRGB(21, 32, 56, 205);
    P_CHIP_HOVER := ZRGB(32, 48, 78, 235);
    P_CHIP_BORDER := ZRGB(255, 255, 255, 26);
    P_SYNC_BG := ZRGB(19, 34, 58, 225);
    P_SYNC_HOVER := ZRGB(25, 46, 76, 235);
    P_SYNC_DIS_BG := ZRGB(20, 32, 52, 180);
    P_SYNC_BORDER := ZRGB(79, 216, 255, 105);
    P_SYNC_DIS_BORDER := ZRGB(255, 255, 255, 16);
    P_SYNC_TEXT := ZRGB(153, 232, 255);
    P_TRACK_BG := ZRGB(255, 255, 255, 14);
    P_SEL_BG_A := ZRGB(26, 54, 82, 250);
    P_SEL_BG_B := ZRGB(29, 41, 78, 250);
    P_SEL_BORDER := ZRGB(34, 211, 238, 128);

    P_ROW_READY := ZRGB(17, 44, 64, 238);
    P_ROW_READY_HOVER := ZRGB(22, 55, 79, 246);
    P_ROW_READY_BORDER := ZRGB(34, 211, 238, 100);
    P_ROW_DIM := ZRGB(10, 17, 30, 150);
    P_ROW_DIM_HOVER := ZRGB(14, 23, 38, 195);
    P_ROW_DIM_BORDER := ZRGB(255, 255, 255, 9);
    P_ROW_DIM_TITLE := ZRGB(132, 146, 168);
    P_ROW_DIM_SUB := ZRGB(95, 110, 132);
    P_BADGE_DIM := ZRGB(186, 152, 84);

    P_EMPTY_STROKE := ZRGB(255, 255, 255, 36);
    P_IMG_BORDER := ZRGB(255, 255, 255, 40);
    P_PRIMARY_DIS_BG := ZRGB(255, 255, 255, 16);
    P_PRIMARY_DIS_TEXT := C_DIM;
    P_SECONDARY_BG := ZRGB(24, 39, 67, 235);
    P_SECONDARY_HOVER := ZRGB(33, 53, 86, 245);
    P_SECONDARY_BORDER := ZRGB(255, 255, 255, 40);
    P_SECONDARY_DIS_BG := ZRGB(255, 255, 255, 10);
    P_OUTLINE_BG := ZRGB(22, 36, 60, 190);
    P_OUTLINE_HOVER := ZRGB(32, 48, 78, 225);
    P_OUTLINE_DIS_TEXT := ZRGB(101, 119, 147, 120);

    P_TASK_SHADOW := ZRGB(0, 0, 0, 65);
    P_TASK_BG1 := ZRGB(24, 42, 74, 248);
    P_TASK_BG2 := ZRGB(15, 25, 47, 248);
    P_TASK_BORDER := ZRGB(34, 211, 238, 95);
    P_TASK_CANCEL_PENDING := ZRGB(255, 255, 255, 14);
    P_TASK_CANCEL_BG := ZRGB(64, 35, 48, 170);
    P_TASK_CANCEL_HOVER := ZRGB(120, 40, 52, 200);
    P_TASK_CANCEL_BORDER := ZRGB(248, 113, 113, 90);
    P_TASK_CANCEL_TEXT := ZRGB(252, 165, 165);
    P_TASK_TRACK := ZRGB(255, 255, 255, 20);
    P_SHEEN_END := ZRGB(255, 255, 255, 60);
    P_STATUS_BG := ZRGB(6, 10, 20, 235);
    P_STATUS_LINE := ZRGB(255, 255, 255, 14);
    P_POPUP_SHADOW := ZRGB(0, 0, 0, 90);
    P_POPUP_BG1 := ZRGB(20, 32, 56, 252);
    P_POPUP_BG2 := ZRGB(13, 21, 40, 252);
    P_POPUP_BORDER := ZRGB(125, 211, 252, 90);
    P_POPUP_SEL := ZRGB(34, 211, 238, 34);
    P_POPUP_HOVER := ZRGB(255, 255, 255, 16);

    P_OVERLAY := ZRGB(3, 6, 14, 175);
    P_SETTINGS_SHADOW := ZRGB(0, 0, 0, 90);
    P_SETTINGS_BG1 := ZRGB(18, 30, 54, 253);
    P_SETTINGS_BG2 := ZRGB(10, 18, 34, 253);
    P_SETTINGS_BORDER := ZRGB(125, 211, 252, 95);
    P_FIELD_BG := ZRGB(13, 23, 42, 245);
    P_FIELD_FOCUS_BG := ZRGB(21, 37, 64, 250);
    P_FIELD_BORDER := ZRGB(255, 255, 255, 24);
    P_FIELD_FOCUS_BORDER := ZRGB(34, 211, 238, 180);
    P_BROWSE_BG := ZRGB(24, 40, 68, 235);
    P_BROWSE_HOVER := ZRGB(35, 55, 90, 240);
    P_BROWSE_BORDER := ZRGB(255, 255, 255, 30);
    P_ENV_BG := ZRGB(10, 20, 38, 245);
    P_ENV_BORDER := ZRGB(125, 211, 252, 44);
    P_ENV_BORDER_HOVER := ZRGB(34, 211, 238, 150);
    P_PREP_BG := ZRGB(20, 42, 76, 240);
    P_PREP_HOVER := ZRGB(34, 211, 238, 58);
    P_PREP_BORDER := ZRGB(34, 211, 238, 140);
    P_SETCANCEL_BG := ZRGB(255, 255, 255, 10);
    P_SETCANCEL_HOVER := ZRGB(255, 255, 255, 22);
    P_SETCANCEL_BORDER := ZRGB(255, 255, 255, 30);
    P_TOAST_SHADOW := ZRGB(0, 0, 0, 80);
    P_TOAST_BG1 := ZRGB(18, 28, 48, 250);
    P_TOAST_BG2 := ZRGB(12, 20, 36, 250);

    P_VERSION_BG := ZRGB(34, 211, 238, 22);
    P_VERSION_BORDER := ZRGB(34, 211, 238, 72);
    P_TOGGLE_BG := ZRGB(21, 32, 56, 205);
    P_TOGGLE_BORDER := ZRGB(255, 255, 255, 26);
    P_TOGGLE_HOVER := ZRGB(32, 48, 78, 235);
    P_TOGGLE_ACTIVE_BG := ZRGB(34, 211, 238, 44);
    P_TOGGLE_ACTIVE_BORDER := ZRGB(34, 211, 238, 115);
  end
  else
  begin
    C_VOID := TZColor($FFEFF4FB);
    C_BG0 := TZColor($FFF4F8FE);
    C_BG1 := TZColor($FFE6EFFB);
    C_BG2 := TZColor($FFECF4FD);
    C_CARD0 := TZColor($FFFDFEFF);
    C_CARD1 := TZColor($FFF6F9FF);
    C_CARD_BORDER := TZColor($FFD7E1EF);
    C_ROW := TZColor($FFF4F8FD);
    C_ROW_HOVER := TZColor($FFEAF2FF);
    C_TEXT := TZColor($FF0F172A);
    C_BODY := TZColor($FF334155);
    C_MUTED := TZColor($FF64748B);
    C_DIM := TZColor($FF94A3B8);
    C_CYAN := TZColor($FF0E7490);
    C_VIOLET := TZColor($FF6D28D9);
    C_BLUE := TZColor($FF2563EB);
    C_GREEN := TZColor($FF059669);
    C_AMBER := TZColor($FFB45309);
    C_RED := TZColor($FFDC2626);
    C_GOLD := TZColor($FFB45309);
    C_PINK := TZColor($FFBE185D);
    C_GRAD_A := ZRGB(6, 182, 212);
    C_GRAD_B := ZRGB(124, 58, 237);
    C_GRAD_A_HOVER := ZRGB(8, 145, 178);
    C_GRAD_B_HOVER := ZRGB(109, 40, 217);
    C_ON_GRAD := ZRGB(255, 255, 255);
    C_LABEL := ZRGB(3, 105, 161);
    C_SCROLL_THUMB := ZRGB(2, 132, 199, 130);

    P_SHADOW := ZRGB(15, 23, 42, 18);
    P_GLOW_CYAN := ZRGB(14, 165, 233);
    P_GLOW_VIOLET := ZRGB(124, 92, 255);
    P_LOGO_SHADOW := ZRGB(15, 23, 42, 24);
    P_LOGO_BORDER := ZAlpha(TZColor($FFFFFFFF), 120);
    P_TILE_BG := ZRGB(255, 255, 255, 235);
    P_TILE_BORDER := ZRGB(203, 213, 225, 180);
    P_DIVIDER := ZRGB(203, 213, 225, 210);
    P_DIVIDER_SOFT := ZRGB(203, 213, 225, 160);
    P_INPUT_BG := ZRGB(255, 255, 255, 245);
    P_INPUT_FOCUS_BG := ZRGB(255, 255, 255, 255);
    P_INPUT_BORDER := ZRGB(203, 213, 225, 255);
    P_INPUT_FOCUS_BORDER := ZRGB(8, 145, 178, 230);
    P_CLEAR_BG := ZRGB(15, 23, 42, 16);
    P_CLEAR_HOVER := ZRGB(15, 23, 42, 28);
    P_CHIP_BG := ZRGB(255, 255, 255, 235);
    P_CHIP_HOVER := ZRGB(224, 242, 254, 255);
    P_CHIP_BORDER := ZRGB(203, 213, 225, 230);
    P_SYNC_BG := ZRGB(236, 254, 255, 240);
    P_SYNC_HOVER := ZRGB(207, 250, 254, 255);
    P_SYNC_DIS_BG := ZRGB(241, 245, 249, 230);
    P_SYNC_BORDER := ZRGB(8, 145, 178, 140);
    P_SYNC_DIS_BORDER := ZRGB(203, 213, 225, 170);
    P_SYNC_TEXT := ZRGB(14, 116, 144);
    P_TRACK_BG := ZRGB(15, 23, 42, 18);
    P_SEL_BG_A := ZRGB(224, 242, 254, 255);
    P_SEL_BG_B := ZRGB(237, 233, 254, 255);
    P_SEL_BORDER := ZRGB(8, 145, 178, 150);

    P_ROW_READY := ZRGB(235, 251, 255, 255);
    P_ROW_READY_HOVER := ZRGB(222, 244, 254, 255);
    P_ROW_READY_BORDER := ZRGB(14, 165, 233, 150);
    P_ROW_DIM := ZRGB(241, 245, 249, 230);
    P_ROW_DIM_HOVER := ZRGB(237, 242, 248, 245);
    P_ROW_DIM_BORDER := ZRGB(203, 213, 225, 170);
    P_ROW_DIM_TITLE := ZRGB(100, 116, 139);
    P_ROW_DIM_SUB := ZRGB(148, 163, 184);
    P_BADGE_DIM := ZRGB(146, 64, 14);

    P_EMPTY_STROKE := ZRGB(148, 163, 184, 160);
    P_IMG_BORDER := ZRGB(203, 213, 225, 255);
    P_PRIMARY_DIS_BG := ZRGB(203, 213, 225, 170);
    P_PRIMARY_DIS_TEXT := ZRGB(100, 116, 139);
    P_SECONDARY_BG := ZRGB(241, 245, 249, 255);
    P_SECONDARY_HOVER := ZRGB(224, 242, 254, 255);
    P_SECONDARY_BORDER := ZRGB(203, 213, 225, 255);
    P_SECONDARY_DIS_BG := ZRGB(241, 245, 249, 180);
    P_OUTLINE_BG := ZRGB(248, 250, 252, 240);
    P_OUTLINE_HOVER := ZRGB(224, 242, 254, 255);
    P_OUTLINE_DIS_TEXT := ZRGB(148, 163, 184, 200);

    P_TASK_SHADOW := ZRGB(15, 23, 42, 22);
    P_TASK_BG1 := ZRGB(255, 255, 255, 250);
    P_TASK_BG2 := ZRGB(240, 247, 255, 250);
    P_TASK_BORDER := ZRGB(8, 145, 178, 110);
    P_TASK_CANCEL_PENDING := ZRGB(226, 232, 240, 180);
    P_TASK_CANCEL_BG := ZRGB(254, 242, 242, 255);
    P_TASK_CANCEL_HOVER := ZRGB(254, 226, 226, 255);
    P_TASK_CANCEL_BORDER := ZRGB(220, 38, 38, 110);
    P_TASK_CANCEL_TEXT := ZRGB(185, 28, 28);
    P_TASK_TRACK := ZRGB(15, 23, 42, 20);
    P_SHEEN_END := ZRGB(255, 255, 255, 100);
    P_STATUS_BG := ZRGB(248, 250, 252, 250);
    P_STATUS_LINE := ZRGB(203, 213, 225, 220);
    P_POPUP_SHADOW := ZRGB(15, 23, 42, 20);
    P_POPUP_BG1 := ZRGB(255, 255, 255, 252);
    P_POPUP_BG2 := ZRGB(248, 250, 252, 252);
    P_POPUP_BORDER := ZRGB(8, 145, 178, 110);
    P_POPUP_SEL := ZRGB(224, 242, 254, 255);
    P_POPUP_HOVER := ZRGB(241, 245, 249, 255);

    P_OVERLAY := ZRGB(15, 23, 42, 86);
    P_SETTINGS_SHADOW := ZRGB(15, 23, 42, 28);
    P_SETTINGS_BG1 := ZRGB(255, 255, 255, 253);
    P_SETTINGS_BG2 := ZRGB(244, 249, 255, 253);
    P_SETTINGS_BORDER := ZRGB(8, 145, 178, 110);
    P_FIELD_BG := ZRGB(248, 250, 252, 255);
    P_FIELD_FOCUS_BG := ZRGB(255, 255, 255, 255);
    P_FIELD_BORDER := ZRGB(203, 213, 225, 255);
    P_FIELD_FOCUS_BORDER := ZRGB(8, 145, 178, 230);
    P_BROWSE_BG := ZRGB(241, 245, 249, 255);
    P_BROWSE_HOVER := ZRGB(224, 242, 254, 255);
    P_BROWSE_BORDER := ZRGB(203, 213, 225, 255);
    P_ENV_BG := ZRGB(241, 247, 255, 245);
    P_ENV_BORDER := ZRGB(148, 163, 184, 120);
    P_ENV_BORDER_HOVER := ZRGB(8, 145, 178, 180);
    P_PREP_BG := ZRGB(236, 254, 255, 250);
    P_PREP_HOVER := ZRGB(207, 250, 254, 255);
    P_PREP_BORDER := ZRGB(8, 145, 178, 160);
    P_SETCANCEL_BG := ZRGB(241, 245, 249, 255);
    P_SETCANCEL_HOVER := ZRGB(226, 232, 240, 255);
    P_SETCANCEL_BORDER := ZRGB(203, 213, 225, 255);
    P_TOAST_SHADOW := ZRGB(15, 23, 42, 20);
    P_TOAST_BG1 := ZRGB(255, 255, 255, 252);
    P_TOAST_BG2 := ZRGB(248, 250, 252, 252);

    P_VERSION_BG := ZRGB(14, 116, 144, 18);
    P_VERSION_BORDER := ZRGB(14, 116, 144, 80);
    P_TOGGLE_BG := ZRGB(255, 255, 255, 235);
    P_TOGGLE_BORDER := ZRGB(203, 213, 225, 230);
    P_TOGGLE_HOVER := ZRGB(224, 242, 254, 255);
    P_TOGGLE_ACTIVE_BG := ZRGB(255, 255, 255, 255);
    P_TOGGLE_ACTIVE_BORDER := ZRGB(8, 145, 178, 130);
  end;
end;

function R(X, Y, W, H: Single): TZRectF;
begin
  Result.X := X;
  Result.Y := Y;
  Result.W := W;
  Result.H := H;
end;

function Hit(const A: TZRectF; X, Y: Integer): Boolean;
begin
  Result := (X >= A.X) and (X <= A.X + A.W) and (Y >= A.Y) and (Y <= A.Y + A.H);
end;

function IfThenZ(Cond: Boolean; A, B: TZColor): TZColor;
begin
  if Cond then
    Result := A
  else
    Result := B;
end;

function IfThenF(Cond: Boolean; A, B: Single): Single;
begin
  if Cond then
    Result := A
  else
    Result := B;
end;

function IfThenStrUI(const Cond: Boolean; const A, B: string): string;
begin
  if Cond then
    Result := A
  else
    Result := B;
end;

function ZMinF(A, B: Single): Single; inline;
begin
  if A < B then
    Result := A
  else
    Result := B;
end;

function ZMaxF(A, B: Single): Single; inline;
begin
  if A > B then
    Result := A
  else
    Result := B;
end;

function KindLabel(const Kind: string): string;
begin
  if Kind = 'demo' then
    Result := '演示'
  else if Kind = 'repo' then
    Result := '仓库'
  else if Kind = 'model' then
    Result := '模型'
  else if Kind = 'knowledge' then
    Result := '知识'
  else if Kind = 'project' then
    Result := '项目'
  else if Kind = 'update' then
    Result := '动态'
  else
    Result := Kind;
end;

function KindShort(const Kind: string): string;
begin
  if Kind = 'demo' then
    Result := '演'
  else if Kind = 'repo' then
    Result := '仓'
  else if Kind = 'model' then
    Result := '模'
  else if Kind = 'knowledge' then
    Result := '知'
  else if Kind = 'project' then
    Result := '项'
  else if Kind = 'update' then
    Result := '动'
  else
    Result := '·';
end;

function KindColor(const Kind: string): TZColor;
begin
  if Kind = 'demo' then
    Result := C_CYAN
  else if Kind = 'repo' then
    Result := C_BLUE
  else if Kind = 'model' then
    Result := C_VIOLET
  else if Kind = 'knowledge' then
    Result := C_AMBER
  else if Kind = 'project' then
    Result := C_GREEN
  else if Kind = 'update' then
    Result := C_PINK
  else
    Result := C_MUTED;
end;

function KindSubtitle(Item: TSearchItem): string;
begin
  if Item.Kind = 'demo' then
    Result := '演示 · ' + Item.Category + ' · ' + Item.RepoId
  else if Item.Kind = 'repo' then
    Result := '仓库 · ' + Item.Category + ' · ' + Item.Language
  else if Item.Kind = 'model' then
    Result := '模型 · ' + Item.Task
  else if Item.Kind = 'knowledge' then
    Result := '知识 · ' + Item.Category
  else if Item.Kind = 'project' then
    Result := '站点项目 · ' + Item.Category
  else if Item.Kind = 'update' then
    Result := '动态 · ' + Item.EventDate + ' · ' + Item.EventTag
  else
    Result := KindLabel(Item.Kind);
end;

function StatusColorFor(const Hint: string): TZColor;
begin
  if (Pos('就绪', Hint) > 0) or (Pos('可运行', Hint) > 0) or (Pos('已下载', Hint) > 0) or
     (Pos('本机 Demo', Hint) > 0) or (Pos('本地知识', Hint) > 0) or (Hint = '已启动') then
    Result := C_GREEN
  else if Pos('★', Hint) > 0 then
    Result := C_GOLD
  else if (Pos('需下载', Hint) > 0) or (Pos('未', Hint) > 0) then
    Result := C_AMBER
  else
    Result := C_CYAN;
end;

function ReadTailFile(const FileName: string; MaxBytes: Integer): string;
var
  FS: TFileStream;
  N, StartPos: Int64;
begin
  Result := '';
  if (Trim(FileName) = '') or (not FileExists(FileName)) then
    Exit;
  try
    FS := TFileStream.Create(FileName, fmOpenRead or fmShareDenyNone);
    try
      N := FS.Size;
      if N <= 0 then
        Exit;
      StartPos := N - MaxBytes;
      if StartPos < 0 then
        StartPos := 0;
      FS.Seek(StartPos, soBeginning);
      SetLength(Result, N - StartPos);
      FS.ReadBuffer(Result[1], Length(Result));
    finally
      FS.Free;
    end;
  except
    Result := '';
  end;
end;

function LastNonEmptyLine(const Value: string): string;
var
  Lines: TStringList;
  I: Integer;
  L: string;
begin
  Result := '';
  Lines := TStringList.Create;
  try
    Lines.Text := Value;
    for I := Lines.Count - 1 downto 0 do
    begin
      L := Trim(Lines[I]);
      if L <> '' then
      begin
        if Length(L) > 96 then
          L := Copy(L, 1, 93) + '...';
        Exit(L);
      end;
    end;
  finally
    Lines.Free;
  end;
end;

function PrevUTF8Pos(const S: string; Pos: Integer): Integer;
begin
  Result := Pos - 1;
  while (Result > 0) and ((Ord(S[Result]) and $C0) = $80) do
    Dec(Result);
end;

function NextUTF8Pos(const S: string; Pos: Integer): Integer;
begin
  Result := Pos + 1;
  while (Result <= Length(S)) and ((Ord(S[Result]) and $C0) = $80) do
    Inc(Result);
end;

function FormatElapsed(StartTick: QWord): string;
var
  Sec: Int64;
begin
  if StartTick = 0 then
    Exit('00:00');
  Sec := (GetTickCount64 - StartTick) div 1000;
  if Sec < 0 then
    Sec := 0;
  Result := Format('%.2d:%.2d', [Sec div 60, Sec mod 60]);
end;

function ShortenForDisplay(const S: string; MaxLen: Integer): string;
begin
  Result := Trim(StringReplace(StringReplace(S, #13, ' ', [rfReplaceAll]), #10, ' ', [rfReplaceAll]));
  if UTF8Length(Result) > MaxLen then
    Result := UTF8Copy(Result, 1, MaxLen - 1) + '…';
end;

constructor TZStudioMainForm.Create(AOwner: TComponent);
var
  Imported, Skipped: Integer;
  Err: string;
begin
  inherited Create(AOwner);
  BorderStyle := bsSizeable;
  Position := poScreenCenter;
  ClientWidth := 1280;
  ClientHeight := 860;
  Constraints.MinWidth := 1080;
  Constraints.MinHeight := 720;
  Caption := 'Z-Studio 2.8 · Z 系本地体验启动器';
  DoubleBuffered := True;
  KeyPreview := True;
  Font.Name := 'Microsoft YaHei UI';
  Font.Height := -16;
  Color := clBlack;

  FSurface := TZSurface.Create;
  FCategories := TStringList.Create;
  FSmokeErrors := TStringList.Create;
  FSearchText := '';
  FSearchCaret := 0;
  FActiveEdit := 0;
  FKindIndex := 0;
  FCategoryIndex := 0;
  FSelectedIndex := -1;
  FListScroll := 0;
  FDetailScroll := 0;
  FDetailContentH := 0;
  FDetailViewH := 0;
  FPopupCategory := False;
  FPopupScroll := 0;
  FSettingIndex := -1;
  FBusy := False;
  FWorker := nil;
  FDepsOpen := False;
  FDepsTab := 0;
  FDepsSelAsset := 0;
  FDepsPreferredSource := 'auto';
  FDepsProjectPath := '';
  FDepsPythonVersion := '';
  FDepsUrl := '';
  FDepsToProject := False;
  FDepsResultText := '';
  FDepsResultOk := False;
  FDepsResultIsError := False;
  FDepsProjectIdx := -1;
  FDepsProjectPaths := TStringList.Create;
  FDepsProjectNames := TStringList.Create;
  FDepsItemMapCount := 0;
  FLastActivity := '就绪';
  FToastText := '';
  FToastUntil := 0;
  FSmokeMode := (GOptions.Mode = zmSmoke);
  FWizardOpen := False;
  FResultOpen := False;
  FLastIntegrationOk := False;
  FWizardName := '';
  FWizardProjectDir := '';
  FWizardRepoDir := '';
  FWizardRepoId := '';
  FWizardRepoName := '';
  FWizardRepoIds := TStringList.Create;
  FWizardRepoTitles := TStringList.Create;
  FSmokeStep := 0;
  FSmokeFinished := False;
  FSmokeExitCode := 0;
  FSmokeSettingsOpened := False;
  FSmokeThemeToggled := False;
  FSmokeRunHintOk := False;
  FSmokeSourceToggled := False;
  FSmokeBundleHintOk := False;
  FDownloadSource := GDownloadSource;
  if FDownloadSource = '' then
    FDownloadSource := 'github';
  if Trim(GPipMirrorChoice) = '' then
    GPipMirrorChoice := LoadPipMirrorPreference
  else
    GPipMirrorChoice := NormalizePipMirrorChoice(GPipMirrorChoice);
  FSelectedModelId := '';
  FTaskStageCode := 0;
  FTaskRatePct := 0;
  FTaskLastPercent := 0;
  FTaskLastRateTick := 0;
  FReadyCache := TStringList.Create;
  FPrimaryHint := '';
  FPrimaryHintKind := 0;
  ApplyThemePalette((not FSmokeMode) and (LoadThemePreference = 'light'));
  FLoading := True;
  try
    FDbFile := EnsureDatabase(GOptions);
    FStore := TZStudioStore.Create(FDbFile);
    FPaths := ResolvePaths(GOptions);
    if Trim(FPaths.KnowledgeRoot) <> '' then
      FStore.ImportKnowledgeDir(FPaths.KnowledgeRoot, Imported, Skipped, Err);
    RebuildCategories('');
    RefreshStats;
    FLoading := False;
    ApplySearch;
  except
    on E: Exception do
    begin
      FLoading := False;
      FLastActivity := '数据库初始化失败：' + E.Message;
      if FSmokeMode then
        FSmokeErrors.Add('init: ' + E.Message);
    end;
  end;
  UpdateLayout;
  InitTimers;
  BindEvents;
end;

procedure TZStudioMainForm.BindEvents;
begin
  OnPaint := @DoPaint;
  OnResize := @DoResize;
  OnMouseDown := @DoMouseDown;
  OnMouseMove := @DoMouseMove;
  OnMouseUp := @DoMouseUp;
  OnMouseWheel := @DoMouseWheel;
  OnKeyDown := @DoKeyDown;
  OnUTF8KeyPress := @DoUTF8KeyPress;
  OnShow := @DoShow;
  OnDestroy := @DoDestroy;
end;

procedure TZStudioMainForm.InitTimers;
begin
  tmrPoll := TTimer.Create(Self);
  tmrPoll.Enabled := False;
  tmrPoll.Interval := 120;
  tmrPoll.OnTimer := @DoPollTimer;

  tmrAnim := TTimer.Create(Self);
  tmrAnim.Enabled := False;
  tmrAnim.Interval := 40;
  tmrAnim.OnTimer := @DoAnimTimer;

  tmrAuto := TTimer.Create(Self);
  tmrAuto.Enabled := False;
  tmrAuto.Interval := 750;
  tmrAuto.OnTimer := @DoAutoTimer;
end;

procedure TZStudioMainForm.UpdateLayout;
var
  W, H, I, X, SearchW, ChipW: Integer;
  Compact: Boolean;
  BodyTop, BodyBottom, LeftW, RightX, RightW: Integer;
  CardX, CardY, CardW, CardH, RowY: Integer;
begin
  W := ClientWidth;
  H := ClientHeight;
  if W < 100 then
    W := 1280;
  if H < 100 then
    H := 860;

  Compact := W < 1280;
  if Compact then
  begin
    SearchW := W - 836;
    if SearchW < 224 then
      SearchW := 224;
  end
  else
    SearchW := W - 760;
  if SearchW > 340 then
    SearchW := 340;
  FRectSearch := R(20, 106, SearchW, 38);
  FRectClear := R(FRectSearch.X + FRectSearch.W - 32, FRectSearch.Y + 7, 24, 24);

  X := 20 + SearchW + 14;
  for I := 0 to 6 do
  begin
    if I = 0 then
      ChipW := 48
    else
      ChipW := 52;
    if Compact then
    begin
      if I = 0 then
        ChipW := 40
      else
        ChipW := 44;
    end;
    FRectChips[I] := R(X, 108, ChipW, 34);
    if Compact then
      Inc(X, ChipW + 4)
    else
      Inc(X, ChipW + 6);
  end;
  if Compact then
    FRectCategory := R(X + 2, 108, 104, 34)
  else
    FRectCategory := R(X + 2, 108, 118, 34);
  FRectSettings := R(W - 20 - 38, 108, 38, 34);
  if Compact then
  begin
    FRectSync := R(FRectSettings.X - 8 - 90, 108, 90, 34);
    FRectShare := R(FRectSync.X - 8 - 84, 108, 84, 34);
    FRectAccess := R(FRectShare.X - 8 - 86, 108, 86, 34);
  end
  else
  begin
    FRectSync := R(FRectSettings.X - 8 - 98, 108, 98, 34);
    FRectShare := R(FRectSync.X - 8 - 92, 108, 92, 34);
    FRectAccess := R(FRectShare.X - 8 - 96, 108, 96, 34);
  end;

  BodyTop := 156;
  BodyBottom := H - 30;
  if FBusy then
    Dec(BodyBottom, 132);
  if BodyBottom < BodyTop + 260 then
    BodyBottom := BodyTop + 260;
  LeftW := Round(W * 0.425) - 20;
  RightX := 20 + LeftW + 14;
  RightW := W - 20 - RightX;
  FRectListCard := R(20, BodyTop, LeftW, BodyBottom - BodyTop);
  FRectDetailCard := R(RightX, BodyTop, RightW, BodyBottom - BodyTop);
  if (FSelected <> nil) and ((FSelected.Kind = 'demo') or (FSelected.Kind = 'repo')) then
    FRectSource := R(RightX + RightW - 20 - 132, BodyTop + 48, 132, 26)
  else
    FRectSource := R(0, 0, 0, 0);

  FRectTheme := R(280, 27, 114, 28);
  FRectThemeDark := R(284, 30, 51, 22);
  FRectThemeLight := R(337, 30, 52, 22);
  FRectDeps := R(402, 26, 72, 30);

  RowY := Round(FRectDetailCard.Y + FRectDetailCard.H) - 66;
  FRectPrimary := R(FRectDetailCard.X + 22, RowY + 12, 122, 40);
  X := Round(FRectPrimary.X + FRectPrimary.W + 8);
  if (FSelected <> nil) and (FSelected.Kind = 'demo') then
  begin
    FRectRunHint := R(X, RowY + 12, 124, 40);
    Inc(X, 124 + 8);
  end
  else
    FRectRunHint := R(X, RowY + 12, 0, 0);
  FRectSecondary := R(X, RowY + 12, 102, 40);
  FRectOpenFolder := R(FRectSecondary.X + FRectSecondary.W + 8, RowY + 12, 76, 40);
  FRectOpenUrl := R(FRectOpenFolder.X + FRectOpenFolder.W + 8, RowY + 12, 81, 40);

  FRectTaskCancel := R(W - 20 - 78, H - 30 - 132 + 40, 70, 28);

  CardW := 700;
  CardH := 680;
  if CardW > W - 40 then
    CardW := W - 40;
  if CardH > H - 40 then
    CardH := H - 40;
  CardX := (W - CardW) div 2;
  CardY := (H - CardH) div 2;
  FRectSettingsCard := R(CardX, CardY, CardW, CardH);
  for I := 0 to 6 do
  begin
    FRectSettingsFields[I] := R(CardX + 28, CardY + 104 + I * 53, CardW - 28 - 26 - 72, 34);
    FRectSettingsBrowse[I] := R(FRectSettingsFields[I].X + FRectSettingsFields[I].W + 8,
      CardY + 104 + I * 53, 64, 34);
  end;
  FRectSettingsPrepare := R(CardX + CardW - 28 - 14 - 132, CardY + 468 + (112 - 34) div 2, 132, 34);
  FRectSettingsMirror := R(CardX + CardW - 28 - 208, CardY + 16, 208, 30);
  FRectSettingsCancel := R(CardX + CardW - 28 - 112 - 12 - 92, CardY + CardH - 58, 92, 38);
  FRectSettingsSave := R(CardX + CardW - 28 - 112, CardY + CardH - 58, 112, 38);

  FRectPopup := R(FRectCategory.X, FRectCategory.Y + FRectCategory.H + 6,
    Max(180, Round(FRectCategory.W)), 300);
  FPopupItemsTop := 8;
  FPopupVisibleRows := (300 - 16) div 34;

  { project integration wizard layout }
  CardW := 860;
  CardH := 620;
  if CardW > W - 40 then
    CardW := W - 40;
  if CardH > H - 40 then
    CardH := H - 40;
  CardX := (W - CardW) div 2;
  CardY := (H - CardH) div 2;
  FRectWizardCard := R(CardX, CardY, CardW, CardH);
  RightX := CardW - 56 - 286 - 22; { left column width at 860 -> 496 }
  if RightX < 360 then
    RightX := 360;
  for I := 0 to 2 do
  begin
    if I = 0 then
    begin
      FRectWizardFields[I] := R(CardX + 28, CardY + 136, RightX, 36);
      FRectWizardBrowse[I] := R(0, 0, 0, 0);
    end
    else
    begin
      FRectWizardFields[I] := R(CardX + 28, CardY + 136 + I * 76, RightX - 72, 36);
      FRectWizardBrowse[I] := R(FRectWizardFields[I].X + FRectWizardFields[I].W + 8,
        CardY + 136 + I * 76, 64, 36);
    end;
  end;
  FRectWizardRepoPanel := R(CardX + 28 + RightX + 22, CardY + 136, CardW - 56 - RightX - 22, 326);
  FRectWizardGo := R(CardX + CardW - 28 - 150, CardY + CardH - 56, 150, 40);
  FRectWizardCancel := R(FRectWizardGo.X - 10 - 88, CardY + CardH - 55, 88, 38);

  { integration success result layout }
  CardW := 780;
  CardH := 560;
  if CardW > W - 40 then
    CardW := W - 40;
  if CardH > H - 40 then
    CardH := H - 40;
  CardX := (W - CardW) div 2;
  CardY := (H - CardH) div 2;
  FRectResultCard := R(CardX, CardY, CardW, CardH);
  RowY := CardY + CardH - 58;
  FRectResultOpen := R(CardX + 28, RowY, 128, 40);
  FRectResultCopy := R(FRectResultOpen.X + FRectResultOpen.W + 8, RowY, 128, 40);
  FRectResultAgain := R(FRectResultCopy.X + FRectResultCopy.W + 8, RowY, 136, 40);
  FRectResultDone := R(CardX + CardW - 28 - 100, RowY, 100, 40);
end;

procedure TZStudioMainForm.DoResize(Sender: TObject);
begin
  UpdateLayout;
  ClampListScroll;
  Invalidate;
end;

procedure TZStudioMainForm.DoShow(Sender: TObject);
begin
  UpdateLayout;
  if (FResults <> nil) and (FResults.Count > 0) and (FSelected = nil) then
  begin
    FSelectedIndex := 0;
    ShowSelected;
  end;
  if FSmokeMode then
    StartSmoke;
  Invalidate;
end;

procedure TZStudioMainForm.DoDestroy(Sender: TObject);
begin
  if tmrPoll <> nil then
    tmrPoll.Enabled := False;
  if tmrAnim <> nil then
    tmrAnim.Enabled := False;
  if tmrAuto <> nil then
    tmrAuto.Enabled := False;
  if FWorker <> nil then
  begin
    if not FWorker.Done then
    begin
      FWorker.RequestCancel;
      FWorker.Terminate;
    end;
    FWorker.WaitFor;
    FreeAndNil(FWorker);
  end;
  FreeAndNil(FSelected);
  if FResults <> nil then
  begin
    while FResults.Count > 0 do
    begin
      TObject(FResults[0]).Free;
      FResults.Delete(0);
    end;
    FreeAndNil(FResults);
  end;
  FreeAndNil(FCategories);
  FreeAndNil(FReadyCache);
  FreeAndNil(FWizardRepoIds);
  FreeAndNil(FWizardRepoTitles);
  FreeAndNil(FDepsProjectPaths);
  FreeAndNil(FDepsProjectNames);
  FreeAndNil(FSmokeErrors);
  FStore.Free;
  FSurface.Free;
end;

{ ---------------------------------------------------------------------------
  Data / search model
  --------------------------------------------------------------------------- }

function TZStudioMainForm.KindCodeForChip(Idx: Integer): string;
begin
  case Idx of
    1: Result := 'demo';
    2: Result := 'repo';
    3: Result := 'model';
    4: Result := 'knowledge';
    5: Result := 'project';
    6: Result := 'update';
  else
    Result := '';
  end;
end;

procedure TZStudioMainForm.RebuildCategories(const Kind: string);
var
  Cats: TStringList;
begin
  if FStore = nil then
    Exit;
  Cats := FStore.GetCategories(Kind);
  try
    FCategories.Assign(Cats);
  finally
    Cats.Free;
  end;
  FCategoryIndex := 0;
  FPopupScroll := 0;
end;

function TZStudioMainForm.CurrentCategory: string;
begin
  Result := '';
  if (FCategoryIndex > 0) and (FCategoryIndex <= FCategories.Count) then
    Result := FCategories[FCategoryIndex - 1];
end;

procedure TZStudioMainForm.RefreshStats;
var
  C: TZStudioCounts;
begin
  if FStore = nil then
    Exit;
  FStore.LoadCounts(C);
  FCountRepos := C.Repos;
  FCountDemos := C.Demos;
  FCountModels := C.Models;
  FCountKnowledge := C.Knowledge;
  FCountProjects := C.Projects;
  FCountUpdates := C.Updates;
  FSmokeRepos := C.Repos;
  FSmokeDemos := C.Demos;
  FSmokeModels := C.Models;
  FSmokeKnowledge := C.Knowledge;
  FSmokeProjects := C.Projects;
  FSmokeUpdates := C.Updates;
end;

procedure TZStudioMainForm.SetKindIndex(Idx: Integer);
begin
  if (Idx < 0) or (Idx > 6) then
    Idx := 0;
  FKindIndex := Idx;
  RebuildCategories(KindCodeForChip(Idx));
  ApplySearch;
  Invalidate;
end;

procedure TZStudioMainForm.ApplySearch;
var
  K, Cat: string;
  I: Integer;
  It: TSearchItem;
begin
  if FLoading or (FStore = nil) then
    Exit;
  if FReadyCache <> nil then
    FReadyCache.Clear;
  K := KindCodeForChip(FKindIndex);
  Cat := CurrentCategory;
  if FResults <> nil then
  begin
    while FResults.Count > 0 do
    begin
      TObject(FResults[0]).Free;
      FResults.Delete(0);
    end;
    FResults.Free;
    FResults := nil;
  end;
  try
    FLoading := True;
    FResults := FStore.Search(FSearchText, K, Cat, 300, FTotal);
  finally
    FLoading := False;
  end;
  FListScroll := 0;
  FDetailScroll := 0;
  if FResults.Count > 0 then
  begin
    FSelectedIndex := 0;
    ShowSelected;
  end
  else
  begin
    FSelectedIndex := -1;
    ShowEmptyDetail;
  end;
  if FSelected <> nil then
    FLastActivity := '就绪'
  else if FResults.Count = 0 then
    FLastActivity := '没有匹配的结果';
  Invalidate;
end;

procedure TZStudioMainForm.ShowEmptyDetail;
begin
  FreeAndNil(FSelected);
  FDetailKind := '条目详情';
  FDetailTitle := '没有匹配的条目';
  FDetailSubtitle := '调整关键词、类型或分类后重试。';
  FDetailStatus := '';
  FDetailImage := '';
  FDetailText := '';
  FDetailContentH := 0;
  FDetailScroll := 0;
  FSelExePath := '';
  FSelRepoPath := '';
  FSelModelPath := '';
  FPrimaryEnabled := False;
  FSecondaryEnabled := False;
  FOpenFolderEnabled := False;
  FOpenUrlEnabled := False;
  FPrimaryCaption := '一键运行';
  FPrimaryHint := '';
  FPrimaryHintKind := 0;
  FSecondaryCaption := '辅助操作';
  FOpenFolderCaption := '打开目录';
  FOpenUrlCaption := '打开链接';
  UpdateLayout;
  Invalidate;
end;

procedure TZStudioMainForm.ShowSelected;
var
  Base, Full: TSearchItem;
begin
  if (FStore = nil) or (FResults = nil) or (FSelectedIndex < 0) or (FSelectedIndex >= FResults.Count) then
    Exit;
  Base := TSearchItem(FResults[FSelectedIndex]);
  Full := FStore.GetItem(Base.Kind, Base.Id);
  if Full = nil then
    Exit;
  FreeAndNil(FSelected);
  FSelected := Full;
  FDetailScroll := 0;
  UpdateDetail;
  Invalidate;
end;

function TZStudioMainForm.RepoPathFor(const RepoId: string): string;
begin
  Result := '';
  if (Trim(RepoId) = '') or (Trim(FPaths.InstallRoot) = '') then
    Exit;
  Result := IncludeTrailingPathDelimiter(ExpandFileName(FPaths.InstallRoot)) + SafeFileComponent(RepoId);
end;

function TZStudioMainForm.ModelPathFor(const ModelId: string): string;
var
  Slash: Integer;
  OwnerPart, NamePart: string;
begin
  Result := '';
  if (Trim(ModelId) = '') or (Trim(FPaths.ModelsRoot) = '') then
    Exit;
  Slash := Pos('/', ModelId);
  if Slash > 0 then
  begin
    OwnerPart := Copy(ModelId, 1, Slash - 1);
    NamePart := Copy(ModelId, Slash + 1, MaxInt);
  end
  else
  begin
    OwnerPart := ModelId;
    NamePart := ModelId;
  end;
  Result := IncludeTrailingPathDelimiter(ExpandFileName(FPaths.ModelsRoot)) +
    SafeFileComponent(OwnerPart) + PathDelim + SafeFileComponent(NamePart);
end;

function TZStudioMainForm.ItemReadyCached(Item: TSearchItem): Boolean;
var
  Key, Val: string;
  Ready: Boolean;
begin
  if Item = nil then
    Exit(False);
  Key := Item.Kind + '|' + Item.Id;
  Val := '';
  if FReadyCache <> nil then
    Val := FReadyCache.Values[Key];
  if Val = '1' then
    Exit(True);
  if Val = '0' then
    Exit(False);
  if Item.Kind = 'demo' then
    Ready := Trim(ResolveDemoExe(Item.ExeRel, Item.ExeName, Item.RepoId, FPaths)) <> ''
  else if Item.Kind = 'repo' then
    Ready := DirectoryExists(RepoPathFor(Item.Id))
  else if Item.Kind = 'model' then
    Ready := DirectoryExists(ModelPathFor(Item.Id))
  else
    Ready := True;
  if FReadyCache <> nil then
  begin
    if Ready then
      FReadyCache.Values[Key] := '1'
    else
      FReadyCache.Values[Key] := '0';
  end;
  Result := Ready;
end;

function TZStudioMainForm.RowToneFor(Item: TSearchItem): Integer;
begin
  if Item = nil then
    Exit(2);
  if Item.Kind = 'demo' then
  begin
    if ItemReadyCached(Item) then
      Result := 0
    else
      Result := 1;
  end
  else if (Item.Kind = 'repo') or (Item.Kind = 'model') then
  begin
    if ItemReadyCached(Item) then
      Result := 2
    else
      Result := 1;
  end
  else
    Result := 2;
end;

procedure TZStudioMainForm.SetThemeLight(ALight: Boolean; Persist: Boolean);
begin
  if GThemeLight <> ALight then
    ApplyThemePalette(ALight);
  if Persist and (not FSmokeMode) then
    if GThemeLight then
      SaveThemePreference('light')
    else
      SaveThemePreference('dark');
  Invalidate;
end;

procedure TZStudioMainForm.ToggleTheme;
begin
  SetThemeLight(not GThemeLight, True);
end;

function TZStudioMainForm.LocalHintFor(Item: TSearchItem): string;
begin
  Result := '';
  if Item.Kind = 'demo' then
  begin
    if ItemReadyCached(Item) then
      Result := '可运行'
    else
      Result := '需下载';
  end
  else if Item.Kind = 'repo' then
  begin
    if ItemReadyCached(Item) then
      Result := '已下载'
    else
      Result := '需下载';
  end
  else if Item.Kind = 'model' then
  begin
    if ItemReadyCached(Item) then
      Result := '已下载'
    else
      Result := '需下载';
  end
  else if Item.Kind = 'knowledge' then
  begin
    if Item.Category = '本地知识' then
      Result := '本地知识'
    else
      Result := '可查询';
  end
  else if Item.Kind = 'project' then
  begin
    if Trim(Item.LocalStatus) <> '' then
      Result := '★ ' + Item.LocalStatus
    else
      Result := '站点项目';
  end
  else if Item.Kind = 'update' then
  begin
    if Trim(Item.LocalStatus) <> '' then
      Result := Item.LocalStatus
    else
      Result := '站点动态';
  end;
end;

function TZStudioMainForm.ModelReadyFor(const ModelId: string): Boolean;
begin
  Result := False;
  if Trim(ModelId) = '' then
    Exit;
  Result := FileExists(IncludeTrailingPathDelimiter(ModelPathFor(ModelId)) + '.zstudio-ready');
end;

function TZStudioMainForm.RecommendedModelFor(const Item: TSearchItem): string;
begin
  Result := '';
  if Item = nil then
    Exit;
  if (Item.Kind = 'demo') or (Item.Kind = 'repo') then
    Result := FStore.RecommendedModelForRepo(Item.RepoId);
end;

procedure TZStudioMainForm.ToggleDownloadSource;
begin
  if FDownloadSource = 'gitee' then
    FDownloadSource := 'github'
  else
    FDownloadSource := 'gitee';
  GDownloadSource := FDownloadSource;
  if not FSmokeMode then
    SaveDownloadSource(FDownloadSource);
  FSmokeSourceToggled := True;
  if FDownloadSource = 'gitee' then
    Notify('下载源已切换为 Gitee，优先从 Gitee 拉取项目和 ZIP', 1)
  else
    Notify('下载源已切换为 GitHub，优先从 GitHub 拉取项目', 1);
  if FSelected <> nil then
    UpdateDetail;
end;

function TZStudioMainForm.BuildDetailText(Item: TSearchItem): string;
var
  L: TStringList;
  Slash: Integer;
  I: Integer;
  OwnerPart, NamePart: string;
begin
  L := TStringList.Create;
  try
    if Item.Kind = 'demo' then
    begin
      L.Add('简介：' + Item.Summary);
      L.Add('');
      L.Add('面向问题：' + Item.Problem);
      L.Add('适用场景：' + Item.Scenarios);
      L.Add('输入输出：' + Item.InputOutput);
      L.Add('依赖：' + Item.Dependencies);
      if Item.RequiresLocalService then
        L.Add('本地服务：需要先启动项目自带的服务进程')
      else
        L.Add('本地服务：不需要额外本地服务');
      L.Add('所属仓库：' + Item.RepoId + '（' + Item.Url + '）');
      L.Add('可执行文件：' + Item.ExeRel);
      L.Add('启动路径：' + Item.ClickPath);
      L.Add('构建提示：' + Item.BuildHint);
      L.Add('登记状态：' + Item.Status);
      if FSelExePath <> '' then
        L.Add('本机可执行文件：已在本机 Demo 根找到（' + ExtractFileName(FSelExePath) + '）')
      else
        L.Add('本机可执行文件：未找到，需要先下载后运行；点“一键运行”会自动下载仓库、准备环境并启动。');
      if FSelectedModelId <> '' then
      begin
        L.Add('配套模型：' + FSelectedModelId);
        if ModelReadyFor(FSelectedModelId) then
          L.Add('模型状态：已下载，本机可直接启动体验')
        else
          L.Add('模型状态：尚未下载；点“一键运行”会自动把项目和配套模型一起下载，再准备环境启动。');
      end;
    end
    else if Item.Kind = 'repo' then
    begin
      L.Add('简介：' + Item.Summary);
      L.Add('');
      L.Add(Format('分类：%s；语言：%s；许可：%s', [Item.Category, Item.Language, Item.License]));
      if Item.HasCode then
        L.Add(Format('代码规模：约 %d 行代码，%d 个代码文件', [Item.CodeLines, Item.DownloadCount]))
      else
        L.Add('代码规模：空项目 / 占位仓库');
      if Item.SizeMb > 0 then
        L.Add(Format('仓库体积：约 %.1f MB', [Item.SizeMb]));
      L.Add('GitHub：' + Item.Url);
      L.Add('Gitee：' + Item.GiteeUrl);
      L.Add(Format('已登记 Demo：%d 个；关联 ModelScope 模型：%d 个', [Item.RepoCount, Item.ModelCount]));
      if Item.PrimaryDemoId <> '' then
        L.Add('代表 Demo：' + Item.PrimaryDemoId + '（点“运行代表 Demo”即可启动）');
      L.Add('构建提示：' + Item.BuildHint);
      if DirectoryExists(FSelRepoPath) then
        L.Add('本机仓库目录：已下载（' + Item.Id + '）')
      else
        L.Add('本机仓库目录：未下载');
      if FSelectedModelId <> '' then
      begin
        L.Add('配套模型：' + FSelectedModelId);
        if ModelReadyFor(FSelectedModelId) then
          L.Add('模型状态：已下载；点“项目+模型”可更新项目或只下载模型。')
        else
          L.Add('模型状态：尚未下载；点“项目+模型”一次下载项目与配套模型，也可点“下载配套模型”。');
      end;
      if Item.Archived then
        L.Add('仓库状态：已归档只读');
    end
    else if Item.Kind = 'model' then
    begin
      L.Add('简介：' + Item.Summary);
      L.Add('');
      L.Add('ModelScope 仓库：' + Item.Id);
      L.Add(Format('任务方向：%s；可见性：%s；许可：%s', [Item.Task, Item.Visibility, Item.License]));
      if Item.ProjectId <> '' then
        L.Add('关联开源项目：' + Item.ProjectId)
      else
        L.Add('关联开源项目：未指定（通用模型仓）');
      L.Add(Format('下载量：%d；点赞：%d', [Item.Downloads, Item.Likes]));
      L.Add('页面：' + Item.Url);
      Slash := Pos('/', Item.Id);
      if Slash > 0 then
      begin
        OwnerPart := Copy(Item.Id, 1, Slash - 1);
        NamePart := Copy(Item.Id, Slash + 1, MaxInt);
      end
      else
      begin
        OwnerPart := Item.Id;
        NamePart := Item.Id;
      end;
      L.Add('下载命令：modelscope download --model ' + Item.Id + ' --local-dir <模型目录>' + PathDelim + Item.Id);
      L.Add('本机模型目录：<模型目录>' + PathDelim + Item.Id);
      if Item.Visibility <> 'public' then
        L.Add('提示：私有仓需要先在本机登录 ModelScope 并具备访问权限。');
      if DirectoryExists(FSelModelPath) then
        L.Add('本机状态：已下载到模型目录');
    end
    else if Item.Kind = 'knowledge' then
    begin
      L.Add('分类：' + Item.Category + '；来源：' + Item.Source);
      L.Add('');
      L.Add(Item.Body);
      L.Add('');
      L.Add('以上内容来自 Z-Studio 公开知识种子或本机导入的 Markdown 目录。');
    end
    else if Item.Kind = 'project' then
    begin
      L.Add('简介：' + Item.Summary);
      L.Add('');
      L.Add('分类：' + Item.Category + '；状态：' + Item.Status);
      if Item.Archived then
        L.Add('项目状态：已归档');
      if (Item.Language <> '') or (Item.License <> '') then
        L.Add(Format('语言：%s；许可：%s', [Item.Language, Item.License]));
      L.Add(Format('GitHub 统计：Stars %d；Forks %d；Open Issues %d',
        [Item.Stars, Item.Forks, Item.OpenIssues]));
      if Item.PushedDaysAgo >= 0 then
        L.Add(Format('最近推送：%s（%d 天前）', [Item.PushedAt, Item.PushedDaysAgo]))
      else if Item.PushedAt <> '' then
        L.Add('最近推送：' + Item.PushedAt);
      if Trim(Item.LatestRelease) <> '' then
      begin
        if Trim(Item.LatestReleaseAt) <> '' then
          L.Add('最新 Release：' + Item.LatestRelease + '（' + Item.LatestReleaseAt + '）')
        else
          L.Add('最新 Release：' + Item.LatestRelease);
        if Trim(Item.LatestReleaseUrl) <> '' then
          L.Add('Release 链接：' + Item.LatestReleaseUrl);
      end
      else
        L.Add('最新 Release：暂无');
      if Trim(Item.Topics) <> '' then
        L.Add('Topics：' + Item.Topics);
      L.Add('站点项目页：' + Item.Url);
      if Trim(Item.RepoUrl) <> '' then
        L.Add('GitHub 仓库：' + Item.RepoUrl);
      if Trim(Item.RepoLabel) <> '' then
        L.Add('相关链接：' + Item.RepoLabel);
      if Trim(Item.SiteUpdatedAt) <> '' then
        L.Add('数据来源：zpascal.net 站点数据同步（' + Item.SiteUpdatedAt + '）')
      else
        L.Add('数据来源：zpascal.net 站点数据同步');
      L.Add('');
      L.Add('本机体验：点击“打开项目页”查看能力详情与演示说明；点击“打开仓库”查看源码。');
    end
    else if Item.Kind = 'update' then
    begin
      L.Add('日期：' + Item.EventDate + '；标签：' + Item.EventTag);
      L.Add('来源：' + Item.Source);
      L.Add('');
      L.Add(Item.Summary);
      L.Add('');
      L.Add('链接：' + Item.Url);
      L.Add('');
      L.Add('这是来自 zpascal.net 站点的最新更新动态；点击“打开原文”在浏览器查看。');
    end
    else
      L.Add(Item.Summary);
    if ((Item.Kind = 'demo') or (Item.Kind = 'repo') or (Item.Kind = 'project')) and
      (Length(FDlChannels) > 0) then
    begin
      L.Add('');
      L.Add('一键下载通道（三套一键直链）：');
      for I := 0 to High(FDlChannels) do
        L.Add('· ' + FDlChannels[I].Caption + '：' + FDlChannels[I].Url);
      if (Item.Kind = 'demo') and (not SameText(Item.Id, 'z-chart-chart-dashboard')) then
        L.Add('说明：当前下载映射为 Z-Chart 快速体验包（含 285 十一宫格）；其他 Demo 可点“一键运行”自动下载仓库并定位或构建。');
    end;
    Result := L.Text;
  finally
    L.Free;
  end;
end;

procedure TZStudioMainForm.UpdateDetail;
var
  ImgPath, TmpTitle, HintStr: string;
  Slash: Integer;
begin
  if FSelected = nil then
    Exit;
  FSelExePath := '';
  FSelRepoPath := RepoPathFor(FSelected.RepoId);
  FSelModelPath := ModelPathFor(FSelected.Id);
  FSelectedModelId := RecommendedModelFor(FSelected);
  HintStr := LocalHintFor(FSelected);
  FDetailStatus := HintStr;
  FDetailImage := '';
  if Trim(FSelected.Image) <> '' then
  begin
    ImgPath := AssetPathFor(FDbFile, FSelected.Image);
    if (ImgPath <> '') and FileExists(ImgPath) then
      FDetailImage := ImgPath;
  end;
  FDlChannels := ResolveDownloadChannels(FSelected.Kind, FSelected.Id, FSelected.RepoId,
    FSelected.Product, FSelected.Url, FSelected.GiteeUrl, FSelected.LatestReleaseUrl,
    GOptions.SiteBase);
  if FSelected.Kind = 'demo' then
  begin
    FSelExePath := ResolveDemoExe(FSelected.ExeRel, FSelected.ExeName, FSelected.RepoId, FPaths);
    FDetailKind := '演示 Demo · ' + FSelected.Category + ' · ' + FSelected.RepoId;
    FDetailTitle := FSelected.Title;
    FDetailSubtitle := FSelected.RepoId + ' · ' + FSelected.ExeName;
    if FSelExePath <> '' then
    begin
      if (FSelectedModelId <> '') and (not ModelReadyFor(FSelectedModelId)) then
        FDetailStatus := '需下载模型'
      else
        FDetailStatus := '本机就绪';
    end
    else
      FDetailStatus := '需下载后运行';
  end
  else if FSelected.Kind = 'repo' then
  begin
    FDetailKind := '开源仓库 · ' + FSelected.Category + ' · ' + FSelected.Language;
    FDetailTitle := FSelected.Title;
    FDetailSubtitle := FSelected.Subtitle;
    if DirectoryExists(FSelRepoPath) then
    begin
      if (FSelectedModelId <> '') and (not ModelReadyFor(FSelectedModelId)) then
        FDetailStatus := '已下载 · 模型待下载'
      else
        FDetailStatus := '已下载';
    end
    else
      FDetailStatus := '可下载';
  end
  else if FSelected.Kind = 'model' then
  begin
    FDetailKind := 'ModelScope 模型 · ' + FSelected.Task + ' · ' + FSelected.Visibility;
    Slash := Pos('/', FSelected.Id);
    if Slash > 0 then
      TmpTitle := Copy(FSelected.Id, Slash + 1, MaxInt)
    else
      TmpTitle := FSelected.Id;
    FDetailTitle := TmpTitle;
    FDetailSubtitle := FSelected.Subtitle;
    if DirectoryExists(FSelModelPath) then
      FDetailStatus := '已下载'
    else
      FDetailStatus := '可下载';
  end
  else if FSelected.Kind = 'project' then
  begin
    FDetailKind := '站点项目 · ' + FSelected.Category + ' · ' + FSelected.Status;
    FDetailTitle := FSelected.Title;
    if FSelected.Stars > 0 then
      FDetailSubtitle := FSelected.Subtitle + ' · ★ ' + IntToStr(FSelected.Stars)
    else
      FDetailSubtitle := FSelected.Subtitle;
    FDetailStatus := HintStr;
  end
  else if FSelected.Kind = 'update' then
  begin
    FDetailKind := '更新动态 · ' + FSelected.EventTag;
    FDetailTitle := FSelected.Title;
    FDetailSubtitle := FSelected.EventDate + ' · ' + FSelected.Source;
  end
  else
  begin
    FDetailKind := '知识 · ' + FSelected.Category;
    FDetailTitle := FSelected.Title;
    FDetailSubtitle := FSelected.Summary;
    FDetailStatus := HintStr;
  end;
  FDetailText := BuildDetailText(FSelected);
  FDetailScroll := 0;
  UpdateButtons;
  UpdateLayout;
  if FSelected.Kind = 'demo' then
  begin
    if FSelExePath <> '' then
      FLastActivity := '本机已就绪：' + FSelected.ExeRel
    else
      FLastActivity := '本机未找到可执行文件；点“一键运行”将后台下载仓库并自动定位或构建。'
  end
  else if FSelected.Kind = 'repo' then
  begin
    if DirectoryExists(FSelRepoPath) then
      FLastActivity := '本机仓库已下载：' + FSelected.Id
    else
      FLastActivity := '点“一键下载仓库”拉取到本机安装目录。'
  end
  else if FSelected.Kind = 'model' then
    FLastActivity := '目标目录：<模型目录>' + PathDelim + FSelected.Id
  else if FSelected.Kind = 'project' then
    FLastActivity := '点“打开项目页”查看能力详情；点“打开仓库”打开源码。'
  else if FSelected.Kind = 'update' then
    FLastActivity := '点“打开原文”在浏览器查看这条更新。'
  else
    FLastActivity := '按 Enter 或“复制正文”可带走当前知识。';
end;

procedure TZStudioMainForm.UpdateButtons;
var
  Installed: Boolean;
begin
  if FSelected = nil then
  begin
    FPrimaryEnabled := False;
    FSecondaryEnabled := False;
    FOpenFolderEnabled := False;
    FOpenUrlEnabled := False;
    FShareEnabled := False;
    FPrimaryHint := '';
    FPrimaryHintKind := 0;
    Exit;
  end;
  FShareEnabled := (not FBusy) and (not FSharing);
  FPrimaryEnabled := not FBusy;
  FSecondaryEnabled := not FBusy;
  FOpenUrlEnabled := not FBusy;
  FOpenFolderEnabled := False;
  FPrimaryHint := '';
  FPrimaryHintKind := 0;
  FSecondaryCaption := '辅助操作';
  FOpenFolderCaption := '打开目录';
  FOpenUrlCaption := '打开链接';
  if FSelected.Kind = 'demo' then
  begin
    FPrimaryCaption := '一键运行';
    if (FSelectedModelId <> '') and (not ModelReadyFor(FSelectedModelId)) then
    begin
      if FSelExePath <> '' then
        FPrimaryHint := '需下载配套模型'
      else
        FPrimaryHint := '需下项目和模型';
      FPrimaryHintKind := 2;
    end
    else if FSelExePath <> '' then
    begin
      FPrimaryHint := '已就绪，可直接运行';
      FPrimaryHintKind := 1;
    end
    else
    begin
      FPrimaryHint := '需下载后才能运行';
      FPrimaryHintKind := 2;
    end;
    if FSelectedModelId <> '' then
      FSecondaryCaption := '下载模型'
    else
      FSecondaryCaption := '仅下载仓库';
    FSecondaryEnabled := (not FBusy) and (Trim(FSelected.RepoId) <> '');
    FOpenUrlCaption := '打开仓库';
    FOpenUrlEnabled := (not FBusy) and (Trim(FSelected.Url) <> '');
    if FSelExePath <> '' then
      FOpenFolderEnabled := not FBusy
    else
      FOpenFolderEnabled := (not FBusy) and DirectoryExists(FSelRepoPath);
  end
  else if FSelected.Kind = 'repo' then
  begin
    Installed := DirectoryExists(FSelRepoPath);
    if FSelectedModelId <> '' then
    begin
      if Installed then
        FPrimaryCaption := '更新+模型'
      else
        FPrimaryCaption := '项目+模型';
      FSecondaryCaption := '下载配套模型';
    end
    else
    begin
      if Installed then
        FPrimaryCaption := '更新仓库'
      else
        FPrimaryCaption := '一键下载仓库';
      FSecondaryCaption := '运行代表 Demo';
    end;
    FSecondaryEnabled := (not FBusy) and (Trim(FSelected.PrimaryDemoId) <> '');
    FOpenUrlCaption := '打开仓库';
    FOpenUrlEnabled := (not FBusy) and (Trim(FSelected.Url) <> '');
    FOpenFolderEnabled := (not FBusy) and Installed;
  end
  else if FSelected.Kind = 'model' then
  begin
    FPrimaryCaption := '一键下载模型';
    FSecondaryCaption := '复制命令';
    FOpenUrlCaption := '打开模型页';
    FOpenUrlEnabled := (not FBusy) and (Trim(FSelected.Url) <> '');
    FOpenFolderEnabled := (not FBusy) and DirectoryExists(FSelModelPath);
  end
  else if FSelected.Kind = 'knowledge' then
  begin
    FPrimaryCaption := '复制正文';
    FSecondaryCaption := '复制链接';
    FSecondaryEnabled := (not FBusy) and (Copy(Trim(FSelected.Url), 1, 4) = 'http');
    FOpenUrlCaption := '打开来源';
    FOpenUrlEnabled := (not FBusy) and (Copy(Trim(FSelected.Url), 1, 4) = 'http');
    FOpenFolderEnabled := False;
  end
  else if FSelected.Kind = 'project' then
  begin
    FPrimaryCaption := '打开项目页';
    FPrimaryEnabled := (not FBusy) and (Copy(Trim(FSelected.Url), 1, 4) = 'http');
    FSecondaryCaption := '复制项目链接';
    FSecondaryEnabled := (not FBusy) and (Copy(Trim(FSelected.Url), 1, 4) = 'http');
    FOpenUrlCaption := '打开仓库';
    FOpenUrlEnabled := (not FBusy) and (Copy(Trim(FSelected.RepoUrl), 1, 4) = 'http');
    FOpenFolderEnabled := False;
  end
  else if FSelected.Kind = 'update' then
  begin
    FPrimaryCaption := '打开原文';
    FPrimaryEnabled := (not FBusy) and (Copy(Trim(FSelected.Url), 1, 4) = 'http');
    FSecondaryCaption := '复制摘要';
    FSecondaryEnabled := (not FBusy) and (Trim(FSelected.Summary) <> '');
    FOpenUrlCaption := '复制链接';
    FOpenUrlEnabled := (not FBusy) and (Copy(Trim(FSelected.Url), 1, 4) = 'http');
    FOpenFolderEnabled := False;
  end;
end;

procedure TZStudioMainForm.SelectByKindId(const Kind, Id: string; out Found: Boolean);
var
  I: Integer;
  It: TSearchItem;
begin
  Found := False;
  if FResults = nil then
    Exit;
  for I := 0 to FResults.Count - 1 do
  begin
    It := TSearchItem(FResults[I]);
    if SameText(It.Kind, Kind) and (It.Id = Id) then
    begin
      FSelectedIndex := I;
      Found := True;
      Exit;
    end;
  end;
end;

function TZStudioMainForm.ListRowsTop: Integer;
begin
  Result := Round(FRectListCard.Y) + 64;
end;

function TZStudioMainForm.ListRowsHeight: Integer;
begin
  Result := Round(FRectListCard.Y + FRectListCard.H) - 12 - ListRowsTop;
end;

function TZStudioMainForm.MaxListScroll: Integer;
var
  ContentH: Integer;
begin
  Result := 0;
  if FResults = nil then
    Exit;
  ContentH := FResults.Count * 84 - 6;
  if ContentH > ListRowsHeight then
    Result := ContentH - ListRowsHeight
  else
    Result := 0;
end;

procedure TZStudioMainForm.ClampListScroll;
var
  M: Integer;
begin
  M := MaxListScroll;
  if FListScroll < 0 then
    FListScroll := 0;
  if FListScroll > M then
    FListScroll := M;
end;

procedure TZStudioMainForm.EnsureSelectedVisible;
var
  RowTop, RowBottom: Integer;
  H: Integer;
begin
  if FSelectedIndex < 0 then
    Exit;
  H := ListRowsHeight;
  RowTop := FSelectedIndex * 84;
  RowBottom := RowTop + 78;
  if RowTop < FListScroll then
    FListScroll := RowTop
  else if RowBottom > FListScroll + H then
    FListScroll := RowBottom - H;
  ClampListScroll;
end;

procedure TZStudioMainForm.SelectIndex(Idx: Integer);
begin
  if (FResults = nil) or (Idx < 0) or (Idx >= FResults.Count) then
    Exit;
  FSelectedIndex := Idx;
  ShowSelected;
  EnsureSelectedVisible;
  Invalidate;
end;

procedure TZStudioMainForm.MoveSelection(Delta: Integer);
var
  Idx: Integer;
begin
  if (FResults = nil) or (FResults.Count = 0) then
    Exit;
  Idx := FSelectedIndex + Delta;
  if Idx < 0 then
    Idx := 0;
  if Idx >= FResults.Count then
    Idx := FResults.Count - 1;
  SelectIndex(Idx);
end;

{ ---------------------------------------------------------------------------
  Actions / background jobs
  --------------------------------------------------------------------------- }

procedure TZStudioMainForm.SetActivity(const Msg: string);
begin
  FLastActivity := Msg;
  Invalidate;
end;

procedure TZStudioMainForm.ShowToast(const Msg: string; Kind: Integer);
begin
  FToastText := ShortenForDisplay(Msg, 86);
  FToastKind := Kind;
  FToastUntil := GetTickCount64 + 3600;
  if not tmrAnim.Enabled then
  begin
    tmrAnim.Interval := 80;
    tmrAnim.Enabled := True;
  end;
  Invalidate;
end;

procedure TZStudioMainForm.Notify(const Msg: string; Kind: Integer);
begin
  SetActivity(Msg);
  ShowToast(Msg, Kind);
end;

procedure TZStudioMainForm.CopyText(const BodyText, Confirm: string);
begin
  try
    Clipboard.AsText := BodyText;
    Notify(Confirm, 1);
  except
    on E: Exception do
      Notify('复制失败：' + E.Message, 2);
  end;
end;

procedure TZStudioMainForm.StartWorker(Worker: TZStudioWorker; const JobKind, EntityId, RelatedRepo: string);
begin
  if FBusy or (Worker = nil) then
  begin
    if Worker <> nil then
      Worker.Free;
    Exit;
  end;
  FWorker := Worker;
  FWorkerLogFile := Worker.LogFile;
  FWorkerJobKind := JobKind;
  FWorkerEntityId := EntityId;
  FWorkerRelatedRepo := RelatedRepo;
  try
    FWorkerJobId := FStore.AddJob(JobKind, EntityId);
  except
    FWorkerJobId := 0;
  end;
  FBusy := True;
  FTaskKind := JobKind;
  FTaskPercent := 0;
  FTaskStage := '准备任务';
  FTaskDetail := EntityId;
  FTaskBytesDone := 0;
  FTaskBytesTotal := 0;
  FTaskCancelPending := False;
  FTaskStartTick := GetTickCount64;
  FTaskUpdatedTick := FTaskStartTick;
  FTaskStageCode := 0;
  FTaskRatePct := 0;
  FTaskLastPercent := 0;
  FTaskLastRateTick := 0;
  if JobKind = 'model-download' then
    FTaskTitle := '下载模型 · ' + EntityId
  else if JobKind = 'repo-download' then
    FTaskTitle := '下载仓库 · ' + EntityId
  else if JobKind = 'bundle-download' then
    FTaskTitle := '下载项目 + 配套模型 · ' + EntityId
  else if JobKind = 'env-prepare' then
    FTaskTitle := '准备模型运行环境'
  else if JobKind = 'integrate-project' then
    FTaskTitle := '项目接入 · ' + EntityId + ' ← ' + FWizardRepoName
  else if JobKind = 'asset-download' then
    FTaskTitle := '下载依赖库 · ' + EntityId
  else if JobKind = 'project-env' then
    FTaskTitle := '准备项目独立环境 · ' + EntityId
  else
    FTaskTitle := '准备体验 · ' + EntityId;
  FActiveEdit := 0;
  FWorker.Start;
  tmrPoll.Enabled := True;
  tmrAnim.Interval := 40;
  tmrAnim.Enabled := True;
  UpdateLayout;
  UpdateButtons;
  SetActivity('后台任务进行中：' + EntityId + '（可继续浏览或搜索）');
end;

procedure TZStudioMainForm.StartRepoWorker(const RepoId, RepoUrl, GiteeUrl: string; Force: Boolean);
begin
  if FBusy then
  begin
    Notify('已有后台任务正在运行，请等待完成或点击“取消”。', 0);
    Exit;
  end;
  StartWorker(TZStudioWorker.CreateRepo(RepoId, RepoUrl, GiteeUrl, FPaths, Force),
    'repo-download', RepoId, RepoId);
end;

procedure TZStudioMainForm.StartBundleWorker(Item: TSearchItem; Force: Boolean);
begin
  if Item = nil then
    Exit;
  if FBusy then
  begin
    Notify('已有后台任务正在运行，请等待完成或点击“取消”。', 0);
    Exit;
  end;
  StartWorker(TZStudioWorker.CreateBundle(Item.Id, Item.Url, Item.GiteeUrl,
    FSelectedModelId, FPaths, Force), 'bundle-download', Item.Id, Item.Id);
end;

procedure TZStudioMainForm.StartModelWorker(const ModelId, IncludePattern: string);
begin
  if FBusy then
  begin
    Notify('已有后台任务正在运行，请等待完成或点击“取消”。', 0);
    Exit;
  end;
  StartWorker(TZStudioWorker.CreateModel(ModelId, IncludePattern, FPaths),
    'model-download', ModelId, '');
end;

procedure TZStudioMainForm.StartEnvWorker;
begin
  if FBusy then
  begin
    Notify('已有后台任务正在运行，请等待完成或点击“取消”。', 0);
    Exit;
  end;
  StartWorker(TZStudioWorker.CreatePrepareEnv(FPaths), 'env-prepare', 'modelscope', '');
end;

procedure TZStudioMainForm.LaunchOrQueueDemo(Item: TSearchItem);
var
  ExePath, ErrMsg, ModelId: string;
  PID: Integer;
begin
  if (Item = nil) or FBusy then
    Exit;
  ModelId := '';
  if Item.RequiresLocalService or (Pos('模型', Item.Dependencies) > 0) then
    ModelId := FStore.RecommendedModelForRepo(Item.RepoId);
  ExePath := ResolveDemoExe(Item.ExeRel, Item.ExeName, Item.RepoId, FPaths);
  if (ExePath <> '') and ((ModelId = '') or ModelReadyFor(ModelId)) then
  begin
    if LaunchDetached(ExePath, ExtractFileDir(ExePath), PID, ErrMsg) then
    begin
      try
        FStore.SetLocalState('demo', Item.Id, 'launched', ExePath, 'PID ' + IntToStr(PID));
      except
      end;
      Notify('已启动 ' + ExtractFileName(ExePath) + '（PID ' + IntToStr(PID) + '）', 1);
    end
    else
      Notify('启动失败：' + ErrMsg, 2);
    if FSelected <> nil then
      UpdateButtons;
    Exit;
  end;
  StartWorker(TZStudioWorker.CreateDemo(Item.Id, Item.RepoId, Item.Url, Item.GiteeUrl,
    Item.ExeRel, Item.ExeName, FPaths, True, ModelId), 'demo-run', Item.Id, Item.RepoId);
end;

procedure TZStudioMainForm.DoPrimary;
var
  D: TSearchItem;
begin
  if (FSelected = nil) or FBusy then
    Exit;
  if FSelected.Kind = 'demo' then
    LaunchOrQueueDemo(FSelected)
  else if FSelected.Kind = 'repo' then
  begin
    if FSelectedModelId <> '' then
      StartBundleWorker(FSelected, DirectoryExists(FSelRepoPath) or ModelReadyFor(FSelectedModelId))
    else
      StartRepoWorker(FSelected.Id, FSelected.Url, FSelected.GiteeUrl, DirectoryExists(FSelRepoPath));
  end
  else if FSelected.Kind = 'model' then
    StartModelWorker(FSelected.Id, GOptions.IncludePattern)
  else if FSelected.Kind = 'knowledge' then
    CopyText(FSelected.Body, '已复制知识正文到剪贴板')
  else if FSelected.Kind = 'project' then
  begin
    if not OpenExternalUrl(FSelected.Url) then
      Notify('无法打开项目页：' + FSelected.Url, 2);
  end
  else if FSelected.Kind = 'update' then
  begin
    if not OpenExternalUrl(FSelected.Url) then
      Notify('无法打开更新链接：' + FSelected.Url, 2);
  end;
  UpdateButtons;
  Invalidate;
end;

procedure TZStudioMainForm.DoSecondary;
var
  D: TSearchItem;
  Cmd: string;
begin
  if (FSelected = nil) or FBusy then
    Exit;
  if FSelected.Kind = 'demo' then
  begin
    if FSelectedModelId <> '' then
      StartModelWorker(FSelectedModelId, '')
    else if Trim(FSelected.RepoId) <> '' then
      StartRepoWorker(FSelected.RepoId, FSelected.Url, FSelected.GiteeUrl, False);
  end
  else if FSelected.Kind = 'repo' then
  begin
    if FSelectedModelId <> '' then
      StartModelWorker(FSelectedModelId, '')
    else if Trim(FSelected.PrimaryDemoId) <> '' then
    begin
      D := FStore.GetItem('demo', FSelected.PrimaryDemoId);
      try
        if D <> nil then
          LaunchOrQueueDemo(D)
        else
          Notify('代表 Demo 未在数据库中找到：' + FSelected.PrimaryDemoId, 2);
      finally
        D.Free;
      end;
    end;
  end
  else if FSelected.Kind = 'model' then
  begin
    Cmd := 'modelscope download --model ' + FSelected.Id + ' --local-dir ' + FSelModelPath;
    CopyText(Cmd, '已复制下载命令到剪贴板');
  end
  else if FSelected.Kind = 'knowledge' then
  begin
    if Copy(Trim(FSelected.Url), 1, 4) = 'http' then
      CopyText(FSelected.Url, '已复制来源链接到剪贴板')
    else
      Notify('当前知识没有可复制的链接', 0);
  end
  else if FSelected.Kind = 'project' then
  begin
    if Copy(Trim(FSelected.Url), 1, 4) = 'http' then
      CopyText(FSelected.Url, '已复制项目链接到剪贴板')
    else
      Notify('该项目没有登记项目页链接', 0);
  end
  else if FSelected.Kind = 'update' then
    CopyText(FSelected.Summary, '已复制更新摘要到剪贴板');
end;

procedure TZStudioMainForm.DoOpenFolder;
var
  Dir: string;
begin
  if FSelected = nil then
    Exit;
  Dir := '';
  if FSelected.Kind = 'demo' then
  begin
    if FSelExePath <> '' then
      Dir := ExtractFileDir(FSelExePath)
    else if DirectoryExists(FSelRepoPath) then
      Dir := FSelRepoPath;
  end
  else if FSelected.Kind = 'repo' then
    Dir := FSelRepoPath
  else if FSelected.Kind = 'model' then
    Dir := FSelModelPath;
  if (Dir <> '') and DirectoryExists(Dir) then
  begin
    if not OpenFolder(Dir) then
      Notify('无法打开目录：' + Dir, 2);
  end
  else
    Notify('目录尚不存在：' + Dir, 0);
end;

procedure TZStudioMainForm.DoOpenUrl;
var
  U: string;
begin
  if FSelected = nil then
    Exit;
  U := Trim(FSelected.Url);
  if FSelected.Kind = 'project' then
    U := Trim(FSelected.RepoUrl);
  if U = '' then
    Exit;
  if FSelected.Kind = 'update' then
  begin
    CopyText(U, '已复制原文链接到剪贴板');
    Exit;
  end;
  if not OpenExternalUrl(U) then
    Notify('无法打开链接：' + U, 2);
end;

procedure TZStudioMainForm.DoSync;
var
  ProjectsJson, UpdatesJson, Err, Base: string;
  PC, UC: Integer;
  Ok: Boolean;
  KeepKind, KeepId: string;
  Found: Boolean;
begin
  if FBusy then
  begin
    Notify('后台任务运行中，完成后再同步站点数据。', 0);
    Exit;
  end;
  Base := Trim(GOptions.SiteBase);
  if Base = '' then
    Base := DefaultSiteBase;
  Screen.Cursor := crHourGlass;
  FPopupCategory := False;
  try
    FLastActivity := '正在从 ' + Base + ' 同步站点项目与更新动态...';
    Invalidate;
    Application.ProcessMessages;
    Ok := FetchSitePayloads(Base, 12000, ProjectsJson, UpdatesJson, Err);
    if Ok then
      Ok := FStore.ReplaceSiteContent(Base, ProjectsJson, UpdatesJson, PC, UC, Err);
    if Ok then
    begin
      KeepKind := '';
      KeepId := '';
      if FSelected <> nil then
      begin
        KeepKind := FSelected.Kind;
        KeepId := FSelected.Id;
      end;
      RefreshStats;
      ApplySearch;
      if (KeepKind <> '') and (KeepId <> '') then
      begin
        SelectByKindId(KeepKind, KeepId, Found);
        if Found then
          ShowSelected;
      end;
      Notify(Format('站点数据同步完成：项目 %d 条，动态 %d 条', [PC, UC]), 1);
    end
    else
      Notify('站点同步失败：' + Err, 2);
  finally
    Screen.Cursor := crDefault;
    Invalidate;
  end;
end;

procedure TZStudioMainForm.DoShare(OpenBrowser, Quiet: Boolean);
var
  Base, ShotFile, OpsHeadline, Msg, PageUrl, Summary, Url: string;
  Info: TZShareInfo;
  Res: TZShareResult;
  ShotOk: Boolean;
begin
  if FSharing then
    Exit;
  if FSelected = nil then
  begin
    if not Quiet then
      Notify('请先选中一个项目，再点击一键传播。', 0);
    Exit;
  end;
  if FBusy then
  begin
    if not Quiet then
      Notify('后台任务运行中，完成后再生成传播包。', 0);
    Exit;
  end;

  FSharing := True;
  UpdateButtons;
  Screen.Cursor := crHourGlass;
  FPopupCategory := False;
  FActiveEdit := 0;
  FToastUntil := 0;
  try
    Base := Trim(GOptions.SiteBase);
    if Base = '' then
      Base := DefaultSiteBase;
    if Quiet then
      FLastActivity := '正在生成一键传播包...'
    else
    begin
      FLastActivity := '正在截取当前界面并生成分享页...';
      Invalidate;
      Application.ProcessMessages;
    end;

    ForceDirectories(ShareDirectory);
    ShotFile := IncludeTrailingPathDelimiter(ShareDirectory) +
      'zstudio_share_' + SafeFileComponent(FSelected.Kind) + '_' +
      SafeFileComponent(FSelected.Id) + '_' + FormatDateTime('yyyymmdd_hhnnss', Now) + '.png';
    ShotOk := CaptureWindowToFile(Handle, ShotFile);

    Summary := Trim(FSelected.Summary);
    if Summary = '' then
      Summary := Trim(FSelected.Problem);
    if Summary = '' then
      Summary := Trim(FSelected.Subtitle);
    Url := Trim(FSelected.Url);
    if (FSelected.Kind = 'project') and (Trim(FSelected.RepoUrl) <> '') then
      Url := Trim(FSelected.RepoUrl);
    Info := BuildShareInfo(FSelected.Title, Summary, FSelected.Kind, FSelected.Id, Url, Base);
    OpsHeadline := FetchLiveOpsHeadline(Base, 2500);
    if OpsHeadline = '' then
    begin
      if FCountUpdates > 0 then
        OpsHeadline := Format('zpascal.net 已收录 %d 条项目动态，站点持续更新中', [FCountUpdates])
      else
        OpsHeadline := 'zpascal.net 持续更新 Z 系开源项目与运营动态';
    end;

    if ShotOk then
      CreateShare(Base, Info, ShotFile, OpsHeadline, 6000, Res)
    else
      CreateShare(Base, Info, '', OpsHeadline, 6000, Res);

    FLastShareRemote := Res.Remote;
    FLastShareFile := ShotFile;
    FLastShareError := Res.Error;
    if Res.Remote then
    begin
      PageUrl := Res.PageUrl;
      Msg := Res.Message;
      FLastSharePage := PageUrl;
      WriteRawTextFile(ChangeFileExt(ShotFile, '.txt'), Msg);
    end
    else
    begin
      PageUrl := Info.SiteUrl;
      FLastSharePage := PageUrl;
      Msg := BuildShareMessage(Info, PageUrl, OpsHeadline, ZSTUDIO_DOWNLOAD_URL, ZSTUDIO_UPDATES_URL);
      WriteRawTextFile(ChangeFileExt(ShotFile, '.txt'), Msg);
    end;
    FLastShareMessage := Msg;
    FLastShareOk := (Msg <> '') and ShotOk;

    if not Quiet then
    begin
      try
        Clipboard.AsText := Msg;
      except
        on E: Exception do
          FLastActivity := '传播包已生成，但写入剪贴板失败：' + E.Message;
      end;
      if Res.Remote then
      begin
        if OpenBrowser then
          OpenExternalUrl(PageUrl);
        Notify('已生成分享页并复制传播文案，浏览器已打开', 1);
      end
      else
      begin
        if OpenBrowser then
          OpenExternalUrl(Info.SiteUrl);
        if ShotOk then
          Notify('网络不可用：已复制传播文案并保存截图', 0)
        else
          Notify('网络不可用：已复制传播文案', 0);
      end;
    end;
  finally
    Screen.Cursor := crDefault;
    FSharing := False;
    UpdateButtons;
    Invalidate;
  end;
end;

procedure TZStudioMainForm.DoPollTimer(Sender: TObject);
var
  StageCode: Integer;
  InstRate: Double;
  StageText, Detail: string;
  B1, B2: Int64;
  UT, ST: QWord;
  C: Boolean;
  Last: string;
begin
  if FWorker = nil then
  begin
    tmrPoll.Enabled := False;
    Exit;
  end;
  FWorker.Snapshot(StageCode, FTaskPercent, StageText, Detail, B1, B2, UT, ST, C);
  FTaskStageCode := StageCode;
  if (UT > 0) and (FTaskPercent > FTaskLastPercent) then
  begin
    if FTaskLastRateTick > 0 then
    begin
      if UT > FTaskLastRateTick then
      begin
        InstRate := (FTaskPercent - FTaskLastPercent) * 1000.0 / (UT - FTaskLastRateTick);
        if FTaskRatePct <= 0 then
          FTaskRatePct := InstRate
        else
          FTaskRatePct := FTaskRatePct * 0.55 + InstRate * 0.45;
      end;
    end;
    FTaskLastPercent := FTaskPercent;
    FTaskLastRateTick := UT;
  end
  else if FTaskLastRateTick = 0 then
  begin
    FTaskLastPercent := FTaskPercent;
    FTaskLastRateTick := UT;
  end;
  if StageText <> '' then
    FTaskStage := StageText;
  if Detail <> '' then
    FTaskDetail := Detail;
  FTaskBytesDone := B1;
  FTaskBytesTotal := B2;
  FTaskUpdatedTick := UT;
  FTaskStartTick := ST;
  if (FTaskDetail = '') and (FWorkerLogFile <> '') then
  begin
    Last := LastNonEmptyLine(ReadTailFile(FWorkerLogFile, 1024));
    if Last <> '' then
      FTaskDetail := Last;
  end;
  if FWorker.Done then
    WorkerFinished
  else
    Invalidate;
end;

procedure TZStudioMainForm.WorkerFinished;
var
  Outcome: TJobOutcome;
  StatusText: string;
  KeepKind, KeepId: string;
  Found: Boolean;
  WasCancelled: Boolean;
  WasIntegrate: Boolean;
  FinishedKind: string;
  IntRes: TZProjectIntegrationResult;
begin
  if FWorker = nil then
    Exit;
  FWorker.WaitFor;
  Outcome := FWorker.Outcome;
  FinishedKind := FWorkerJobKind;
  WasCancelled := FWorker.CancelRequested;
  WasIntegrate := FWorkerJobKind = 'integrate-project';
  if WasIntegrate then
    IntRes := FWorker.IntegrationResult;
  FreeAndNil(FWorker);
  tmrPoll.Enabled := False;
  FBusy := False;
  FTaskCancelPending := False;
  if (FinishedKind = 'asset-download') or (FinishedKind = 'project-env') then
  begin
    FDepsResultOk := Outcome.Success;
    FDepsResultIsError := not Outcome.Success;
    if Outcome.Success then
    begin
      if Outcome.Path <> '' then
        FDepsResultText := Outcome.Message + ' · ' + Outcome.Path
      else
        FDepsResultText := Outcome.Message;
    end
    else
      FDepsResultText := Outcome.Message;
    if (FinishedKind = 'project-env') and Outcome.Success then
      FDepsProjectPath := ExcludeTrailingPathDelimiter(Trim(FDepsProjectPath));
  end;
  if Outcome.Success then
    StatusText := 'success'
  else
    StatusText := 'failed';
  if FWorkerJobId > 0 then
  begin
    try
      FStore.FinishJob(FWorkerJobId, StatusText, Outcome.Message, Outcome.Log);
    except
    end;
  end;
  if Outcome.Success then
  begin
    try
      if FWorkerJobKind = 'repo-download' then
        FStore.SetLocalState('repo', FWorkerEntityId, 'installed', Outcome.Path, Outcome.Message)
      else if FWorkerJobKind = 'model-download' then
        FStore.SetLocalState('model', FWorkerEntityId, 'downloaded', Outcome.Path, Outcome.Message)
      else if FWorkerJobKind = 'bundle-download' then
      begin
        FStore.SetLocalState('repo', FWorkerEntityId, 'installed', RepoPathFor(FWorkerEntityId), Outcome.Message);
        KeepKind := FStore.RecommendedModelForRepo(FWorkerEntityId);
        if (KeepKind <> '') and ModelReadyFor(KeepKind) then
          FStore.SetLocalState('model', KeepKind, 'downloaded', ModelPathFor(KeepKind), Outcome.Message);
      end
      else if FWorkerJobKind = 'demo-run' then
      begin
        FStore.SetLocalState('demo', FWorkerEntityId, 'launched', Outcome.Path, Outcome.Message);
        if Trim(FWorkerRelatedRepo) <> '' then
        begin
          FStore.SetLocalState('repo', FWorkerRelatedRepo, 'installed',
            RepoPathFor(FWorkerRelatedRepo), '由 Demo 运行任务准备');
          KeepKind := FStore.RecommendedModelForRepo(FWorkerRelatedRepo);
          if (KeepKind <> '') and ModelReadyFor(KeepKind) then
            FStore.SetLocalState('model', KeepKind, 'downloaded', ModelPathFor(KeepKind), '由 Demo 运行任务下载');
        end;
      end
      else if FWorkerJobKind = 'integrate-project' then
      begin
        SaveUserProject(FStore.Db, IntRes);
        FLastIntegration := IntRes;
        FLastIntegrationOk := True;
        FWizardOpen := False;
        FResultOpen := True;
        FActiveEdit := 0;
        FHoverId := '';
        RefreshStats;
      end;
    except
    end;
    Notify(Outcome.Message, 1);
  end
  else
  begin
    if WasIntegrate then
    begin
      FLastIntegrationOk := False;
      if not WasCancelled then
      begin
        FWizardOpen := True;
        FActiveEdit := 20;
        FSearchCaret := Length(FWizardName);
      end;
    end;
    if Trim(FWorkerLogFile) <> '' then
      SetActivity(Outcome.Message + ' · 日志：' + FWorkerLogFile)
    else
      SetActivity(Outcome.Message);
    if WasCancelled then
      Notify(Outcome.Message, 0)
    else
      Notify(Outcome.Message, 2);
  end;
  KeepKind := '';
  KeepId := '';
  if FSelected <> nil then
  begin
    KeepKind := FSelected.Kind;
    KeepId := FSelected.Id;
  end;
  UpdateLayout;
  ApplySearch;
  if (KeepKind <> '') and (KeepId <> '') then
  begin
    SelectByKindId(KeepKind, KeepId, Found);
    if Found then
    begin
      ShowSelected;
      EnsureSelectedVisible;
    end;
  end;
  if (not FBusy) and (FActiveEdit = 0) then
  begin
    if FToastUntil > GetTickCount64 then
      tmrAnim.Interval := 80
    else
      tmrAnim.Enabled := False;
  end;
  Invalidate;
end;

{ ---------------------------------------------------------------------------
  Settings overlay
  --------------------------------------------------------------------------- }

function TZStudioMainForm.SettingLabel(Idx: Integer): string;
begin
  case Idx of
    0: Result := '本机 Demo 根目录';
    1: Result := '开源仓库下载目录';
    2: Result := '模型下载目录';
    3: Result := '本地知识 Markdown 目录';
    4: Result := 'pmmake 可执行文件路径';
    5: Result := 'modelscope 可执行文件路径';
    6: Result := 'Python 可执行文件路径';
  else
    Result := '';
  end;
end;

function TZStudioMainForm.SettingPlaceholder(Idx: Integer): string;
begin
  case Idx of
    0: Result := '留空则使用默认扫描位置';
    1: Result := '留空则使用默认下载目录';
    2: Result := '留空则使用默认模型目录';
    3: Result := '可选：导入本地 Markdown 知识';
    4: Result := '留空则从 PATH 查找 pmmake';
    5: Result := '留空则从 PATH 查找 modelscope';
    6: Result := '留空则从 PATH 查找 python（支持 py.exe）';
  else
    Result := '';
  end;
end;

function TZStudioMainForm.SettingDisplayValue(Idx: Integer): string;
var
  V, Def: string;
begin
  V := FSettings[Idx];
  if (FActiveEdit = 2 + Idx) or (V = '') then
    Exit(V);
  case Idx of
    1:
      begin
        Def := IncludeTrailingPathDelimiter(LocalAppDir + 'repos');
        if SameText(ExcludeTrailingPathDelimiter(V), ExcludeTrailingPathDelimiter(Def)) then
          Exit('%LOCALAPPDATA%\ZStudio\repos');
      end;
    2:
      begin
        Def := IncludeTrailingPathDelimiter(LocalAppDir + 'models');
        if SameText(ExcludeTrailingPathDelimiter(V), ExcludeTrailingPathDelimiter(Def)) then
          Exit('%LOCALAPPDATA%\ZStudio\models');
      end;
    5:
      if (FSettingsEnvInfo.ModelscopeExe <> '') and SameText(V, FSettingsEnvInfo.ModelscopeExe) then
        Exit('自动探测（PATH）');
    6:
      if (FSettingsEnvInfo.PythonExe <> '') and SameText(V, FSettingsEnvInfo.PythonExe) then
        Exit('自动探测（PATH / py.exe）');
  end;
  Result := V;
end;

procedure TZStudioMainForm.OpenSettings;
begin
  FSettings[0] := FPaths.DemoRoot;
  FSettings[1] := FPaths.InstallRoot;
  FSettings[2] := FPaths.ModelsRoot;
  FSettings[3] := FPaths.KnowledgeRoot;
  FSettings[4] := FPaths.PmmakeExe;
  FSettings[5] := FPaths.ModelscopeExe;
  FSettings[6] := FPaths.PythonExe;
  FSettingsEnvInfo := DetectEnv(FPaths);
  FSettingIndex := 0;
  FActiveEdit := 2;
  FPopupCategory := False;
  FHoverId := '';
  Invalidate;
end;

procedure TZStudioMainForm.CloseSettings;
begin
  FSettingIndex := -1;
  FActiveEdit := 0;
  FHoverId := '';
  Invalidate;
end;

procedure TZStudioMainForm.BrowseSetting(Idx: Integer);
var
  Dlg: TSelectDirectoryDialog;
  OpenDlg: TOpenDialog;
  StartDir: string;
begin
  if (Idx < 0) or (Idx > 6) then
    Exit;
  StartDir := Trim(FSettings[Idx]);
  if (Idx <= 3) then
  begin
    Dlg := TSelectDirectoryDialog.Create(nil);
    try
      Dlg.Title := '选择' + SettingLabel(Idx);
      if (StartDir <> '') and DirectoryExists(StartDir) then
        Dlg.InitialDir := StartDir;
      if Dlg.Execute then
        FSettings[Idx] := Dlg.FileName;
    finally
      Dlg.Free;
    end;
  end
  else
  begin
    OpenDlg := TOpenDialog.Create(nil);
    try
      OpenDlg.Title := '选择' + SettingLabel(Idx);
      OpenDlg.Filter := '可执行文件 (*.exe;*.cmd;*.bat)|*.exe;*.cmd;*.bat|所有文件 (*.*)|*.*';
      OpenDlg.Options := [ofFileMustExist];
      if (StartDir <> '') and FileExists(StartDir) then
        OpenDlg.InitialDir := ExtractFileDir(StartDir);
      if OpenDlg.Execute then
        FSettings[Idx] := OpenDlg.FileName;
    finally
      OpenDlg.Free;
    end;
  end;
  FSettingIndex := Idx;
  FActiveEdit := 2 + Idx;
  Invalidate;
end;

procedure TZStudioMainForm.SaveSettingsFromOverlay;
var
  NewPaths: TZStudioPaths;
  Imported, Skipped: Integer;
  Err: string;
begin
  NewPaths := FPaths;
  NewPaths.DemoRoot := Trim(FSettings[0]);
  NewPaths.InstallRoot := Trim(FSettings[1]);
  NewPaths.ModelsRoot := Trim(FSettings[2]);
  NewPaths.KnowledgeRoot := Trim(FSettings[3]);
  NewPaths.PmmakeExe := Trim(FSettings[4]);
  NewPaths.ModelscopeExe := Trim(FSettings[5]);
  NewPaths.PythonExe := Trim(FSettings[6]);
  FPaths := NewPaths;
  try
    SaveSettings(FPaths);
  except
    on E: Exception do
      Notify('保存设置失败：' + E.Message, 2);
  end;
  if Trim(FPaths.KnowledgeRoot) <> '' then
    if FStore.ImportKnowledgeDir(FPaths.KnowledgeRoot, Imported, Skipped, Err) then
      SetActivity(Format('已导入本机知识 %d 篇（跳过 %d）', [Imported, Skipped]));
  CloseSettings;
  RefreshStats;
  ApplySearch;
  Notify('设置已保存，路径立即生效。', 1);
end;

{ ---------------------------------------------------------------------------
  User project integration wizard + result page
  --------------------------------------------------------------------------- }

function MakeProjectIdentHint(const S: string): string;
var
  I, N: Integer;
  Ch: Char;
  CapNext: Boolean;
  Raw: string;
begin
  Raw := Trim(S);
  CapNext := True;
  Result := '';
  for I := 1 to Length(Raw) do
  begin
    Ch := Raw[I];
    if Ch in ['A'..'Z', 'a'..'z', '0'..'9'] then
    begin
      if CapNext and (Ch in ['a'..'z']) then
        Ch := UpCase(Ch);
      Result := Result + Ch;
      CapNext := False;
    end
    else
      CapNext := True;
  end;
  if Result = '' then
    Result := 'MyPascalApp';
  N := Ord(Result[1]);
  if not (((N >= Ord('A')) and (N <= Ord('Z'))) or ((N >= Ord('a')) and (N <= Ord('z')))) then
    Result := 'App' + Result;
  if Length(Result) > 48 then
    Result := Copy(Result, 1, 48);
end;

function NormalizeDirInput(const S: string): string;
begin
  Result := Trim(S);
  if Result = '' then
    Exit;
  Result := ExcludeTrailingPathDelimiter(ExpandFileName(Result));
end;

procedure TZStudioMainForm.RefreshWizardRepos;
var
  List: TList;
  Total, I: Integer;
  It: TSearchItem;
  Dir: string;
begin
  FWizardRepoIds.Clear;
  FWizardRepoTitles.Clear;
  if FStore = nil then
    Exit;
  List := nil;
  try
    List := FStore.Search('', 'repo', '', 400, Total);
    if List <> nil then
      for I := 0 to List.Count - 1 do
      begin
        It := TSearchItem(List[I]);
        Dir := RepoPathFor(It.Id);
        if (Dir <> '') and DirectoryExists(Dir) then
        begin
          FWizardRepoIds.Add(It.Id);
          if Trim(It.Title) <> '' then
            FWizardRepoTitles.Add(It.Title)
          else
            FWizardRepoTitles.Add(It.Id);
        end;
      end;
  except
  end;
  if List <> nil then
  begin
    for I := 0 to List.Count - 1 do
      TObject(List[I]).Free;
    List.Free;
  end;
end;

procedure TZStudioMainForm.SyncRepoIdentityFromDir;
var
  I: Integer;
  Dir, Id, IdDir: string;
begin
  Dir := NormalizeDirInput(FWizardRepoDir);
  FWizardRepoDir := Dir;
  FWizardRepoId := '';
  FWizardRepoName := '';
  if Dir = '' then
    Exit;
  for I := 0 to FWizardRepoIds.Count - 1 do
  begin
    Id := FWizardRepoIds[I];
    IdDir := NormalizeDirInput(RepoPathFor(Id));
    if LowerCase(IdDir) = LowerCase(Dir) then
    begin
      FWizardRepoId := Id;
      FWizardRepoName := Id;
      Exit;
    end;
  end;
  FWizardRepoName := ExtractFileName(Dir);
end;

procedure TZStudioMainForm.OpenWizard(ReuseProject: Boolean);
var
  P: TZUserProject;
  I: Integer;
  Dir, Id, SelRepo, SelRepoDir: string;
begin
  if FBusy then
  begin
    Notify('后台任务运行中，请等待完成或取消后再接入项目。', 0);
    Exit;
  end;
  FPopupCategory := False;
  FSettingIndex := -1;
  RefreshWizardRepos;

  if ReuseProject then
  begin
    FWizardRepoDir := '';
    FWizardRepoId := '';
    FWizardRepoName := '';
  end
  else if (FStore <> nil) and GetLatestUserProject(FStore.Db, P) and DirectoryExists(P.ProjectDir) then
  begin
    FWizardName := P.Name;
    FWizardProjectDir := P.ProjectDir;
    FWizardRepoDir := '';
    FWizardRepoId := '';
    FWizardRepoName := '';
    if DirectoryExists(P.RepoDir) then
    begin
      FWizardRepoDir := P.RepoDir;
      FWizardRepoId := P.RepoId;
      FWizardRepoName := P.RepoName;
      if FWizardRepoName = '' then
        FWizardRepoName := ExtractFileName(ExcludeTrailingPathDelimiter(P.RepoDir));
    end;
  end
  else
  begin
    FWizardName := '';
    FWizardProjectDir := '';
    FWizardRepoDir := '';
    FWizardRepoId := '';
    FWizardRepoName := '';
    SelRepo := '';
    if (FSelected <> nil) and (Trim(FSelected.RepoId) <> '') then
      SelRepo := FSelected.RepoId
    else if (FSelected <> nil) and (FSelected.Kind = 'repo') then
      SelRepo := FSelected.Id;
    if SelRepo <> '' then
    begin
      SelRepoDir := RepoPathFor(SelRepo);
      if (SelRepoDir <> '') and DirectoryExists(SelRepoDir) then
      begin
        FWizardRepoDir := SelRepoDir;
        FWizardRepoId := SelRepo;
        FWizardRepoName := SelRepo;
      end;
    end;
    if (FWizardRepoDir = '') and (FWizardRepoIds.Count > 0) then
    begin
      Id := FWizardRepoIds[0];
      Dir := RepoPathFor(Id);
      if DirectoryExists(Dir) then
      begin
        FWizardRepoDir := Dir;
        FWizardRepoId := Id;
        FWizardRepoName := Id;
      end;
    end;
    if FWizardRepoDir <> '' then
      FWizardName := MakeProjectIdentHint(FWizardRepoName)
    else
      FWizardName := 'MyPascalApp';
    FWizardProjectDir := IncludeTrailingPathDelimiter(LocalAppDir) + 'projects' +
      PathDelim + FWizardName;
  end;

  if Trim(FWizardName) = '' then
    FWizardName := 'MyPascalApp';
  if Trim(FWizardProjectDir) = '' then
    FWizardProjectDir := IncludeTrailingPathDelimiter(LocalAppDir) + 'projects' +
      PathDelim + MakeProjectIdentHint(FWizardName);
  SyncRepoIdentityFromDir;

  FWizardOpen := True;
  FResultOpen := False;
  FActiveEdit := 20;
  FSearchCaret := Length(FWizardName);
  FHoverId := '';
  UpdateLayout;
  Invalidate;
  I := 0;
end;

procedure TZStudioMainForm.CloseWizard;
begin
  FWizardOpen := False;
  FActiveEdit := 0;
  FHoverId := '';
  Invalidate;
end;

procedure TZStudioMainForm.WizardBrowse(Idx: Integer);
var
  Dlg: TSelectDirectoryDialog;
  StartDir, Picked: string;
begin
  if (Idx <> 1) and (Idx <> 2) then
    Exit;
  Dlg := TSelectDirectoryDialog.Create(nil);
  try
    if Idx = 1 then
    begin
      Dlg.Title := '选择你的 Pascal 工程目录（也可选一个空目录新建工程）';
      StartDir := NormalizeDirInput(FWizardProjectDir);
    end
    else
    begin
      Dlg.Title := '选择已下载或已克隆的 Pascal 开源仓库目录';
      StartDir := NormalizeDirInput(FWizardRepoDir);
    end;
    if (StartDir <> '') and DirectoryExists(StartDir) then
      Dlg.InitialDir := StartDir
    else
      Dlg.InitialDir := IncludeTrailingPathDelimiter(LocalAppDir);
    if Dlg.Execute then
    begin
      Picked := ExcludeTrailingPathDelimiter(Dlg.FileName);
      if Idx = 1 then
      begin
        FWizardProjectDir := Picked;
        FActiveEdit := 21;
      end
      else
      begin
        FWizardRepoDir := Picked;
        SyncRepoIdentityFromDir;
        FActiveEdit := 22;
      end;
      FSearchCaret := Length(ActiveEditText);
    end;
  finally
    Dlg.Free;
  end;
  FWizardOpen := True;
  Invalidate;
end;

function TZStudioMainForm.WizardPmmakeReady: Boolean;
var
  Exe: string;
begin
  Exe := ResolvePmmakeExe(FPaths);
  Result := (Exe <> '') and FileExists(Exe);
end;

function TZStudioMainForm.WizardProjectHint: string;
var
  Dir: string;
begin
  Dir := NormalizeDirInput(FWizardProjectDir);
  if Dir = '' then
    Result := '选择已有工程目录，或输入一个新目录自动新建工程'
  else if DirectoryExists(Dir) then
  begin
    if FileExists(IncludeTrailingPathDelimiter(Dir) + 'pmmake.pms') then
      Result := '检测到已有 pmmake.pms：保留原配置并追加相对 unitpath 引用'
    else
      Result := '检测到已有工程目录：自动识别现有 Pascal 工程并用 pmmake 生成引用';
  end
  else
    Result := '新工程：自动创建 .lpr 与 pmmake.pms，并用 pmmake 生成 .lpi / .dproj';
end;

procedure TZStudioMainForm.StartIntegrateFromWizard;
var
  ProjName, ProjDir, RepoDir: string;
  Worker: TZStudioWorker;
begin
  if FBusy then
  begin
    Notify('已有后台任务正在运行，请等待完成或取消。', 0);
    Exit;
  end;
  ProjName := Trim(FWizardName);
  ProjDir := Trim(FWizardProjectDir);
  RepoDir := Trim(FWizardRepoDir);
  if ProjName = '' then
  begin
    Notify('请先填写工程名，例如 MyPascalApp。', 0);
    FActiveEdit := 20;
    FSearchCaret := 0;
    Invalidate;
    Exit;
  end;
  if ProjDir = '' then
  begin
    Notify('请选择或填写你的工程目录。', 0);
    FActiveEdit := 21;
    FSearchCaret := 0;
    Invalidate;
    Exit;
  end;
  if (FWizardRepoId <> '') and (RepoDir = '') then
    RepoDir := RepoPathFor(FWizardRepoId);
  if RepoDir = '' then
  begin
    Notify('请从右侧选择已下载仓库，或点“浏览”指定本地仓库目录。', 0);
    FActiveEdit := 22;
    FSearchCaret := 0;
    Invalidate;
    Exit;
  end;
  if not DirectoryExists(RepoDir) then
  begin
    Notify('仓库目录不存在：' + RepoDir, 2);
    FActiveEdit := 22;
    FSearchCaret := Length(FWizardRepoDir);
    Invalidate;
    Exit;
  end;
  if not WizardPmmakeReady then
  begin
    Notify('未找到 pmmake：请到「设置」指定 pmmake.exe，或先准备 PascalMake 工具。', 2);
    Exit;
  end;

  SyncRepoIdentityFromDir;
  ProjDir := NormalizeDirInput(ProjDir);
  RepoDir := NormalizeDirInput(RepoDir);
  FWizardProjectDir := ProjDir;
  FWizardRepoDir := RepoDir;
  if FWizardRepoId = '' then
    FWizardRepoId := ExtractFileName(RepoDir);
  if FWizardRepoName = '' then
    FWizardRepoName := ExtractFileName(RepoDir);

  FWizardOpen := False;
  FActiveEdit := 0;
  FHoverId := '';
  Worker := TZStudioWorker.CreateIntegrate(ProjName, ProjDir, FWizardRepoId, FWizardRepoName,
    RepoDir, FPaths);
  StartWorker(Worker, 'integrate-project', ProjName, '');
  Invalidate;
end;

procedure TZStudioMainForm.HandleWizardClick(X, Y: Integer);
var
  I, Idx: Integer;
  RowTop: Single;
  Id, Dir: string;
begin
  if not Hit(FRectWizardCard, X, Y) then
  begin
    FActiveEdit := 0;
    Invalidate;
    Exit;
  end;
  if Hit(FRectWizardGo, X, Y) then
  begin
    StartIntegrateFromWizard;
    Exit;
  end;
  if Hit(FRectWizardCancel, X, Y) then
  begin
    CloseWizard;
    Exit;
  end;
  for I := 0 to 2 do
  begin
    if Hit(FRectWizardFields[I], X, Y) then
    begin
      FActiveEdit := 20 + I;
      FSearchCaret := Length(ActiveEditText);
      Invalidate;
      Exit;
    end;
    if (I >= 1) and Hit(FRectWizardBrowse[I], X, Y) then
    begin
      WizardBrowse(I);
      Exit;
    end;
  end;
  if Hit(FRectWizardRepoPanel, X, Y) then
  begin
    RowTop := FRectWizardRepoPanel.Y + 60;
    if (Y >= RowTop) and (Y < RowTop + 5 * 44) then
    begin
      Idx := Trunc((Y - RowTop) / 44);
      if (Idx >= 0) and (Idx < FWizardRepoIds.Count) then
      begin
        Id := FWizardRepoIds[Idx];
        Dir := RepoPathFor(Id);
        if DirectoryExists(Dir) then
        begin
          FWizardRepoDir := ExcludeTrailingPathDelimiter(Dir);
          FWizardRepoId := Id;
          FWizardRepoName := Id;
          FActiveEdit := 22;
          FSearchCaret := Length(FWizardRepoDir);
          Invalidate;
        end;
      end;
    end;
  end;
end;

procedure TZStudioMainForm.HandleResultClick(X, Y: Integer);
begin
  if not Hit(FRectResultCard, X, Y) then
    Exit;
  if Hit(FRectResultOpen, X, Y) then
  begin
    if DirectoryExists(FLastIntegration.ProjectDir) then
      OpenFolder(FLastIntegration.ProjectDir)
    else
      Notify('工程目录不存在：' + FLastIntegration.ProjectDir, 2);
    Exit;
  end;
  if Hit(FRectResultCopy, X, Y) then
  begin
    if Trim(FLastIntegration.SampleUses) <> '' then
      CopyText(FLastIntegration.SampleUses, '已复制 uses 示例，粘贴到你的工程单元即可使用仓库代码')
    else
      Notify('当前仓库没有可用的 uses 示例，可在 pmmake.pms 中查看 unitpath。', 0);
    Exit;
  end;
  if Hit(FRectResultAgain, X, Y) then
  begin
    if FBusy then
    begin
      Notify('后台任务运行中，请稍候。', 0);
      Exit;
    end;
    FWizardName := FLastIntegration.ProjectName;
    FWizardProjectDir := FLastIntegration.ProjectDir;
    FResultOpen := False;
    OpenWizard(True);
    Exit;
  end;
  if Hit(FRectResultDone, X, Y) then
    CloseResult;
end;

procedure TZStudioMainForm.CloseResult;
begin
  FResultOpen := False;
  FActiveEdit := 0;
  FHoverId := '';
  Invalidate;
end;

procedure TZStudioMainForm.RefreshDepsProjects;
var
  All: TList;
  I, Total, J: Integer;
  Item: TSearchItem;
  Dir: string;
  Dup: Boolean;
begin
  FDepsProjectPaths.Clear;
  FDepsProjectNames.Clear;
  FDepsProjectIdx := -1;
  if FStore = nil then
    Exit;
  All := FStore.Search('', '', '', 500, Total);
  if All = nil then
    Exit;
  try
    for I := 0 to All.Count - 1 do
    begin
      Item := TSearchItem(All[I]);
      if (Item = nil) or (Item.RepoId = '') then
        Continue;
      if (Item.Kind <> 'repo') and (Item.Kind <> 'demo') then
        Continue;
      Dir := ExcludeTrailingPathDelimiter(RepoPathFor(Item.RepoId));
      if (Dir = '') or (not DirectoryExists(Dir)) then
        Continue;
      Dup := False;
      for J := 0 to FDepsProjectPaths.Count - 1 do
        if SameText(FDepsProjectPaths[J], Dir) then
        begin
          Dup := True;
          Break;
        end;
      if not Dup then
      begin
        FDepsProjectPaths.Add(Dir);
        FDepsProjectNames.Add(Item.Title + ' · ' + ExtractFileName(Dir));
      end;
    end;
  finally
    while All.Count > 0 do
    begin
      TObject(All[0]).Free;
      All.Delete(0);
    end;
    All.Free;
  end;
end;

procedure TZStudioMainForm.OpenDeps;
var
  Dir: string;
  I: Integer;
begin
  FDepsOpen := True;
  FActiveEdit := 0;
  FPopupCategory := False;
  FHoverId := '';
  FDepsResultText := '';
  FDepsResultIsError := False;
  RefreshDepsProjects;
  if (FDepsProjectPath = '') and (FSelected <> nil) and (FSelected.RepoId <> '') then
  begin
    Dir := ExcludeTrailingPathDelimiter(RepoPathFor(FSelected.RepoId));
    if DirectoryExists(Dir) then
      FDepsProjectPath := Dir;
  end;
  if (FDepsProjectPath = '') and (FDepsProjectPaths.Count > 0) then
  begin
    FDepsProjectIdx := 0;
    FDepsProjectPath := FDepsProjectPaths[0];
  end
  else if FDepsProjectPath <> '' then
    for I := 0 to FDepsProjectPaths.Count - 1 do
      if SameText(FDepsProjectPaths[I], FDepsProjectPath) then
      begin
        FDepsProjectIdx := I;
        Break;
      end;
  if Trim(GOptions.SiteBase) = '' then
    GOptions.SiteBase := 'https://zpascal.net';
  if Trim(GTorchVariant) = '' then
    GTorchVariant := LoadTorchVariantPreference;
  Invalidate;
end;

procedure TZStudioMainForm.CloseDeps;
begin
  FDepsOpen := False;
  FActiveEdit := 0;
  FHoverId := '';
  Invalidate;
end;

function TZStudioMainForm.DepsDestDir: string;
var
  Spec: TZDependencyAsset;
begin
  if FDepsToProject and (Trim(FDepsProjectPath) <> '') then
    Result := IncludeTrailingPathDelimiter(ExcludeTrailingPathDelimiter(FDepsProjectPath)) +
      '.zstudio' + PathDelim + 'deps'
  else if FDepsTab = 3 then
    Result := IncludeTrailingPathDelimiter(LocalAppDir) + 'deps' + PathDelim + 'custom'
  else
  begin
    Spec := DependencyAssetAt(FDepsSelAsset);
    Result := IncludeTrailingPathDelimiter(LocalAppDir) + 'deps' + PathDelim +
      SafeFileComponent(Spec.Category) + PathDelim + SafeFileComponent(Spec.Platform);
  end;
end;

procedure TZStudioMainForm.DepsSetResult(Ok: Boolean; const Msg: string; IsError: Boolean = False);
begin
  FDepsResultOk := Ok;
  FDepsResultIsError := IsError;
  FDepsResultText := Msg;
  Invalidate;
end;

procedure TZStudioMainForm.StartDepsAssetDownload;
var
  Raw, Rest, OneUrl, DestDir, SiteBase: string;
  P, J, K, N: Integer;
  Channels, OneChannels: TZDownloadChannels;
  Dup: Boolean;
  Spec: TZDependencyAsset;
  Worker: TZStudioWorker;
begin
  if FBusy then
  begin
    Notify('已有后台任务正在运行，请等待完成或点击“取消”。', 0);
    Exit;
  end;
  if FDepsTab = 3 then
  begin
    Raw := Trim(FDepsUrl);
    if Raw = '' then
    begin
      Notify('请先粘贴要下载的 URL（多个备用直链用 | 分隔）。', 0);
      FActiveEdit := 30;
      FSearchCaret := 0;
      Invalidate;
      Exit;
    end;
    SiteBase := Trim(GOptions.SiteBase);
    if SiteBase = '' then
      SiteBase := 'https://zpascal.net';
    Channels := nil;
    Rest := Raw;
    while Trim(Rest) <> '' do
    begin
      P := Pos('|', Rest);
      if P > 0 then
      begin
        OneUrl := Trim(Copy(Rest, 1, P - 1));
        Rest := Copy(Rest, P + 1, MaxInt);
      end
      else
      begin
        OneUrl := Trim(Rest);
        Rest := '';
      end;
      if OneUrl = '' then
        Continue;
      OneChannels := ResolveCustomDownloadChannels(OneUrl, SiteBase);
      for J := 0 to High(OneChannels) do
      begin
        Dup := False;
        for K := 0 to High(Channels) do
          if SameText(Channels[K].Url, OneChannels[J].Url) then
          begin
            Dup := True;
            Break;
          end;
        if not Dup then
        begin
          N := Length(Channels);
          SetLength(Channels, N + 1);
          Channels[N] := OneChannels[J];
          if Channels[N].Key = 'direct' then
            Channels[N].Caption := '直链 ' + IntToStr(N + 1);
        end;
      end;
    end;
    if Length(Channels) = 0 then
    begin
      Notify('没有可用的 URL。', 0);
      Exit;
    end;
    DestDir := DepsDestDir;
    FDepsResultText := '';
    FDepsResultIsError := False;
    Worker := TZStudioWorker.CreateAssetDownload(Channels, DestDir, 'auto');
    StartWorker(Worker, 'asset-download', 'custom-url', '');
    Exit;
  end;

  if (FDepsSelAsset < 0) or (FDepsSelAsset >= DependencyAssetCount) then
    FDepsSelAsset := 0;
  Spec := DependencyAssetAt(FDepsSelAsset);
  SiteBase := Trim(GOptions.SiteBase);
  if SiteBase = '' then
    SiteBase := 'https://zpascal.net';
  Channels := ResolveDependencyChannels(Spec, SiteBase);
  if Length(Channels) = 0 then
  begin
    Notify('当前依赖没有可用下载通道。', 2);
    Exit;
  end;
  DestDir := DepsDestDir;
  FDepsResultText := '';
  FDepsResultIsError := False;
  Worker := TZStudioWorker.CreateAssetDownload(Channels, DestDir, FDepsPreferredSource);
  StartWorker(Worker, 'asset-download', Spec.Id, '');
end;

procedure TZStudioMainForm.StartDepsProjectEnv;
var
  Dir: string;
  Worker: TZStudioWorker;
  Variant: string;
begin
  if FBusy then
  begin
    Notify('已有后台任务正在运行，请等待完成或点击“取消”。', 0);
    Exit;
  end;
  Dir := Trim(FDepsProjectPath);
  if (Dir = '') or (not DirectoryExists(Dir)) then
  begin
    Notify('请先选择或粘贴一个已下载到本机的项目目录。', 0);
    FActiveEdit := 32;
    FSearchCaret := Length(FDepsProjectPath);
    Invalidate;
    Exit;
  end;
  Variant := NormalizeTorchVariant(GTorchVariant);
  if Variant = '' then
    Variant := 'auto';
  FDepsResultText := '';
  FDepsResultIsError := False;
  Worker := TZStudioWorker.CreateProjectEnv(Dir, Trim(FDepsPythonVersion), Variant, FPaths, True);
  StartWorker(Worker, 'project-env', ExtractFileName(ExcludeTrailingPathDelimiter(Dir)), '');
end;

procedure TZStudioMainForm.HandleDepsClick(X, Y: Integer);
var
  I: Integer;
  Spec: TZDependencyAsset;
  Txt: string;
begin
  if not Hit(FRectDepsCard, X, Y) then
  begin
    CloseDeps;
    Exit;
  end;
  if Hit(FRectDepsClose, X, Y) then
  begin
    CloseDeps;
    Exit;
  end;
  if FBusy and Hit(FRectDepsCancel, X, Y) then
  begin
    if FWorker <> nil then
    begin
      FWorker.RequestCancel;
      FTaskCancelPending := True;
      Invalidate;
    end;
    Exit;
  end;
  for I := 0 to 3 do
    if Hit(FRectDepsTabs[I], X, Y) then
    begin
      FDepsTab := I;
      FActiveEdit := 0;
      FDepsResultText := '';
      if I <= 1 then
      begin
        Spec := DependencyAssetAt(FDepsSelAsset);
        if (I = 0) and (Pos('LingoFuse', Spec.Category) = 0) then
          FDepsSelAsset := 0
        else if (I = 1) and (Pos('C/C++', Spec.Category) = 0) then
          FDepsSelAsset := 12;
      end;
      Invalidate;
      Exit;
    end;

  if FDepsTab <= 1 then
  begin
    for I := 0 to Min(FDepsItemMapCount, 16) - 1 do
      if Hit(FRectDepsItems[I], X, Y) then
      begin
        FDepsSelAsset := FDepsItemIndex[I];
        FDepsResultText := '';
        Invalidate;
        Exit;
      end;
    for I := 0 to 3 do
      if (FDepsChannelKeys[I] <> '') and Hit(FRectDepsChannels[I], X, Y) then
      begin
        FDepsPreferredSource := FDepsChannelKeys[I];
        Invalidate;
        Exit;
      end;
    if Hit(FRectDepsDestGlobal, X, Y) then
    begin
      FDepsToProject := False;
      Invalidate;
      Exit;
    end;
    if Hit(FRectDepsDestProject, X, Y) then
    begin
      FDepsToProject := True;
      Invalidate;
      Exit;
    end;
    if Hit(FRectDepsGo, X, Y) then
    begin
      StartDepsAssetDownload;
      Exit;
    end;
  end
  else if FDepsTab = 3 then
  begin
    if Hit(FRectDepsUrlField, X, Y) then
    begin
      FActiveEdit := 30;
      FSearchCaret := Length(FDepsUrl);
      Invalidate;
      Exit;
    end;
    if Hit(FRectDepsUrlPaste, X, Y) then
    begin
      Txt := Clipboard.AsText;
      Txt := StringReplace(Txt, #13, '', [rfReplaceAll]);
      Txt := StringReplace(Txt, #10, '', [rfReplaceAll]);
      FDepsUrl := Trim(Txt);
      FActiveEdit := 30;
      FSearchCaret := Length(FDepsUrl);
      Invalidate;
      Exit;
    end;
    if Hit(FRectDepsUrlClear, X, Y) then
    begin
      FDepsUrl := '';
      FActiveEdit := 30;
      FSearchCaret := 0;
      Invalidate;
      Exit;
    end;
    if Hit(FRectDepsDestGlobal, X, Y) then
    begin
      FDepsToProject := False;
      Invalidate;
      Exit;
    end;
    if Hit(FRectDepsDestProject, X, Y) then
    begin
      FDepsToProject := True;
      Invalidate;
      Exit;
    end;
    if Hit(FRectDepsGo, X, Y) then
    begin
      StartDepsAssetDownload;
      Exit;
    end;
  end
  else if FDepsTab = 2 then
  begin
    if Hit(FRectDepsPyProjField, X, Y) then
    begin
      FActiveEdit := 32;
      FSearchCaret := Length(FDepsProjectPath);
      Invalidate;
      Exit;
    end;
    if Hit(FRectDepsPyVerField, X, Y) then
    begin
      FActiveEdit := 31;
      FSearchCaret := Length(FDepsPythonVersion);
      Invalidate;
      Exit;
    end;
    if Hit(FRectDepsPyProjCycle, X, Y) then
    begin
      if FDepsProjectPaths.Count = 0 then
        RefreshDepsProjects;
      if FDepsProjectPaths.Count > 0 then
      begin
        FDepsProjectIdx := (FDepsProjectIdx + 1) mod FDepsProjectPaths.Count;
        FDepsProjectPath := FDepsProjectPaths[FDepsProjectIdx];
        FActiveEdit := 32;
        FSearchCaret := Length(FDepsProjectPath);
        Invalidate;
      end;
      Exit;
    end;
    if Hit(FRectDepsPyProjPaste, X, Y) then
    begin
      FDepsProjectPath := ExcludeTrailingPathDelimiter(Trim(Clipboard.AsText));
      FActiveEdit := 32;
      FSearchCaret := Length(FDepsProjectPath);
      Invalidate;
      Exit;
    end;
    if Hit(FRectDepsPyTorch, X, Y) then
    begin
      GTorchVariant := NextTorchVariant(GTorchVariant);
      SaveTorchVariantPreference(GTorchVariant);
      Invalidate;
      Exit;
    end;
    if Hit(FRectDepsGo, X, Y) then
    begin
      StartDepsProjectEnv;
      Exit;
    end;
  end;
  FActiveEdit := 0;
  Invalidate;
end;

procedure TZStudioMainForm.PaintDeps(W, H: Integer);
var
  CX, CY, CW, CH, TabW, BodyTop, BodyBottom, FooterY, LeftW, RightX, RightW: Single;
  I, J, MapIdx, Col, Row, X0, Y0: Integer;
  CardW, RowH, PillsW, Pct: Single;
  Labels: array[0..3] of string;
  Sel, Hov, BusyHere, HasProj, Act: Boolean;
  Spec: TZDependencyAsset;
  Channels: TZDownloadChannels;
  PathText, StageLine, StateLine: string;
begin
  if not FDepsOpen then
    Exit;
  CW := W - 70;
  if CW > 1000 then
    CW := 1000;
  CX := (W - CW) / 2;
  CH := H - 60;
  if CH > 710 then
    CH := 710;
  CY := (H - CH) / 2;
  FRectDeps := R(CX, CY, CW, CH);
  FRectDepsCard := FRectDeps;
  FSurface.FillRect(0, 0, W, H, P_OVERLAY);
  FSurface.FillRoundRect(CX + 4, CY + 7, CW, CH, 22, P_SETTINGS_SHADOW);
  FSurface.FillRoundRectGradient(CX, CY, CW, CH, 22, P_SETTINGS_BG1, P_SETTINGS_BG2, True);
  FSurface.StrokeRoundRect(CX, CY, CW, CH, 22, P_SETTINGS_BORDER, 1.4);

  FSurface.Text('依赖库下载中心', CX + 28, CY + 20, 200, 21, C_TEXT, True);
  FSurface.Text('多平台动态库 · C/C++ 运行库 · Python/Torch 独立环境 · 任意链接多源回退',
    CX + 212, CY + 29, CW - 300, 12.5, C_MUTED, False, zaLeft, True);
  FRectDepsClose := R(CX + CW - 50, CY + 18, 32, 32);
  if FHoverId = 'depclose' then
    FSurface.FillRoundRect(FRectDepsClose.X, FRectDepsClose.Y, 32, 32, 10, P_CLEAR_HOVER)
  else
    FSurface.FillRoundRect(FRectDepsClose.X, FRectDepsClose.Y, 32, 32, 10, P_CLEAR_BG);
  FSurface.Line(FRectDepsClose.X + 11, FRectDepsClose.Y + 11,
    FRectDepsClose.X + 21, FRectDepsClose.Y + 21, C_MUTED, 1.7);
  FSurface.Line(FRectDepsClose.X + 21, FRectDepsClose.Y + 11,
    FRectDepsClose.X + 11, FRectDepsClose.Y + 21, C_MUTED, 1.7);

  Labels[0] := 'LingoFuse 动态库';
  Labels[1] := 'C/C++ 运行库';
  Labels[2] := 'Python / Torch';
  Labels[3] := '任意 URL';
  TabW := (CW - 56 - 18) / 4;
  for I := 0 to 3 do
  begin
    FRectDepsTabs[I] := R(CX + 28 + I * (TabW + 6), CY + 70, TabW, 36);
    Sel := FDepsTab = I;
    Hov := FHoverId = 'deptab:' + IntToStr(I);
    if Sel then
    begin
      FSurface.FillRoundRectGradient(FRectDepsTabs[I].X, FRectDepsTabs[I].Y, TabW, 36, 12,
        C_GRAD_A, C_GRAD_B, False);
      FSurface.Text(Labels[I], FRectDepsTabs[I].X, FRectDepsTabs[I].Y + 8, TabW, 14, C_ON_GRAD, True, zaCenter);
    end
    else
    begin
      if Hov then
        FSurface.FillRoundRect(FRectDepsTabs[I].X, FRectDepsTabs[I].Y, TabW, 36, 12, P_CHIP_HOVER)
      else
        FSurface.FillRoundRect(FRectDepsTabs[I].X, FRectDepsTabs[I].Y, TabW, 36, 12, P_CHIP_BG);
      FSurface.StrokeRoundRect(FRectDepsTabs[I].X, FRectDepsTabs[I].Y, TabW, 36, 12, P_CHIP_BORDER, 1);
      FSurface.Text(Labels[I], FRectDepsTabs[I].X, FRectDepsTabs[I].Y + 8, TabW, 14, C_MUTED, False, zaCenter);
    end;
  end;

  BodyTop := CY + 120;
  BodyBottom := CY + CH - 98;
  FooterY := CY + CH - 84;

  if FDepsTab <= 1 then
  begin
    LeftW := 392;
    FSurface.Text('选择平台 / 库', CX + 28, BodyTop, LeftW, 13, C_LABEL, True);
    MapIdx := 0;
    CardW := (LeftW - 10) / 2;
    RowH := 60;
    Y0 := Round(BodyTop + 28);
    for I := 0 to DependencyAssetCount - 1 do
    begin
      Spec := DependencyAssetAt(I);
      if (FDepsTab = 0) and (Pos('LingoFuse', Spec.Category) = 0) then
        Continue;
      if (FDepsTab = 1) and (Pos('C/C++', Spec.Category) = 0) then
        Continue;
      if MapIdx >= 16 then
        Break;
      Col := MapIdx mod 2;
      Row := MapIdx div 2;
      X0 := Round(CX + 28 + Col * (CardW + 10));
      FRectDepsItems[MapIdx] := R(X0, Y0 + Row * (RowH + 8), CardW, RowH);
      FDepsItemIndex[MapIdx] := I;
      Sel := FDepsSelAsset = I;
      Hov := FHoverId = 'depitem:' + IntToStr(MapIdx);
      if Sel then
      begin
        FSurface.FillRoundRect(X0, Y0 + Row * (RowH + 8), CardW, RowH, 12, P_SEL_BG_A);
        FSurface.StrokeRoundRect(X0, Y0 + Row * (RowH + 8), CardW, RowH, 12, C_CYAN, 1.4);
      end
      else
      begin
        if Hov then
          FSurface.FillRoundRect(X0, Y0 + Row * (RowH + 8), CardW, RowH, 12, P_CHIP_HOVER)
        else
          FSurface.FillRoundRect(X0, Y0 + Row * (RowH + 8), CardW, RowH, 12, P_TILE_BG);
        FSurface.StrokeRoundRect(X0, Y0 + Row * (RowH + 8), CardW, RowH, 12, P_TILE_BORDER, 1);
      end;
      FSurface.Text(Spec.Platform, X0 + 12, Y0 + Row * (RowH + 8) + 10, CardW - 24, 13.5,
        IfThenZ(Sel, C_CYAN, C_TEXT), True, zaLeft, True);
      FSurface.Text(Spec.Title, X0 + 12, Y0 + Row * (RowH + 8) + 33, CardW - 24, 11.5,
        C_MUTED, False, zaLeft, True);
      Inc(MapIdx);
    end;
    FDepsItemMapCount := MapIdx;
    if (FDepsSelAsset < 0) or (FDepsSelAsset >= DependencyAssetCount) then
      FDepsSelAsset := 0;
    Spec := DependencyAssetAt(FDepsSelAsset);
    RightX := CX + 28 + LeftW + 16;
    RightW := CW - 28 - 16 - LeftW - 28;
    FSurface.FillRoundRect(RightX, BodyTop, RightW, BodyBottom - BodyTop, 14, P_ENV_BG);
    FSurface.StrokeRoundRect(RightX, BodyTop, RightW, BodyBottom - BodyTop, 14, P_ENV_BORDER, 1);
    FSurface.Text(Spec.Title, RightX + 18, BodyTop + 16, RightW - 36, 17, C_TEXT, True, zaLeft, True);
    FSurface.Text(Spec.Category + '  ·  Release ' + Spec.RepoSlug + ' @ ' + Spec.Tag,
      RightX + 18, BodyTop + 44, RightW - 36, 12, C_CYAN, False, zaLeft, True);
    FSurface.Paragraph(Spec.Detail, RightX + 18, BodyTop + 68, RightW - 36, 13, C_BODY, False, 1.5);
    FSurface.Text('文件：' + Spec.Asset, RightX + 18, BodyTop + 124, RightW - 36, 12.5, C_MUTED, False, zaLeft, True);

    FSurface.Text('下载源（首选源失败自动依次回退）', RightX + 18, BodyTop + 158, RightW - 36, 12.5, C_LABEL, True);
    Channels := ResolveDependencyChannels(Spec, GOptions.SiteBase);
    FDepsChannelKeys[0] := 'auto'; FRectDepsChannels[0] := R(RightX + 18, BodyTop + 184, 88, 32);
    FDepsChannelKeys[1] := ''; FRectDepsChannels[1] := R(0, 0, 0, 0);
    FDepsChannelKeys[2] := ''; FRectDepsChannels[2] := R(0, 0, 0, 0);
    FDepsChannelKeys[3] := ''; FRectDepsChannels[3] := R(0, 0, 0, 0);
    for J := 0 to Min(Length(Channels) - 1, 2) do
    begin
      FDepsChannelKeys[J + 1] := Channels[J].Key;
      FRectDepsChannels[J + 1] := R(RightX + 18 + (J + 1) * 96, BodyTop + 184, 88, 32);
    end;
    for J := 0 to 3 do
      if FDepsChannelKeys[J] <> '' then
      begin
        Sel := SameText(FDepsPreferredSource, FDepsChannelKeys[J]) or
          ((FDepsChannelKeys[J] = 'auto') and ((FDepsPreferredSource = '') or SameText(FDepsPreferredSource, 'auto')));
        if Sel then
        begin
          FSurface.FillRoundRect(FRectDepsChannels[J].X, FRectDepsChannels[J].Y, 88, 32, 16, P_SEL_BG_A);
          FSurface.StrokeRoundRect(FRectDepsChannels[J].X, FRectDepsChannels[J].Y, 88, 32, 16, C_CYAN, 1.3);
        end
        else
        begin
          FSurface.FillRoundRect(FRectDepsChannels[J].X, FRectDepsChannels[J].Y, 88, 32, 16, P_CHIP_BG);
          FSurface.StrokeRoundRect(FRectDepsChannels[J].X, FRectDepsChannels[J].Y, 88, 32, 16, P_CHIP_BORDER, 1);
        end;
        if FDepsChannelKeys[J] = 'auto' then
          PathText := '自动回退'
        else if FDepsChannelKeys[J] = 'zpascal' then
          PathText := '站内镜像'
        else if FDepsChannelKeys[J] = 'github' then
          PathText := 'GitHub'
        else if FDepsChannelKeys[J] = 'gitee' then
          PathText := 'Gitee'
        else
          PathText := FDepsChannelKeys[J];
        FSurface.Text(PathText, FRectDepsChannels[J].X, FRectDepsChannels[J].Y + 8, 88, 12.5,
          IfThenZ(Sel, C_CYAN, C_MUTED), Sel, zaCenter);
      end;

    FSurface.Text('保存位置', RightX + 18, BodyTop + 234, RightW - 36, 12.5, C_LABEL, True);
    FRectDepsDestGlobal := R(RightX + 18, BodyTop + 260, 148, 32);
    FRectDepsDestProject := R(RightX + 174, BodyTop + 260, 178, 32);
    Sel := not FDepsToProject;
    if Sel then
    begin
      FSurface.FillRoundRect(FRectDepsDestGlobal.X, FRectDepsDestGlobal.Y, 148, 32, 16, P_SEL_BG_A);
      FSurface.StrokeRoundRect(FRectDepsDestGlobal.X, FRectDepsDestGlobal.Y, 148, 32, 16, C_CYAN, 1.3);
    end
    else
    begin
      FSurface.FillRoundRect(FRectDepsDestGlobal.X, FRectDepsDestGlobal.Y, 148, 32, 16, P_CHIP_BG);
      FSurface.StrokeRoundRect(FRectDepsDestGlobal.X, FRectDepsDestGlobal.Y, 148, 32, 16, P_CHIP_BORDER, 1);
    end;
    FSurface.Text('全局依赖目录', FRectDepsDestGlobal.X, FRectDepsDestGlobal.Y + 8, 148, 12.5,
      IfThenZ(Sel, C_CYAN, C_MUTED), Sel, zaCenter);
    Sel := FDepsToProject;
    if Sel then
    begin
      FSurface.FillRoundRect(FRectDepsDestProject.X, FRectDepsDestProject.Y, 178, 32, 16, P_SEL_BG_A);
      FSurface.StrokeRoundRect(FRectDepsDestProject.X, FRectDepsDestProject.Y, 178, 32, 16, C_CYAN, 1.3);
    end
    else
    begin
      FSurface.FillRoundRect(FRectDepsDestProject.X, FRectDepsDestProject.Y, 178, 32, 16, P_CHIP_BG);
      FSurface.StrokeRoundRect(FRectDepsDestProject.X, FRectDepsDestProject.Y, 178, 32, 16, P_CHIP_BORDER, 1);
    end;
    FSurface.Text('当前项目 .zstudio\deps', FRectDepsDestProject.X, FRectDepsDestProject.Y + 8, 178, 12.5,
      IfThenZ(Sel, C_CYAN, C_MUTED), Sel, zaCenter);
    FSurface.Text('→ ' + DepsDestDir, RightX + 18, BodyTop + 300, RightW - 36, 11.5, C_MUTED, False, zaLeft, True);
    FRectDepsGo := R(RightX + 18, BodyBottom - 56, RightW - 36, 42);
    if FBusy then
    begin
      FSurface.FillRoundRect(FRectDepsGo.X, FRectDepsGo.Y, FRectDepsGo.W, 42, 12, P_PRIMARY_DIS_BG);
      FSurface.Text('后台任务进行中…', FRectDepsGo.X, FRectDepsGo.Y + 11, FRectDepsGo.W, 14, C_DIM, True, zaCenter);
    end
    else
    begin
      FSurface.FillRoundRectGradient(FRectDepsGo.X, FRectDepsGo.Y, FRectDepsGo.W, 42, 12,
        IfThenZ(FHoverId = 'depgo', C_GRAD_A_HOVER, C_GRAD_A),
        IfThenZ(FHoverId = 'depgo', C_GRAD_B_HOVER, C_GRAD_B), False);
      FSurface.Text('开始下载 · 自动回退多源', FRectDepsGo.X, FRectDepsGo.Y + 11, FRectDepsGo.W, 14, C_ON_GRAD, True, zaCenter);
    end;
  end
  else if FDepsTab = 2 then
  begin
    LeftW := (CW - 56 - 16) / 2;
    RightX := CX + 28 + LeftW + 16;
    RightW := LeftW;
    FSurface.FillRoundRect(CX + 28, BodyTop, LeftW, BodyBottom - BodyTop, 14, P_ENV_BG);
    FSurface.StrokeRoundRect(CX + 28, BodyTop, LeftW, BodyBottom - BodyTop, 14, P_ENV_BORDER, 1);
    FSurface.Text('当前项目独立环境', CX + 44, BodyTop + 14, LeftW - 32, 16, C_TEXT, True);
    FSurface.Text('项目目录', CX + 44, BodyTop + 46, 120, 12, C_LABEL, True);
    FRectDepsPyProjCycle := R(CX + 28 + LeftW - 16 - 118, BodyTop + 68, 66, 34);
    FRectDepsPyProjPaste := R(CX + 28 + LeftW - 16 - 46, BodyTop + 68, 46, 34);
    FRectDepsPyProjField := R(CX + 44, BodyTop + 68, LeftW - 32 - 128, 34);
    if FActiveEdit = 32 then
      FSurface.FillRoundRect(FRectDepsPyProjField.X, FRectDepsPyProjField.Y, FRectDepsPyProjField.W, 34, 10, P_INPUT_FOCUS_BG)
    else
      FSurface.FillRoundRect(FRectDepsPyProjField.X, FRectDepsPyProjField.Y, FRectDepsPyProjField.W, 34, 10, P_INPUT_BG);
    FSurface.StrokeRoundRect(FRectDepsPyProjField.X, FRectDepsPyProjField.Y, FRectDepsPyProjField.W, 34, 10,
      IfThenZ(FActiveEdit = 32, P_INPUT_FOCUS_BORDER, P_INPUT_BORDER), 1);
    if FDepsProjectPath = '' then
      FSurface.Text('粘贴或切换一个本地项目目录…', FRectDepsPyProjField.X + 10, FRectDepsPyProjField.Y + 9,
        FRectDepsPyProjField.W - 16, 12.5, C_DIM, False, zaLeft, True)
    else
      FSurface.Text(FDepsProjectPath, FRectDepsPyProjField.X + 10, FRectDepsPyProjField.Y + 9,
        FRectDepsPyProjField.W - 16, 12.5, C_TEXT, False, zaLeft, True);
    FSurface.FillRoundRect(FRectDepsPyProjCycle.X, FRectDepsPyProjCycle.Y, 66, 34, 9, P_BROWSE_BG);
    FSurface.StrokeRoundRect(FRectDepsPyProjCycle.X, FRectDepsPyProjCycle.Y, 66, 34, 9, P_BROWSE_BORDER, 1);
    FSurface.Text('切换', FRectDepsPyProjCycle.X, FRectDepsPyProjCycle.Y + 9, 66, 12.5, C_CYAN, True, zaCenter);
    FSurface.FillRoundRect(FRectDepsPyProjPaste.X, FRectDepsPyProjPaste.Y, 46, 34, 9, P_BROWSE_BG);
    FSurface.StrokeRoundRect(FRectDepsPyProjPaste.X, FRectDepsPyProjPaste.Y, 46, 34, 9, P_BROWSE_BORDER, 1);
    FSurface.Text('粘贴', FRectDepsPyProjPaste.X, FRectDepsPyProjPaste.Y + 9, 46, 12, C_MUTED, False, zaCenter);
    if FDepsProjectPaths.Count > 0 then
      FSurface.Text('已发现 ' + IntToStr(FDepsProjectPaths.Count) + ' 个本地项目，可点“切换”轮换',
        CX + 44, BodyTop + 106, LeftW - 32, 11.5, C_MUTED, False, zaLeft, True);

    FSurface.Text('Python 版本（仅作用于当前项目）', CX + 44, BodyTop + 146, LeftW - 32, 12, C_LABEL, True);
    FRectDepsPyVerField := R(CX + 44, BodyTop + 170, LeftW - 32, 36);
    if FActiveEdit = 31 then
      FSurface.FillRoundRect(FRectDepsPyVerField.X, FRectDepsPyVerField.Y, FRectDepsPyVerField.W, 36, 10, P_INPUT_FOCUS_BG)
    else
      FSurface.FillRoundRect(FRectDepsPyVerField.X, FRectDepsPyVerField.Y, FRectDepsPyVerField.W, 36, 10, P_INPUT_BG);
    FSurface.StrokeRoundRect(FRectDepsPyVerField.X, FRectDepsPyVerField.Y, FRectDepsPyVerField.W, 36, 10,
      IfThenZ(FActiveEdit = 31, P_INPUT_FOCUS_BORDER, P_INPUT_BORDER), 1);
    if FDepsPythonVersion = '' then
      FSurface.Text('留空 = 默认/内嵌 Python 3.12；可填 3.11、3.10 等', FRectDepsPyVerField.X + 12, FRectDepsPyVerField.Y + 10,
        FRectDepsPyVerField.W - 20, 12.5, C_DIM, False, zaLeft, True)
    else
      FSurface.Text(FDepsPythonVersion, FRectDepsPyVerField.X + 12, FRectDepsPyVerField.Y + 10,
        FRectDepsPyVerField.W - 20, 13, C_TEXT, False);
    FSurface.Text('按项目独立解析多版本；找不到指定版本会明确报错，不会偷换。',
      CX + 44, BodyTop + 216, LeftW - 32, 11.5, C_MUTED, False, zaLeft, True);

    FSurface.Text('PyTorch 后端', CX + 44, BodyTop + 256, 150, 12, C_LABEL, True);
    FRectDepsPyTorch := R(CX + 44, BodyTop + 280, 186, 38);
    FSurface.FillRoundRect(FRectDepsPyTorch.X, FRectDepsPyTorch.Y, 186, 38, 19, P_SEL_BG_A);
    FSurface.StrokeRoundRect(FRectDepsPyTorch.X, FRectDepsPyTorch.Y, 186, 38, 19, C_CYAN, 1.3);
    FSurface.Text(TorchVariantDisplayName(GTorchVariant) + '  ▸', FRectDepsPyTorch.X, FRectDepsPyTorch.Y + 10, 186, 13.5, C_CYAN, True, zaCenter);
    FSurface.Text('自动识别 GPU；大包走国内 PyTorch 镜像，CUDA 失败自动回退 CPU。',
      CX + 44, BodyTop + 330, LeftW - 32, 12, C_MUTED, False, zaLeft, True);
    FSurface.Text('pip 依赖：6 个国内镜像测速，失败自动切换；每项目独立缓存与 .venv。',
      CX + 44, BodyTop + 356, LeftW - 32, 12, C_MUTED, False, zaLeft, True);

    FRectDepsGo := R(CX + 44, BodyBottom - 58, LeftW - 32, 44);
    if FBusy then
    begin
      FSurface.FillRoundRect(FRectDepsGo.X, FRectDepsGo.Y, FRectDepsGo.W, 44, 12, P_PRIMARY_DIS_BG);
      FSurface.Text('后台任务进行中…', FRectDepsGo.X, FRectDepsGo.Y + 12, FRectDepsGo.W, 14, C_DIM, True, zaCenter);
    end
    else
    begin
      FSurface.FillRoundRectGradient(FRectDepsGo.X, FRectDepsGo.Y, FRectDepsGo.W, 44, 12,
        IfThenZ(FHoverId = 'depgo', C_GRAD_A_HOVER, C_GRAD_A),
        IfThenZ(FHoverId = 'depgo', C_GRAD_B_HOVER, C_GRAD_B), False);
      FSurface.Text('一键准备此项目环境（含 PyTorch）', FRectDepsGo.X, FRectDepsGo.Y + 12, FRectDepsGo.W, 14, C_ON_GRAD, True, zaCenter);
    end;

    FSurface.FillRoundRect(RightX, BodyTop, RightW, BodyBottom - BodyTop, 14, P_ENV_BG);
    FSurface.StrokeRoundRect(RightX, BodyTop, RightW, BodyBottom - BodyTop, 14, P_ENV_BORDER, 1);
    FSurface.Text('每个项目分开，互不污染', RightX + 18, BodyTop + 14, RightW - 36, 16, C_TEXT, True);
    FSurface.Paragraph(
      '• 每个项目独立的 .venv，可使用不同 Python 版本' + LineEnding +
      '• .zstudio/env.json 固定记录本项目的 Python、Torch 后端与镜像' + LineEnding +
      '• run-project.cmd / run-project.sh 自动激活本项目环境执行脚本' + LineEnding +
      '• 下载的动态库放入本项目 .zstudio/deps，脚本已自动加入 PATH' + LineEnding +
      '• 切换版本或 CUDA/CPU 只重建当前项目的 .venv，旧环境移走备份' + LineEnding +
      '• 项目有 requirements.txt 时自动安装；无依赖时也会建好隔离环境',
      RightX + 18, BodyTop + 46, RightW - 36, 12.5, C_BODY, False, 1.65);
    HasProj := (FDepsProjectPath <> '') and DirectoryExists(FDepsProjectPath);
    if HasProj then
    begin
      Act := FileExists(IncludeTrailingPathDelimiter(FDepsProjectPath) + '.venv' + PathDelim + '.zstudio-ready');
      if Act then
      begin
        FSurface.FillRoundRect(RightX + 18, BodyBottom - 112, RightW - 36, 92, 12, P_ROW_READY);
        FSurface.StrokeRoundRect(RightX + 18, BodyBottom - 112, RightW - 36, 92, 12, C_CYAN, 1);
        FSurface.Text('环境已配置', RightX + 32, BodyBottom - 100, 120, 12.5, C_GREEN, True);
        FSurface.Text('Python ' + IfThenStrUI(ReadProjectPythonVersion(FDepsProjectPath) <> '', ReadProjectPythonVersion(FDepsProjectPath), '默认') +
          ' · Torch ' + TorchVariantDisplayName(ReadProjectTorchVariant(FDepsProjectPath, 'auto')),
          RightX + 32, BodyBottom - 78, RightW - 60, 12.5, C_TEXT, True, zaLeft, True);
        FSurface.Text('项目脚本：run-project.cmd / run-project.sh（自动激活 .venv）',
          RightX + 32, BodyBottom - 54, RightW - 60, 11.5, C_MUTED, False, zaLeft, True);
      end
      else
      begin
        FSurface.FillRoundRect(RightX + 18, BodyBottom - 112, RightW - 36, 92, 12, P_TILE_BG);
        FSurface.StrokeRoundRect(RightX + 18, BodyBottom - 112, RightW - 36, 92, 12, P_TILE_BORDER, 1);
        FSurface.Text('尚未配置', RightX + 32, BodyBottom - 100, 120, 12.5, C_AMBER, True);
        FSurface.Text('点击左侧按钮后自动创建 .venv、env.json 与运行脚本',
          RightX + 32, BodyBottom - 72, RightW - 60, 12, C_MUTED, False, zaLeft, True);
      end;
    end
    else
    begin
      FSurface.FillRoundRect(RightX + 18, BodyBottom - 112, RightW - 36, 92, 12, P_TILE_BG);
      FSurface.StrokeRoundRect(RightX + 18, BodyBottom - 112, RightW - 36, 92, 12, P_TILE_BORDER, 1);
      FSurface.Text('等待选择项目', RightX + 32, BodyBottom - 100, 160, 12.5, C_AMBER, True);
      FSurface.Text('先在左侧粘贴项目目录，或点“切换”选择已下载项目',
        RightX + 32, BodyBottom - 72, RightW - 60, 12, C_MUTED, False, zaLeft, True);
    end;
  end
  else
  begin
    LeftW := CW - 56;
    FSurface.FillRoundRect(CX + 28, BodyTop, LeftW, BodyBottom - BodyTop, 14, P_ENV_BG);
    FSurface.StrokeRoundRect(CX + 28, BodyTop, LeftW, BodyBottom - BodyTop, 14, P_ENV_BORDER, 1);
    FSurface.Text('任意 URL / 直链多源下载', CX + 48, BodyTop + 18, 320, 16, C_TEXT, True);
    FSurface.Text('支持任意安装包、压缩包、模型、DLL；GitHub/Gitee Release 链接自动展开站点 + GitHub + Gitee 三源；可用 | 分隔多个备用直链。',
      CX + 48, BodyTop + 48, LeftW - 40, 12.5, C_MUTED, False, zaLeft, True);
    FSurface.Text('URL（可粘贴多个备用源，用 | 分隔）', CX + 48, BodyTop + 84, LeftW - 40, 12.5, C_LABEL, True);
    FRectDepsUrlField := R(CX + 48, BodyTop + 108, LeftW - 40 - 176, 44);
    if FActiveEdit = 30 then
      FSurface.FillRoundRect(FRectDepsUrlField.X, FRectDepsUrlField.Y, FRectDepsUrlField.W, 44, 11, P_INPUT_FOCUS_BG)
    else
      FSurface.FillRoundRect(FRectDepsUrlField.X, FRectDepsUrlField.Y, FRectDepsUrlField.W, 44, 11, P_INPUT_BG);
    FSurface.StrokeRoundRect(FRectDepsUrlField.X, FRectDepsUrlField.Y, FRectDepsUrlField.W, 44, 11,
      IfThenZ(FActiveEdit = 30, P_INPUT_FOCUS_BORDER, P_INPUT_BORDER), 1.2);
    FSurface.PushClipRect(FRectDepsUrlField.X + 10, FRectDepsUrlField.Y + 2, FRectDepsUrlField.W - 18, 40);
    if FDepsUrl = '' then
      FSurface.Text('例如 https://github.com/PassByYou888/.../releases/download/.../file.zip',
        FRectDepsUrlField.X + 12, FRectDepsUrlField.Y + 13, FRectDepsUrlField.W - 24, 13, C_DIM, False, zaLeft, True)
    else
    begin
      FSurface.Text(FDepsUrl, FRectDepsUrlField.X + 12, FRectDepsUrlField.Y + 12, 0, 13, C_TEXT, False);
      if FActiveEdit = 30 then
        FSurface.FillRect(FRectDepsUrlField.X + 12 + FSurface.TextWidth(Copy(FDepsUrl, 1, FSearchCaret), 13, False) + 1,
          FRectDepsUrlField.Y + 11, 1.5, 21, C_CYAN);
    end;
    FSurface.ResetClip;
    FRectDepsUrlPaste := R(CX + 48 + LeftW - 40 - 168, BodyTop + 108, 82, 44);
    FRectDepsUrlClear := R(CX + 48 + LeftW - 40 - 78, BodyTop + 108, 78, 44);
    FSurface.FillRoundRect(FRectDepsUrlPaste.X, FRectDepsUrlPaste.Y, 82, 44, 11, P_BROWSE_BG);
    FSurface.StrokeRoundRect(FRectDepsUrlPaste.X, FRectDepsUrlPaste.Y, 82, 44, 11, P_BROWSE_BORDER, 1);
    FSurface.Text('粘贴链接', FRectDepsUrlPaste.X, FRectDepsUrlPaste.Y + 13, 82, 13, C_CYAN, True, zaCenter);
    FSurface.FillRoundRect(FRectDepsUrlClear.X, FRectDepsUrlClear.Y, 78, 44, 11, P_CHIP_BG);
    FSurface.StrokeRoundRect(FRectDepsUrlClear.X, FRectDepsUrlClear.Y, 78, 44, 11, P_CHIP_BORDER, 1);
    FSurface.Text('清空', FRectDepsUrlClear.X, FRectDepsUrlClear.Y + 13, 78, 13, C_MUTED, False, zaCenter);

    FSurface.Text('保存位置', CX + 48, BodyTop + 176, 120, 12.5, C_LABEL, True);
    FRectDepsDestGlobal := R(CX + 48, BodyTop + 202, 148, 34);
    FRectDepsDestProject := R(CX + 204, BodyTop + 202, 184, 34);
    Sel := not FDepsToProject;
    if Sel then
    begin
      FSurface.FillRoundRect(FRectDepsDestGlobal.X, FRectDepsDestGlobal.Y, 148, 34, 17, P_SEL_BG_A);
      FSurface.StrokeRoundRect(FRectDepsDestGlobal.X, FRectDepsDestGlobal.Y, 148, 34, 17, C_CYAN, 1.3);
    end
    else
    begin
      FSurface.FillRoundRect(FRectDepsDestGlobal.X, FRectDepsDestGlobal.Y, 148, 34, 17, P_CHIP_BG);
      FSurface.StrokeRoundRect(FRectDepsDestGlobal.X, FRectDepsDestGlobal.Y, 148, 34, 17, P_CHIP_BORDER, 1);
    end;
    FSurface.Text('全局 custom 目录', FRectDepsDestGlobal.X, FRectDepsDestGlobal.Y + 9, 148, 12.5,
      IfThenZ(Sel, C_CYAN, C_MUTED), Sel, zaCenter);
    Sel := FDepsToProject;
    if Sel then
    begin
      FSurface.FillRoundRect(FRectDepsDestProject.X, FRectDepsDestProject.Y, 184, 34, 17, P_SEL_BG_A);
      FSurface.StrokeRoundRect(FRectDepsDestProject.X, FRectDepsDestProject.Y, 184, 34, 17, C_CYAN, 1.3);
    end
    else
    begin
      FSurface.FillRoundRect(FRectDepsDestProject.X, FRectDepsDestProject.Y, 184, 34, 17, P_CHIP_BG);
      FSurface.StrokeRoundRect(FRectDepsDestProject.X, FRectDepsDestProject.Y, 184, 34, 17, P_CHIP_BORDER, 1);
    end;
    FSurface.Text('当前项目 .zstudio\deps', FRectDepsDestProject.X, FRectDepsDestProject.Y + 9, 184, 12.5,
      IfThenZ(Sel, C_CYAN, C_MUTED), Sel, zaCenter);
    FSurface.Text('→ ' + DepsDestDir, CX + 48, BodyTop + 246, LeftW - 40, 12, C_MUTED, False, zaLeft, True);
    FSurface.Text('下载过程实时显示阶段、百分比与当前正在尝试的源；失败自动切换下一个源，全部失败才报错并保留日志。',
      CX + 48, BodyTop + 280, LeftW - 40, 12.5, C_BODY, False, zaLeft, True);
    FRectDepsGo := R(CX + 48, BodyBottom - 58, 320, 44);
    if FBusy then
    begin
      FSurface.FillRoundRect(FRectDepsGo.X, FRectDepsGo.Y, FRectDepsGo.W, 44, 12, P_PRIMARY_DIS_BG);
      FSurface.Text('后台任务进行中…', FRectDepsGo.X, FRectDepsGo.Y + 12, FRectDepsGo.W, 14, C_DIM, True, zaCenter);
    end
    else
    begin
      FSurface.FillRoundRectGradient(FRectDepsGo.X, FRectDepsGo.Y, FRectDepsGo.W, 44, 12,
        IfThenZ(FHoverId = 'depgo', C_GRAD_A_HOVER, C_GRAD_A),
        IfThenZ(FHoverId = 'depgo', C_GRAD_B_HOVER, C_GRAD_B), False);
      FSurface.Text('多源下载到本机', FRectDepsGo.X, FRectDepsGo.Y + 12, FRectDepsGo.W, 14, C_ON_GRAD, True, zaCenter);
    end;
  end;

  { bottom live status / result strip }
  FSurface.FillRoundRect(CX + 28, FooterY, CW - 56, 68, 13, P_TASK_BG1);
  FSurface.StrokeRoundRect(CX + 28, FooterY, CW - 56, 68, 13, P_TASK_BORDER, 1);
  BusyHere := FBusy and ((FWorkerJobKind = 'asset-download') or (FWorkerJobKind = 'project-env'));
  if BusyHere then
  begin
    Pct := FTaskPercent;
    if Pct < 0 then Pct := 0;
    if Pct > 100 then Pct := 100;
    StageLine := FTaskStage + ' · ' + IntToStr(Round(Pct)) + '%';
    FSurface.Text(StageLine, CX + 44, FooterY + 10, CW - 210, 13, C_TEXT, True, zaLeft, True);
    FSurface.Text(ShortenForDisplay(FTaskDetail, 110), CX + 44, FooterY + 32, CW - 240, 11.5, C_MUTED, False, zaLeft, True);
    PillsW := CW - 56 - 32 - 96;
    FSurface.FillRoundRect(CX + 44, FooterY + 54, PillsW, 6, 3, P_TASK_TRACK);
    if Pct > 0 then
      FSurface.FillRoundRectGradient(CX + 44, FooterY + 54, PillsW * Pct / 100, 6, 3, C_GRAD_A, C_GRAD_B, False);
    FRectDepsCancel := R(CX + CW - 28 - 16 - 82, FooterY + 20, 82, 30);
    FSurface.FillRoundRect(FRectDepsCancel.X, FRectDepsCancel.Y, 82, 30, 9, P_TASK_CANCEL_BG);
    FSurface.StrokeRoundRect(FRectDepsCancel.X, FRectDepsCancel.Y, 82, 30, 9, P_TASK_CANCEL_BORDER, 1);
    FSurface.Text(IfThenStrUI(FTaskCancelPending, '取消中…', '取消任务'),
      FRectDepsCancel.X, FRectDepsCancel.Y + 7, 82, 12.5, P_TASK_CANCEL_TEXT, True, zaCenter);
  end
  else
  begin
    FRectDepsCancel := R(0, 0, 0, 0);
    if FDepsResultText <> '' then
    begin
      if FDepsResultOk then
      begin
        FSurface.FillCircle(CX + 48, FooterY + 24, 4, C_GREEN);
        FSurface.Text('已完成', CX + 60, FooterY + 15, 110, 13, C_GREEN, True);
      end
      else
      begin
        FSurface.FillCircle(CX + 48, FooterY + 24, 4, C_RED);
        FSurface.Text('未完成', CX + 60, FooterY + 15, 110, 13, C_RED, True);
      end;
      FSurface.Text(ShortenForDisplay(FDepsResultText, 150), CX + 44, FooterY + 36, CW - 88, 12, C_BODY, False, zaLeft, True);
    end
    else
    begin
      FSurface.FillCircle(CX + 48, FooterY + 24, 4, C_CYAN);
      FSurface.Text('多下载源保障', CX + 60, FooterY + 15, 160, 13, C_CYAN, True);
      FSurface.Text('站内镜像 → GitHub → Gitee 自动回退；Python 走本地/内嵌 + 国内 pip 镜像；PyTorch 大包走国内 GPU 镜像；每个项目独立环境。',
        CX + 44, FooterY + 37, CW - 88, 12, C_MUTED, False, zaLeft, True);
    end;
  end;
end;

{ ---------------------------------------------------------------------------
  Text editing helpers
  --------------------------------------------------------------------------- }

function TZStudioMainForm.ActiveEditText: string;
begin
  if FActiveEdit = 1 then
    Result := FSearchText
  else if (FActiveEdit >= 2) and (FActiveEdit <= 8) then
    Result := FSettings[FActiveEdit - 2]
  else if FActiveEdit = 20 then
    Result := FWizardName
  else if FActiveEdit = 21 then
    Result := FWizardProjectDir
  else if FActiveEdit = 22 then
    Result := FWizardRepoDir
  else if FActiveEdit = 30 then
    Result := FDepsUrl
  else if FActiveEdit = 31 then
    Result := FDepsPythonVersion
  else if FActiveEdit = 32 then
    Result := FDepsProjectPath
  else
    Result := '';
end;

procedure TZStudioMainForm.SetActiveEditText(V: string);
begin
  if FActiveEdit = 1 then
  begin
    if Length(V) > 80 then
      Delete(V, 81, MaxInt);
    FSearchText := V;
    if FSearchCaret > Length(FSearchText) then
      FSearchCaret := Length(FSearchText);
    ApplySearch;
  end
  else if (FActiveEdit >= 2) and (FActiveEdit <= 8) then
  begin
    if Length(V) > 260 then
      Delete(V, 261, MaxInt);
    FSettings[FActiveEdit - 2] := V;
  end
  else if FActiveEdit = 20 then
  begin
    if Length(V) > 80 then
      Delete(V, 81, MaxInt);
    FWizardName := V;
  end
  else if FActiveEdit = 21 then
  begin
    if Length(V) > 260 then
      Delete(V, 261, MaxInt);
    FWizardProjectDir := V;
  end
  else if FActiveEdit = 22 then
  begin
    if Length(V) > 260 then
      Delete(V, 261, MaxInt);
    FWizardRepoDir := V;
    if FWizardRepoDir <> V then
      Exit;
  end
  else if FActiveEdit = 30 then
  begin
    if Length(V) > 900 then
      Delete(V, 901, MaxInt);
    FDepsUrl := V;
  end
  else if FActiveEdit = 31 then
  begin
    if Length(V) > 16 then
      Delete(V, 17, MaxInt);
    FDepsPythonVersion := V;
  end
  else if FActiveEdit = 32 then
  begin
    if Length(V) > 260 then
      Delete(V, 261, MaxInt);
    FDepsProjectPath := V;
  end;
end;

procedure TZStudioMainForm.InsertIntoActiveEdit(const S: string);
var
  T, Clean: string;
  P: Integer;
begin
  if (FActiveEdit = 0) or (S = '') then
    Exit;
  Clean := S;
  if FActiveEdit = 1 then
  begin
    Clean := StringReplace(Clean, #13, ' ', [rfReplaceAll]);
    Clean := StringReplace(Clean, #10, ' ', [rfReplaceAll]);
  end
  else
  begin
    Clean := StringReplace(Clean, '"', '', [rfReplaceAll]);
    Clean := StringReplace(Clean, #13, '', [rfReplaceAll]);
    Clean := StringReplace(Clean, #10, '', [rfReplaceAll]);
  end;
  if Clean = '' then
    Exit;
  T := ActiveEditText;
  P := FSearchCaret;
  if P < 0 then
    P := 0;
  if P > Length(T) then
    P := Length(T);
  Insert(Clean, T, P + 1);
  Inc(P, Length(Clean));
  FSearchCaret := P;
  if FActiveEdit = 1 then
  begin
    if Length(T) > 80 then
    begin
      T := Copy(T, 1, 80);
      if FSearchCaret > 80 then
        FSearchCaret := 80;
    end;
    FSearchText := T;
    ApplySearch;
  end
  else if (FActiveEdit >= 30) and (FActiveEdit <= 32) then
  begin
    if FActiveEdit = 30 then
    begin
      if Length(T) > 900 then
      begin
        T := Copy(T, 1, 900);
        if FSearchCaret > 900 then
          FSearchCaret := 900;
      end;
      FDepsUrl := T;
    end
    else if FActiveEdit = 31 then
    begin
      if Length(T) > 16 then
      begin
        T := Copy(T, 1, 16);
        if FSearchCaret > 16 then
          FSearchCaret := 16;
      end;
      FDepsPythonVersion := T;
    end
    else
    begin
      if Length(T) > 260 then
      begin
        T := Copy(T, 1, 260);
        if FSearchCaret > 260 then
          FSearchCaret := 260;
      end;
      FDepsProjectPath := T;
    end;
  end
  else if FActiveEdit >= 20 then
  begin
    if FActiveEdit = 20 then
    begin
      if Length(T) > 80 then
      begin
        T := Copy(T, 1, 80);
        if FSearchCaret > 80 then
          FSearchCaret := 80;
      end;
      FWizardName := T;
    end
    else
    begin
      if Length(T) > 260 then
      begin
        T := Copy(T, 1, 260);
        if FSearchCaret > 260 then
          FSearchCaret := 260;
      end;
      if FActiveEdit = 21 then
        FWizardProjectDir := T
      else
        FWizardRepoDir := T;
    end;
  end
  else
  begin
    if Length(T) > 260 then
    begin
      T := Copy(T, 1, 260);
      if FSearchCaret > 260 then
        FSearchCaret := 260;
    end;
    FSettings[FActiveEdit - 2] := T;
  end;
  Invalidate;
end;

procedure TZStudioMainForm.DeleteActiveEdit(Backspace: Boolean);
var
  T: string;
  P, NewP: Integer;
begin
  if FActiveEdit = 0 then
    Exit;
  T := ActiveEditText;
  P := FSearchCaret;
  if P > Length(T) then
    P := Length(T);
  if P < 0 then
    P := 0;
  if Backspace then
  begin
    if P <= 0 then
      Exit;
    NewP := PrevUTF8Pos(T, P);
    Delete(T, NewP + 1, P - NewP);
    P := NewP;
  end
  else
  begin
    if P >= Length(T) then
      Exit;
    NewP := NextUTF8Pos(T, P);
    Delete(T, P + 1, NewP - P);
  end;
  FSearchCaret := P;
  SetActiveEditText(T);
  Invalidate;
end;

procedure TZStudioMainForm.MoveCaret(Delta: Integer);
var
  T: string;
begin
  if FActiveEdit = 0 then
    Exit;
  T := ActiveEditText;
  if Delta < 0 then
  begin
    while (Delta < 0) and (FSearchCaret > 0) do
    begin
      FSearchCaret := PrevUTF8Pos(T, FSearchCaret);
      Inc(Delta);
    end;
  end
  else
  begin
    while (Delta > 0) and (FSearchCaret < Length(T)) do
    begin
      FSearchCaret := NextUTF8Pos(T, FSearchCaret);
      Dec(Delta);
    end;
  end;
  Invalidate;
end;

{ ---------------------------------------------------------------------------
  Input events
  --------------------------------------------------------------------------- }

function TZStudioMainForm.HoverIdAt(X, Y: Integer): string;
var
  I, Idx: Integer;
begin
  Result := '';
  if FDepsOpen then
  begin
    if Hit(FRectDepsClose, X, Y) then
      Exit('depclose');
    for I := 0 to 3 do
      if Hit(FRectDepsTabs[I], X, Y) then
        Exit('deptab:' + IntToStr(I));
    if FBusy and Hit(FRectDepsCancel, X, Y) then
      Exit('depcancel');
    if FDepsTab <= 1 then
    begin
      for I := 0 to Min(FDepsItemMapCount, 16) - 1 do
        if Hit(FRectDepsItems[I], X, Y) then
          Exit('depitem:' + IntToStr(I));
      for I := 0 to 3 do
        if (FDepsChannelKeys[I] <> '') and Hit(FRectDepsChannels[I], X, Y) then
          Exit('depchan:' + IntToStr(I));
    end;
    if (FDepsTab = 3) and Hit(FRectDepsUrlPaste, X, Y) then
      Exit('depurlpaste');
    if (FDepsTab = 3) and Hit(FRectDepsUrlClear, X, Y) then
      Exit('depurlclear');
    if Hit(FRectDepsDestGlobal, X, Y) or Hit(FRectDepsDestProject, X, Y) then
      Exit('depdest');
    if (FDepsTab = 2) and Hit(FRectDepsPyProjCycle, X, Y) then
      Exit('depprojcycle');
    if (FDepsTab = 2) and Hit(FRectDepsPyProjPaste, X, Y) then
      Exit('depprojpaste');
    if (FDepsTab = 2) and Hit(FRectDepsPyTorch, X, Y) then
      Exit('deptorch');
    if Hit(FRectDepsGo, X, Y) then
      Exit('depgo');
    Exit;
  end;
  if FResultOpen then
  begin
    if not Hit(FRectResultCard, X, Y) then
      Exit;
    if Hit(FRectResultOpen, X, Y) then
      Exit('res:open');
    if Hit(FRectResultCopy, X, Y) then
      Exit('res:copy');
    if Hit(FRectResultAgain, X, Y) then
      Exit('res:again');
    if Hit(FRectResultDone, X, Y) then
      Exit('res:done');
    Exit;
  end;
  if FWizardOpen then
  begin
    if not Hit(FRectWizardCard, X, Y) then
      Exit;
    for I := 0 to 2 do
    begin
      if Hit(FRectWizardFields[I], X, Y) then
        Exit('wiz:' + IntToStr(I));
      if (I >= 1) and Hit(FRectWizardBrowse[I], X, Y) then
        Exit('wizbrowse:' + IntToStr(I));
    end;
    if Hit(FRectWizardGo, X, Y) then
      Exit('wizgo');
    if Hit(FRectWizardCancel, X, Y) then
      Exit('wizcancel');
    if Hit(FRectWizardRepoPanel, X, Y) then
    begin
      Idx := Trunc((Y - (FRectWizardRepoPanel.Y + 60)) / 44);
      if (Y >= FRectWizardRepoPanel.Y + 60) and (Idx >= 0) and (Idx < 5) and (Idx < FWizardRepoIds.Count) then
        Exit('wizrepo:' + IntToStr(Idx));
    end;
    Exit;
  end;
  if FSettingIndex >= 0 then
  begin
    if not Hit(FRectSettingsCard, X, Y) then
      Exit;
    for I := 0 to 6 do
    begin
      if Hit(FRectSettingsFields[I], X, Y) then
        Exit('set:' + IntToStr(I));
      if Hit(FRectSettingsBrowse[I], X, Y) then
        Exit('setbrowse:' + IntToStr(I));
    end;
    if Hit(FRectSettingsMirror, X, Y) then
      Exit('setmirror');
    if Hit(FRectSettingsPrepare, X, Y) then
      Exit('setprepare');
    if Hit(FRectSettingsSave, X, Y) then
      Exit('setsave');
    if Hit(FRectSettingsCancel, X, Y) then
      Exit('setcancel');
    Exit;
  end;
  if FPopupCategory then
  begin
    if Hit(FRectPopup, X, Y) then
    begin
      Idx := (Y - Round(FRectPopup.Y) - FPopupItemsTop) div 34 + FPopupScroll;
      if (Idx >= 0) and (Idx <= FCategories.Count) then
        Exit('popup:' + IntToStr(Idx));
    end
    else if not Hit(FRectCategory, X, Y) then
      Exit;
  end;
  if Hit(FRectAccess, X, Y) then
    Exit('access');
  if Hit(FRectTheme, X, Y) then
    Exit('theme');
  if Hit(FRectSettings, X, Y) then
    Exit('settings');
  if Hit(FRectShare, X, Y) and FShareEnabled then
    Exit('share');
  if Hit(FRectSync, X, Y) then
    Exit('sync');
  if Hit(FRectSearch, X, Y) then
  begin
    if (FSearchText <> '') and Hit(FRectClear, X, Y) then
      Exit('clearsearch');
    Exit('search');
  end;
  for I := 0 to 6 do
    if Hit(FRectChips[I], X, Y) then
      Exit('chip:' + IntToStr(I));
  if Hit(FRectCategory, X, Y) then
    Exit('category');
  if Hit(FRectListCard, X, Y) then
  begin
    if (Y >= ListRowsTop) and (Y <= ListRowsTop + ListRowsHeight) and (FResults <> nil) then
    begin
      Idx := (Y - ListRowsTop + FListScroll) div 84;
      if (Idx >= 0) and (Idx < FResults.Count) then
        Exit('row:' + IntToStr(Idx));
    end;
  end
  else if Hit(FRectDetailCard, X, Y) then
  begin
    if FPrimaryEnabled and Hit(FRectPrimary, X, Y) then
      Exit('primary');
    if FSecondaryEnabled and Hit(FRectSecondary, X, Y) then
      Exit('secondary');
    if FOpenFolderEnabled and Hit(FRectOpenFolder, X, Y) then
      Exit('openfolder');
    if FOpenUrlEnabled and Hit(FRectOpenUrl, X, Y) then
      Exit('openurl');
    Exit('detail');
  end;
  if FBusy and Hit(FRectTaskCancel, X, Y) then
    Exit('taskcancel');
end;

procedure TZStudioMainForm.DoMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
var
  H: string;
begin
  H := HoverIdAt(X, Y);
  if H <> FHoverId then
  begin
    FHoverId := H;
    if (H <> '') and (H <> 'detail') then
      Cursor := crHandPoint
    else
      Cursor := crDefault;
    Invalidate;
  end;
end;

procedure TZStudioMainForm.DoMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  if Button <> mbLeft then
    Exit;
  HandleClick(X, Y);
end;

procedure TZStudioMainForm.DoMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  { no drag state }
end;

procedure TZStudioMainForm.HandleSettingsClick(X, Y: Integer);
var
  I: Integer;
begin
  if not Hit(FRectSettingsCard, X, Y) then
  begin
    FActiveEdit := 0;
    Exit;
  end;
  for I := 0 to 6 do
  begin
    if Hit(FRectSettingsFields[I], X, Y) then
    begin
      FSettingIndex := I;
      FActiveEdit := 2 + I;
      FSearchCaret := Length(FSettings[I]);
      Invalidate;
      Exit;
    end;
    if Hit(FRectSettingsBrowse[I], X, Y) then
    begin
      BrowseSetting(I);
      Exit;
    end;
  end;
  if Hit(FRectSettingsMirror, X, Y) then
  begin
    GPipMirrorChoice := NextPipMirrorChoice(GPipMirrorChoice);
    SavePipMirrorPreference(GPipMirrorChoice);
    Notify('Python 依赖镜像已切换为：' + PipMirrorDisplayName(GPipMirrorChoice), 1);
    Invalidate;
    Exit;
  end;
  if Hit(FRectSettingsPrepare, X, Y) then
  begin
    SaveSettingsFromOverlay;
    if not FBusy then
      StartEnvWorker;
    Exit;
  end;
  if Hit(FRectSettingsSave, X, Y) then
  begin
    SaveSettingsFromOverlay;
    Exit;
  end;
  if Hit(FRectSettingsCancel, X, Y) then
  begin
    CloseSettings;
    Exit;
  end;
  FActiveEdit := 0;
  Invalidate;
end;

procedure TZStudioMainForm.HandlePopupClick(X, Y: Integer);
var
  Idx: Integer;
begin
  if Hit(FRectCategory, X, Y) then
  begin
    FPopupCategory := False;
    Invalidate;
    Exit;
  end;
  if not Hit(FRectPopup, X, Y) then
  begin
    FPopupCategory := False;
    Invalidate;
    Exit;
  end;
  Idx := (Y - Round(FRectPopup.Y) - FPopupItemsTop) div 34 + FPopupScroll;
  if (Idx >= 0) and (Idx <= FCategories.Count) then
  begin
    FCategoryIndex := Idx;
    FPopupCategory := False;
    FActiveEdit := 0;
    ApplySearch;
    Invalidate;
  end;
end;

procedure TZStudioMainForm.HandleClick(X, Y: Integer);
var
  I, Idx: Integer;
  H: string;
begin
  if FResultOpen then
  begin
    HandleResultClick(X, Y);
    Exit;
  end;
  if FWizardOpen then
  begin
    HandleWizardClick(X, Y);
    Exit;
  end;
  if FSettingIndex >= 0 then
  begin
    HandleSettingsClick(X, Y);
    Exit;
  end;
  if FDepsOpen then
  begin
    HandleDepsClick(X, Y);
    Exit;
  end;
  if FPopupCategory then
  begin
    HandlePopupClick(X, Y);
    Exit;
  end;
  if Hit(FRectAccess, X, Y) then
  begin
    OpenWizard(False);
    Exit;
  end;
  if Hit(FRectTheme, X, Y) then
  begin
    FActiveEdit := 0;
    ToggleTheme;
    Exit;
  end;
  if Hit(FRectSettings, X, Y) then
  begin
    OpenSettings;
    Exit;
  end;
  if Hit(FRectShare, X, Y) then
  begin
    if FShareEnabled then
      DoShare(True, False);
    Exit;
  end;
  if Hit(FRectSync, X, Y) then
  begin
    DoSync;
    Exit;
  end;
  if Hit(FRectSearch, X, Y) then
  begin
    if (FSearchText <> '') and Hit(FRectClear, X, Y) then
    begin
      FSearchText := '';
      FSearchCaret := 0;
      FActiveEdit := 1;
      ApplySearch;
    end
    else
    begin
      FActiveEdit := 1;
      FSearchCaret := Length(FSearchText);
    end;
    Invalidate;
    Exit;
  end;
  for I := 0 to 6 do
  begin
    if Hit(FRectChips[I], X, Y) then
    begin
      FActiveEdit := 0;
      SetKindIndex(I);
      Exit;
    end;
  end;
  if Hit(FRectCategory, X, Y) then
  begin
    FActiveEdit := 0;
    FPopupCategory := True;
    FPopupScroll := 0;
    if FCategoryIndex > FPopupVisibleRows - 1 then
      FPopupScroll := FCategoryIndex - FPopupVisibleRows + 1;
    Invalidate;
    Exit;
  end;
  if Hit(FRectListCard, X, Y) then
  begin
    FActiveEdit := 0;
    if (Y >= ListRowsTop) and (Y <= ListRowsTop + ListRowsHeight) and (FResults <> nil) then
    begin
      Idx := (Y - ListRowsTop + FListScroll) div 84;
      if (Idx >= 0) and (Idx < FResults.Count) then
        SelectIndex(Idx);
    end;
    Invalidate;
    Exit;
  end;
  if Hit(FRectDetailCard, X, Y) then
  begin
    FActiveEdit := 0;
    for I := 0 to High(FDlChannels) do
    begin
      if (I > 2) or (FRectDl[I].W <= 0) then
        Break;
      if Hit(FRectDl[I], X, Y) then
      begin
        if not OpenExternalUrl(FDlChannels[I].Url) then
          Notify('无法打开下载链接：' + FDlChannels[I].Url, 2)
        else
          Notify('已打开下载通道：' + FDlChannels[I].Caption, 1);
        Invalidate;
        Exit;
      end;
    end;
    if (FRectSource.W > 0) and Hit(FRectSource, X, Y) then
    begin
      ToggleDownloadSource;
      Invalidate;
      Exit;
    end;
    if FPrimaryEnabled and Hit(FRectPrimary, X, Y) then
      DoPrimary
    else if FSecondaryEnabled and Hit(FRectSecondary, X, Y) then
      DoSecondary
    else if FOpenFolderEnabled and Hit(FRectOpenFolder, X, Y) then
      DoOpenFolder
    else if FOpenUrlEnabled and Hit(FRectOpenUrl, X, Y) then
      DoOpenUrl;
    Invalidate;
    Exit;
  end;
  if FBusy and Hit(FRectTaskCancel, X, Y) then
  begin
    if (FWorker <> nil) and (not FTaskCancelPending) then
    begin
      FWorker.RequestCancel;
      FTaskCancelPending := True;
      FTaskStage := '正在取消';
      FTaskDetail := '等待当前进程安全退出，已下载的模型分片会保留以便续传';
      Invalidate;
    end;
    Exit;
  end;
  H := '';
  if H <> FHoverId then
    FHoverId := H;
  FActiveEdit := 0;
  Invalidate;
end;

procedure TZStudioMainForm.DoMouseWheel(Sender: TObject; Shift: TShiftState; WheelDelta: Integer;
  MousePos: TPoint; var Handled: Boolean);
var
  Delta, M: Integer;
  P: TPoint;
begin
  if FSettingIndex >= 0 then
    Exit;
  Delta := WheelDelta div 120;
  if Delta = 0 then
    Delta := 1;
  P := ScreenToClient(MousePos);
  if FPopupCategory then
  begin
    FPopupScroll := FPopupScroll - Delta * 3;
    if FPopupScroll < 0 then
      FPopupScroll := 0;
    if FPopupScroll > FCategories.Count + 1 - FPopupVisibleRows then
      FPopupScroll := Max(0, FCategories.Count + 1 - FPopupVisibleRows);
    Invalidate;
    Handled := True;
    Exit;
  end;
  if Hit(FRectListCard, P.X, P.Y) then
  begin
    FListScroll := FListScroll - Delta * 168;
    ClampListScroll;
    Invalidate;
    Handled := True;
  end
  else if Hit(FRectDetailCard, P.X, P.Y) then
  begin
    M := Round(FDetailContentH - FDetailViewH);
    if M < 0 then
      M := 0;
    FDetailScroll := FDetailScroll - Delta * 84;
    if FDetailScroll < 0 then
      FDetailScroll := 0;
    if FDetailScroll > M then
      FDetailScroll := M;
    Invalidate;
    Handled := True;
  end;
end;

procedure TZStudioMainForm.DoKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
var
  T: string;
  M: Integer;
  WizIdx: Integer;
begin
  if FDepsOpen then
  begin
    if Key = VK_ESCAPE then
    begin
      if FActiveEdit <> 0 then
      begin
        FActiveEdit := 0;
        Invalidate;
      end
      else
        CloseDeps;
      Key := 0;
      Exit;
    end;
    if Key = VK_RETURN then
    begin
      if FDepsTab = 2 then
        StartDepsProjectEnv
      else
        StartDepsAssetDownload;
      Key := 0;
      Exit;
    end;
    if Key = VK_TAB then
    begin
      if FDepsTab = 3 then
        FActiveEdit := 30
      else if FDepsTab = 2 then
      begin
        if FActiveEdit = 30 then
          FActiveEdit := 0;
        if FActiveEdit = 32 then
          FActiveEdit := 31
        else
          FActiveEdit := 32;
      end;
      FSearchCaret := Length(ActiveEditText);
      Invalidate;
      Key := 0;
      Exit;
    end;
    if (Key = Ord('V')) and (ssCtrl in Shift) and (FActiveEdit <> 0) then
    begin
      try
        InsertIntoActiveEdit(Clipboard.AsText);
      except
      end;
      Key := 0;
      Exit;
    end;
    if FActiveEdit <> 0 then
    begin
      case Key of
        VK_BACK: DeleteActiveEdit(True);
        VK_DELETE: DeleteActiveEdit(False);
        VK_LEFT: MoveCaret(-1);
        VK_RIGHT: MoveCaret(1);
        VK_HOME: begin FSearchCaret := 0; Invalidate; end;
        VK_END: begin FSearchCaret := Length(ActiveEditText); Invalidate; end;
      end;
      Key := 0;
      Exit;
    end;
    Key := 0;
    Exit;
  end;
  if FResultOpen then
  begin
    if (Key = VK_ESCAPE) or (Key = VK_RETURN) then
      CloseResult;
    Key := 0;
    Exit;
  end;
  if FWizardOpen then
  begin
    if Key = VK_ESCAPE then
    begin
      CloseWizard;
      Key := 0;
      Exit;
    end;
    if Key = VK_RETURN then
    begin
      StartIntegrateFromWizard;
      Key := 0;
      Exit;
    end;
    if Key = VK_TAB then
    begin
      WizIdx := FActiveEdit - 20;
      if (WizIdx < 0) or (WizIdx > 2) then
        WizIdx := 0;
      if ssShift in Shift then
        WizIdx := (WizIdx + 2) mod 3
      else
        WizIdx := (WizIdx + 1) mod 3;
      FActiveEdit := 20 + WizIdx;
      FSearchCaret := Length(ActiveEditText);
      Invalidate;
      Key := 0;
      Exit;
    end;
    if (Key = Ord('V')) and (ssCtrl in Shift) then
    begin
      try
        InsertIntoActiveEdit(Clipboard.AsText);
      except
      end;
      Key := 0;
      Exit;
    end;
    if FActiveEdit >= 20 then
    begin
      case Key of
        VK_BACK: DeleteActiveEdit(True);
        VK_DELETE: DeleteActiveEdit(False);
        VK_LEFT: MoveCaret(-1);
        VK_RIGHT: MoveCaret(1);
        VK_HOME: begin FSearchCaret := 0; Invalidate; end;
        VK_END: begin FSearchCaret := Length(ActiveEditText); Invalidate; end;
      end;
    end;
    Key := 0;
    Exit;
  end;
  if FSettingIndex >= 0 then
  begin
    if Key = VK_ESCAPE then
    begin
      CloseSettings;
      Key := 0;
    end
    else if Key = VK_RETURN then
    begin
      SaveSettingsFromOverlay;
      Key := 0;
    end
    else if Key = VK_TAB then
    begin
      if ssShift in Shift then
      begin
        FSettingIndex := (FSettingIndex + 6) mod 7;
      end
      else
        FSettingIndex := (FSettingIndex + 1) mod 7;
      FActiveEdit := 2 + FSettingIndex;
      FSearchCaret := Length(FSettings[FSettingIndex]);
      Invalidate;
      Key := 0;
    end;
    Exit;
  end;
  if FPopupCategory then
  begin
    if Key = VK_ESCAPE then
    begin
      FPopupCategory := False;
      Invalidate;
      Key := 0;
    end
    else if Key = VK_RETURN then
    begin
      FCategoryIndex := FPopupScroll;
      if FCategoryIndex > FCategories.Count then
        FCategoryIndex := 0;
      FPopupCategory := False;
      ApplySearch;
      Invalidate;
      Key := 0;
    end;
    Exit;
  end;
  if (Key = Ord('F')) and (ssCtrl in Shift) then
  begin
    FActiveEdit := 1;
    FSearchCaret := Length(FSearchText);
    Invalidate;
    Key := 0;
    Exit;
  end;
  if (Key = Ord('V')) and (ssCtrl in Shift) and (FActiveEdit <> 0) then
  begin
    try
      InsertIntoActiveEdit(Clipboard.AsText);
    except
    end;
    Key := 0;
    Exit;
  end;
  if FActiveEdit <> 0 then
  begin
    case Key of
      VK_BACK: DeleteActiveEdit(True);
      VK_DELETE: DeleteActiveEdit(False);
      VK_LEFT: MoveCaret(-1);
      VK_RIGHT: MoveCaret(1);
      VK_HOME: begin FSearchCaret := 0; Invalidate; end;
      VK_END: begin FSearchCaret := Length(ActiveEditText); Invalidate; end;
      VK_RETURN:
        begin
          if FActiveEdit = 1 then
          begin
            FActiveEdit := 0;
            Invalidate;
          end
          else
            DoPrimary;
        end;
      VK_ESCAPE:
        begin
          FActiveEdit := 0;
          Invalidate;
        end;
    end;
    Key := 0;
    Exit;
  end;
  case Key of
    VK_UP: begin MoveSelection(-1); Key := 0; end;
    VK_DOWN: begin MoveSelection(1); Key := 0; end;
    VK_PRIOR: begin MoveSelection(-7); Key := 0; end;
    VK_NEXT: begin MoveSelection(7); Key := 0; end;
    VK_HOME: begin if FResults <> nil then SelectIndex(0); Key := 0; end;
    VK_END: begin if FResults <> nil then SelectIndex(FResults.Count - 1); Key := 0; end;
    VK_RETURN: begin DoPrimary; Key := 0; end;
    VK_ESCAPE:
      begin
        if FSearchText <> '' then
        begin
          FSearchText := '';
          FSearchCaret := 0;
          ApplySearch;
          Invalidate;
        end;
        Key := 0;
      end;
  else
    if (Key = Ord('/')) and (not (ssCtrl in Shift)) then
    begin
      FActiveEdit := 1;
      FSearchCaret := Length(FSearchText);
      Invalidate;
      Key := 0;
    end;
  end;
  T := '';
  M := 0;
end;

procedure TZStudioMainForm.DoUTF8KeyPress(Sender: TObject; var UTF8Key: TUTF8Char);
begin
  if FActiveEdit = 0 then
    Exit;
  if (UTF8Key = '') or (Ord(UTF8Key[1]) < 32) then
    Exit;
  if UTF8Key = #127 then
    Exit;
  InsertIntoActiveEdit(UTF8Key);
  UTF8Key := '';
end;

procedure TZStudioMainForm.DoAnimTimer(Sender: TObject);
begin
  if FBusy then
  begin
    tmrAnim.Interval := 40;
    Invalidate;
    Exit;
  end;
  if (FToastUntil > 0) and (GetTickCount64 >= FToastUntil) then
  begin
    FToastUntil := 0;
    FToastText := '';
  end;
  if (FToastUntil > 0) or (FActiveEdit <> 0) then
  begin
    if FToastUntil > 0 then
      tmrAnim.Interval := 80
    else
      tmrAnim.Interval := 260;
    Invalidate;
  end
  else
    tmrAnim.Enabled := False;
end;

{ ---------------------------------------------------------------------------
  Painting
  --------------------------------------------------------------------------- }

procedure TZStudioMainForm.DoPaint(Sender: TObject);
var
  W, H: Integer;
begin
  if (ClientWidth < 10) or (ClientHeight < 10) then
    Exit;
  W := ClientWidth;
  H := ClientHeight;
  FSurface.Resize(W, H);
  FSurface.BeginFrame;
  PaintBackground(W, H);
  PaintHeader(W);
  PaintToolbar(W);
  PaintList;
  PaintDetail;
  if FBusy then
    PaintTask(W, H);
  PaintStatus(W, H);
  if FPopupCategory then
    PaintPopup;
  if FSettingIndex >= 0 then
    PaintSettings(W, H);
  if FWizardOpen then
    PaintWizard(W, H);
  if FResultOpen then
    PaintResult(W, H);
  if FDepsOpen then
    PaintDeps(W, H);
  PaintToast(W, H);
  FSurface.EndFrame(Canvas.Handle, 0, 0);
end;

procedure TZStudioMainForm.PaintBackground(W, H: Integer);
var
  I: Integer;
begin
  FSurface.FillGradientRect(0, 0, W, H, C_BG0, C_BG1, True);
  FSurface.FillGradientRect(0, H * 0.55, W, H * 0.45, ZAlpha(C_BG2, 0), C_BG2, True);
  for I := 4 downto 1 do
    FSurface.FillCircle(W - 90, -50, 120 + I * 62, ZAlpha(P_GLOW_CYAN, 3 + (5 - I)));
  for I := 3 downto 1 do
    FSurface.FillCircle(-70, H - 40, 110 + I * 70, ZAlpha(P_GLOW_VIOLET, 3 + (4 - I)));
  FSurface.FillGradientRect(0, 0, W, 2, C_CYAN, C_VIOLET, False);
end;

procedure TZStudioMainForm.PaintHeader(W: Integer);
var
  X, Y, TileW, TileH, TileX, I: Integer;
  Counts: array[0..5] of Integer;
  Names: array[0..5] of string;
  Cols: array[0..5] of TZColor;
  ValueStr: string;
  DarkActive: Boolean;
begin
  FSurface.FillRoundRect(20, 22, 50, 50, 14, P_LOGO_SHADOW);
  FSurface.FillRoundRectGradient(20, 20, 50, 50, 14, C_GRAD_A, C_GRAD_B, False);
  FSurface.StrokeRoundRect(20, 20, 50, 50, 14, P_LOGO_BORDER, 1);
  FSurface.Text('Z', 20, 31, 50, 26, TZColor($FFFFFFFF), True, zaCenter);

  FSurface.Text('Z-Studio', 82, 18, 0, 27, C_TEXT, True);
  FSurface.FillRoundRect(214, 27, 52, 26, 13, P_VERSION_BG);
  FSurface.StrokeRoundRect(214, 27, 52, 26, 13, P_VERSION_BORDER, 1);
  FSurface.Text('v2.8', 214, 32, 52, 13, C_CYAN, True, zaCenter);
  FSurface.Text('本地体验启动器 · Demo · 仓库 · 模型 · 依赖库', 82, 53, 314, 13, C_MUTED, False, zaLeft, True);

  { one-click theme switch }
  if FHoverId = 'theme' then
    FSurface.FillRoundRect(FRectTheme.X, FRectTheme.Y, FRectTheme.W, FRectTheme.H, 14, P_TOGGLE_HOVER)
  else
    FSurface.FillRoundRect(FRectTheme.X, FRectTheme.Y, FRectTheme.W, FRectTheme.H, 14, P_TOGGLE_BG);
  FSurface.StrokeRoundRect(FRectTheme.X, FRectTheme.Y, FRectTheme.W, FRectTheme.H, 14, P_TOGGLE_BORDER, 1);
  DarkActive := not GThemeLight;
  if DarkActive then
  begin
    FSurface.FillRoundRect(FRectThemeDark.X, FRectThemeDark.Y, FRectThemeDark.W, FRectThemeDark.H, 11, P_TOGGLE_ACTIVE_BG);
    FSurface.StrokeRoundRect(FRectThemeDark.X, FRectThemeDark.Y, FRectThemeDark.W, FRectThemeDark.H, 11, P_TOGGLE_ACTIVE_BORDER, 1);
    FSurface.Text('深色', FRectThemeDark.X, FRectThemeDark.Y + 3, FRectThemeDark.W, 12.5, C_CYAN, True, zaCenter);
  end
  else
    FSurface.Text('深色', FRectThemeDark.X, FRectThemeDark.Y + 3, FRectThemeDark.W, 12.5, C_MUTED, False, zaCenter);
  if not DarkActive then
  begin
    FSurface.FillRoundRect(FRectThemeLight.X, FRectThemeLight.Y, FRectThemeLight.W, FRectThemeLight.H, 11, P_TOGGLE_ACTIVE_BG);
    FSurface.StrokeRoundRect(FRectThemeLight.X, FRectThemeLight.Y, FRectThemeLight.W, FRectThemeLight.H, 11, P_TOGGLE_ACTIVE_BORDER, 1);
    FSurface.Text('浅色', FRectThemeLight.X, FRectThemeLight.Y + 3, FRectThemeLight.W, 12.5, C_CYAN, True, zaCenter);
  end
  else
    FSurface.Text('浅色', FRectThemeLight.X, FRectThemeLight.Y + 3, FRectThemeLight.W, 12.5, C_MUTED, False, zaCenter);

  { dependency center entry: LingoFuse/C++ libs + Python/Torch + arbitrary URL }
  if FHoverId = 'deps' then
    FSurface.FillRoundRect(FRectDeps.X, FRectDeps.Y, FRectDeps.W, FRectDeps.H, 11, P_CHIP_HOVER)
  else
    FSurface.FillRoundRect(FRectDeps.X, FRectDeps.Y, FRectDeps.W, FRectDeps.H, 11, P_SYNC_BG);
  FSurface.StrokeRoundRect(FRectDeps.X, FRectDeps.Y, FRectDeps.W, FRectDeps.H, 11,
    IfThenZ(FDepsOpen, C_CYAN, P_SYNC_BORDER), IfThenF(FDepsOpen, 1.4, 1));
  FSurface.Text('依赖库', FRectDeps.X, FRectDeps.Y + 7, FRectDeps.W, 13, C_CYAN, True, zaCenter);

  Counts[0] := FCountRepos;
  Counts[1] := FCountDemos;
  Counts[2] := FCountModels;
  Counts[3] := FCountKnowledge;
  Counts[4] := FCountProjects;
  Counts[5] := FCountUpdates;
  Names[0] := '仓库';
  Names[1] := 'Demo';
  Names[2] := '模型';
  Names[3] := '知识';
  Names[4] := '站点项目';
  Names[5] := '动态';
  Cols[0] := C_BLUE;
  Cols[1] := C_CYAN;
  Cols[2] := C_VIOLET;
  Cols[3] := C_AMBER;
  Cols[4] := C_GREEN;
  Cols[5] := C_PINK;

  X := 482;
  if W < 1200 then
    X := 480;
  TileH := 54;
  Y := 19;
  TileW := (W - X - 20 - 5 * 8) div 6;
  if TileW < 86 then
    TileW := 86;
  for I := 0 to 5 do
  begin
    TileX := X + I * (TileW + 8);
    FSurface.FillRoundRect(TileX, Y, TileW, TileH, 12, P_TILE_BG);
    FSurface.StrokeRoundRect(TileX, Y, TileW, TileH, 12, P_TILE_BORDER, 1);
    ValueStr := IntToStr(Counts[I]);
    FSurface.Text(ValueStr, TileX + 12, Y + 6, TileW - 24, 19, C_TEXT, True);
    FSurface.Text(Names[I], TileX + 12, Y + 31, TileW - 22, 12.5, C_MUTED, False);
    FSurface.FillCircle(TileX + TileW - 13, Y + 16, 3, Cols[I]);
  end;
  FSurface.Line(20, 90, W - 20, 90, P_DIVIDER, 1);
end;

procedure TZStudioMainForm.PaintToolbar(W: Integer);
var
  I: Integer;
  Labels: array[0..6] of string;
  Chip: TZRectF;
  Sel, Hov: Boolean;
  CatLabel, SearchLabel: string;
  CaretX, TX, TY: Single;
  ShowCaret: Boolean;
begin
  Labels[0] := '全部';
  Labels[1] := '演示';
  Labels[2] := '仓库';
  Labels[3] := '模型';
  Labels[4] := '知识';
  Labels[5] := '项目';
  Labels[6] := '动态';

  { search field }
  if FActiveEdit = 1 then
    FSurface.FillRoundRect(FRectSearch.X, FRectSearch.Y, FRectSearch.W, FRectSearch.H, 12, P_INPUT_FOCUS_BG)
  else
    FSurface.FillRoundRect(FRectSearch.X, FRectSearch.Y, FRectSearch.W, FRectSearch.H, 12, P_INPUT_BG);
  if FActiveEdit = 1 then
    FSurface.StrokeRoundRect(FRectSearch.X, FRectSearch.Y, FRectSearch.W, FRectSearch.H, 12, P_INPUT_FOCUS_BORDER, 1.4)
  else
    FSurface.StrokeRoundRect(FRectSearch.X, FRectSearch.Y, FRectSearch.W, FRectSearch.H, 12, P_INPUT_BORDER, 1);

  { magnifier icon }
  TX := FRectSearch.X + 16;
  TY := FRectSearch.Y + 18;
  FSurface.StrokeCircle(TX + 3, TY + 1, 5, C_MUTED, 1.5);
  FSurface.Line(TX + 7, TY + 5, TX + 11, TY + 9, C_MUTED, 1.6);

  if FSearchText = '' then
  begin
    FSurface.Text('搜索 Demo、仓库、模型、知识、项目…', FRectSearch.X + 36, FRectSearch.Y + 10,
      FRectSearch.W - 64, 14, C_DIM, False, zaLeft, True);
  end
  else
  begin
    FSurface.PushClipRect(FRectSearch.X + 34, FRectSearch.Y + 2, FRectSearch.W - 70, FRectSearch.H - 4);
    FSurface.Text(FSearchText, FRectSearch.X + 36, FRectSearch.Y + 9, 0, 14.5, C_TEXT, False);
    if FActiveEdit = 1 then
    begin
      CaretX := FRectSearch.X + 36 + FSurface.TextWidth(Copy(FSearchText, 1, FSearchCaret), 14.5, False);
      ShowCaret := (GetTickCount64 div 420) mod 2 = 0;
      if ShowCaret then
        FSurface.FillRect(CaretX + 1, FRectSearch.Y + 9, 1.5, 20, C_CYAN);
    end;
    FSurface.ResetClip;
  end;

  if FSearchText <> '' then
  begin
    if FHoverId = 'clearsearch' then
      FSurface.FillCircle(FRectClear.X + 12, FRectClear.Y + 12, 10, P_CLEAR_HOVER)
    else
      FSurface.FillCircle(FRectClear.X + 12, FRectClear.Y + 12, 10, P_CLEAR_BG);
    FSurface.Line(FRectClear.X + 8, FRectClear.Y + 8, FRectClear.X + 16, FRectClear.Y + 16, C_MUTED, 1.4);
    FSurface.Line(FRectClear.X + 16, FRectClear.Y + 8, FRectClear.X + 8, FRectClear.Y + 16, C_MUTED, 1.4);
  end;

  { kind chips }
  for I := 0 to 6 do
  begin
    Chip := FRectChips[I];
    Sel := I = FKindIndex;
    Hov := FHoverId = 'chip:' + IntToStr(I);
    if Sel then
    begin
      FSurface.FillRoundRectGradient(Chip.X, Chip.Y, Chip.W, Chip.H, 17, C_GRAD_A, C_GRAD_B, False);
      FSurface.Text(Labels[I], Chip.X, Chip.Y + 7, Chip.W, 14, C_ON_GRAD, True, zaCenter);
    end
    else
    begin
      if Hov then
        FSurface.FillRoundRect(Chip.X, Chip.Y, Chip.W, Chip.H, 17, P_CHIP_HOVER)
      else
        FSurface.FillRoundRect(Chip.X, Chip.Y, Chip.W, Chip.H, 17, P_CHIP_BG);
      FSurface.StrokeRoundRect(Chip.X, Chip.Y, Chip.W, Chip.H, 17,
        P_CHIP_BORDER, 1);
      if Hov then
        FSurface.Text(Labels[I], Chip.X, Chip.Y + 7, Chip.W, 14, C_TEXT, False, zaCenter)
      else
        FSurface.Text(Labels[I], Chip.X, Chip.Y + 7, Chip.W, 14, C_MUTED, False, zaCenter);
    end;
  end;

  { category dropdown trigger }
  if FPopupCategory or (FHoverId = 'category') then
    FSurface.FillRoundRect(FRectCategory.X, FRectCategory.Y, FRectCategory.W, FRectCategory.H, 17, P_CHIP_HOVER)
  else
    FSurface.FillRoundRect(FRectCategory.X, FRectCategory.Y, FRectCategory.W, FRectCategory.H, 17, P_CHIP_BG);
  FSurface.StrokeRoundRect(FRectCategory.X, FRectCategory.Y, FRectCategory.W, FRectCategory.H, 17,
    P_CHIP_BORDER, 1);
  if FCategoryIndex = 0 then
    CatLabel := '全部分类'
  else
    CatLabel := FCategories[FCategoryIndex - 1];
  FSurface.Text(CatLabel, FRectCategory.X + 12, FRectCategory.Y + 7, FRectCategory.W - 34, 13.5,
    C_TEXT, False, zaLeft, True);
  { chevron }
  TX := FRectCategory.X + FRectCategory.W - 18;
  TY := FRectCategory.Y + 15;
  FSurface.Line(TX, TY, TX + 4, TY + 4, C_MUTED, 1.5);
  FSurface.Line(TX + 4, TY + 4, TX + 8, TY, C_MUTED, 1.5);

  { project access button }
  if FBusy then
  begin
    FSurface.FillRoundRect(FRectAccess.X, FRectAccess.Y, FRectAccess.W, FRectAccess.H, 11, P_SYNC_DIS_BG);
    FSurface.StrokeRoundRect(FRectAccess.X, FRectAccess.Y, FRectAccess.W, FRectAccess.H, 11, P_SYNC_DIS_BORDER, 1);
    FSurface.Text('项目接入', FRectAccess.X, FRectAccess.Y + 8, FRectAccess.W, 13, C_DIM, False, zaCenter);
  end
  else if FWizardOpen or FResultOpen or (FHoverId = 'access') then
  begin
    FSurface.FillRoundRect(FRectAccess.X, FRectAccess.Y, FRectAccess.W, FRectAccess.H, 11, P_CHIP_HOVER);
    FSurface.StrokeRoundRect(FRectAccess.X, FRectAccess.Y, FRectAccess.W, FRectAccess.H, 11, C_CYAN, 1.2);
    FSurface.Text('项目接入', FRectAccess.X, FRectAccess.Y + 8, FRectAccess.W, 13, C_CYAN, True, zaCenter);
  end
  else
  begin
    FSurface.FillRoundRect(FRectAccess.X, FRectAccess.Y, FRectAccess.W, FRectAccess.H, 11, P_SYNC_BG);
    FSurface.StrokeRoundRect(FRectAccess.X, FRectAccess.Y, FRectAccess.W, FRectAccess.H, 11, P_SYNC_BORDER, 1);
    FSurface.Text('项目接入', FRectAccess.X, FRectAccess.Y + 8, FRectAccess.W, 13, C_CYAN, True, zaCenter);
  end;

  { one-click share button }
  if FShareEnabled then
  begin
    if FHoverId = 'share' then
      FSurface.FillRoundRectGradient(FRectShare.X, FRectShare.Y, FRectShare.W, FRectShare.H, 11,
        C_GRAD_A_HOVER, C_GRAD_B_HOVER, False)
    else
      FSurface.FillRoundRectGradient(FRectShare.X, FRectShare.Y, FRectShare.W, FRectShare.H, 11,
        C_GRAD_A, C_GRAD_B, False);
    FSurface.Text('一键传播', FRectShare.X, FRectShare.Y + 8, FRectShare.W, 13, C_ON_GRAD, True, zaCenter);
  end
  else
  begin
    FSurface.FillRoundRect(FRectShare.X, FRectShare.Y, FRectShare.W, FRectShare.H, 11, P_SYNC_DIS_BG);
    FSurface.StrokeRoundRect(FRectShare.X, FRectShare.Y, FRectShare.W, FRectShare.H, 11, P_SYNC_DIS_BORDER, 1);
    FSurface.Text('一键传播', FRectShare.X, FRectShare.Y + 8, FRectShare.W, 13, C_DIM, False, zaCenter);
  end;

  { sync button }
  if FBusy then
  begin
    FSurface.FillRoundRect(FRectSync.X, FRectSync.Y, FRectSync.W, FRectSync.H, 11, P_SYNC_DIS_BG);
    FSurface.StrokeRoundRect(FRectSync.X, FRectSync.Y, FRectSync.W, FRectSync.H, 11, P_SYNC_DIS_BORDER, 1);
    FSurface.Text('同步站点', FRectSync.X, FRectSync.Y + 8, FRectSync.W, 13, C_DIM, False, zaCenter);
  end
  else
  begin
    if FHoverId = 'sync' then
      FSurface.FillRoundRect(FRectSync.X, FRectSync.Y, FRectSync.W, FRectSync.H, 11, P_SYNC_HOVER)
    else
      FSurface.FillRoundRect(FRectSync.X, FRectSync.Y, FRectSync.W, FRectSync.H, 11, P_SYNC_BG);
    FSurface.StrokeRoundRect(FRectSync.X, FRectSync.Y, FRectSync.W, FRectSync.H, 11,
      P_SYNC_BORDER, 1);
    FSurface.Text('同步站点', FRectSync.X, FRectSync.Y + 8, FRectSync.W, 13, P_SYNC_TEXT, False, zaCenter);
  end;

  { settings button }
  if (FHoverId = 'settings') or (FSettingIndex >= 0) then
    FSurface.FillRoundRect(FRectSettings.X, FRectSettings.Y, FRectSettings.W, FRectSettings.H, 11, P_CHIP_HOVER)
  else
    FSurface.FillRoundRect(FRectSettings.X, FRectSettings.Y, FRectSettings.W, FRectSettings.H, 11, P_CHIP_BG);
  FSurface.StrokeRoundRect(FRectSettings.X, FRectSettings.Y, FRectSettings.W, FRectSettings.H, 11,
    P_CHIP_BORDER, 1);
  { gear-like vector: ring + dot }
  TX := FRectSettings.X + FRectSettings.W / 2;
  TY := FRectSettings.Y + FRectSettings.H / 2;
  FSurface.StrokeCircle(TX, TY, 5.5, C_MUTED, 1.5);
  FSurface.StrokeCircle(TX, TY, 2.2, C_MUTED, 1.5);
end;

procedure TZStudioMainForm.PaintList;
var
  RowsTop, RowsH, FirstIdx, LastIdx, I, TotalH, ThumbH, TrackY, TrackH: Integer;
  RowY: Single;
  Item: TSearchItem;
  Selected, Hovered: Boolean;
  CountText: string;
  TrackX: Single;
begin
  { card }
  FSurface.FillRoundRect(FRectListCard.X + 2, FRectListCard.Y + 6, FRectListCard.W, FRectListCard.H, 18, P_SHADOW);
  FSurface.FillRoundRectGradient(FRectListCard.X, FRectListCard.Y, FRectListCard.W, FRectListCard.H, 18, C_CARD0, C_CARD1, True);
  FSurface.StrokeRoundRect(FRectListCard.X, FRectListCard.Y, FRectListCard.W, FRectListCard.H, 18, C_CARD_BORDER, 1);

  FSurface.Text('发现', FRectListCard.X + 18, FRectListCard.Y + 13, 100, 18, C_TEXT, True);
  FSurface.Text('按需求找到真实 Demo 与工具', FRectListCard.X + 18, FRectListCard.Y + 39, 290, 12.5, C_MUTED);
  if FResults = nil then
    CountText := '0 条'
  else
    CountText := Format('%d 条', [FTotal]);
  FSurface.FillRoundRect(FRectListCard.X + FRectListCard.W - 82, FRectListCard.Y + 16, 64, 24, 12,
    ZAlpha(C_CYAN, 28));
  FSurface.Text(CountText, FRectListCard.X + FRectListCard.W - 82, FRectListCard.Y + 21, 64, 12,
    C_CYAN, True, zaCenter);

  RowsTop := ListRowsTop;
  RowsH := ListRowsHeight;
  if (FResults = nil) or (FResults.Count = 0) then
  begin
    FSurface.Text('没有匹配的条目', FRectListCard.X + 20, RowsTop + RowsH / 2 - 28,
      FRectListCard.W - 40, 17, C_TEXT, True, zaCenter);
    FSurface.Text('调整关键词、切换类型或分类后重试', FRectListCard.X + 20, RowsTop + RowsH / 2 + 2,
      FRectListCard.W - 40, 13, C_MUTED, False, zaCenter);
    Exit;
  end;

  FSurface.PushClipRect(FRectListCard.X + 8, RowsTop, FRectListCard.W - 16, RowsH);
  FirstIdx := FListScroll div 84;
  if FirstIdx < 0 then
    FirstIdx := 0;
  LastIdx := (FListScroll + RowsH) div 84;
  if LastIdx >= FResults.Count then
    LastIdx := FResults.Count - 1;
  for I := FirstIdx to LastIdx do
  begin
    RowY := RowsTop + I * 84 - FListScroll;
    Item := TSearchItem(FResults[I]);
    Selected := I = FSelectedIndex;
    Hovered := FHoverId = 'row:' + IntToStr(I);
    PaintRow(Item, I, FRectListCard.X + 14, RowY, FRectListCard.W - 28 - 8, 78, Selected, Hovered);
  end;
  FSurface.ResetClip;

  { scroll indicator }
  TotalH := FResults.Count * 84 - 6;
  if TotalH > RowsH then
  begin
    TrackX := FRectListCard.X + FRectListCard.W - 10;
    TrackY := RowsTop;
    TrackH := RowsH;
    FSurface.FillRoundRect(TrackX, TrackY, 4, TrackH, 2, P_TRACK_BG);
    ThumbH := Round(TrackH * RowsH / TotalH);
    if ThumbH < 26 then
      ThumbH := 26;
    if ThumbH > TrackH then
      ThumbH := TrackH;
    FSurface.FillRoundRect(TrackX, TrackY + Round((TrackH - ThumbH) * FListScroll / Max(1, TotalH - RowsH)),
      4, ThumbH, 2, C_SCROLL_THUMB);
  end;
end;

procedure TZStudioMainForm.PaintRow(Item: TSearchItem; Idx: Integer; X, Y, W, H: Single;
  Selected, Hovered: Boolean);
var
  KC, RowBG, RowBorder, TitleCol, SubCol, BadgeCol, IconCol, AccentCol: TZColor;
  Tone: Integer;
  DimRow: Boolean;
  HintStr, Sub: string;
  BadgeW, TitleW, HintW: Single;
begin
  Tone := RowToneFor(Item);
  DimRow := Tone = 1;
  KC := KindColor(Item.Kind);
  HintStr := LocalHintFor(Item);

  if Tone = 0 then
  begin
    RowBG := P_ROW_READY;
    RowBorder := P_ROW_READY_BORDER;
    BadgeCol := C_GREEN;
  end
  else if Tone = 1 then
  begin
    RowBG := P_ROW_DIM;
    RowBorder := P_ROW_DIM_BORDER;
    BadgeCol := P_BADGE_DIM;
  end
  else
  begin
    RowBG := C_ROW;
    RowBorder := P_CHIP_BORDER;
    BadgeCol := StatusColorFor(HintStr);
  end;

  if Hovered and (not Selected) then
  begin
    if Tone = 0 then
      RowBG := P_ROW_READY_HOVER
    else if Tone = 1 then
      RowBG := P_ROW_DIM_HOVER
    else
      RowBG := C_ROW_HOVER;
  end;

  if Selected then
  begin
    FSurface.FillRoundRectGradient(X, Y, W, H, 12, P_SEL_BG_A, P_SEL_BG_B, False);
    FSurface.StrokeRoundRect(X, Y, W, H, 12, P_SEL_BORDER, 1.4);
  end
  else
  begin
    FSurface.FillRoundRect(X, Y, W, H, 12, RowBG);
    FSurface.StrokeRoundRect(X, Y, W, H, 12, RowBorder, 1);
  end;

  if DimRow then
  begin
    TitleCol := P_ROW_DIM_TITLE;
    SubCol := P_ROW_DIM_SUB;
    IconCol := ZAlpha(KC, 145);
    AccentCol := ZAlpha(KC, 85);
  end
  else
  begin
    TitleCol := C_TEXT;
    SubCol := C_MUTED;
    IconCol := KC;
    AccentCol := KC;
  end;

  { left accent bar }
  FSurface.FillRoundRect(X + 1, Y + 14, 3, H - 28, 2, AccentCol);

  { icon tile }
  if Tone = 0 then
  begin
    FSurface.FillRoundRect(X + 14, Y + 18, 38, 38, 11, ZAlpha(KC, 52));
    FSurface.StrokeRoundRect(X + 14, Y + 18, 38, 38, 11, ZAlpha(KC, 120), 1.3);
  end
  else if Tone = 1 then
  begin
    FSurface.FillRoundRect(X + 14, Y + 18, 38, 38, 11, ZAlpha(KC, 20));
    FSurface.StrokeRoundRect(X + 14, Y + 18, 38, 38, 11, ZAlpha(KC, 48), 1);
  end
  else
  begin
    FSurface.FillRoundRect(X + 14, Y + 18, 38, 38, 11, ZAlpha(KC, 36));
    FSurface.StrokeRoundRect(X + 14, Y + 18, 38, 38, 11, ZAlpha(KC, 90), 1);
  end;
  FSurface.Text(KindShort(Item.Kind), X + 14, Y + 27, 38, 15, IconCol, True, zaCenter);

  HintW := FSurface.TextWidth(HintStr, 12, False) + 18;
  if HintW < 44 then
    HintW := 44;
  if HintW > 86 then
    HintW := 86;
  BadgeW := HintW;
  TitleW := W - 64 - BadgeW - 10;
  if TitleW < 80 then
    TitleW := 80;

  { title }
  FSurface.Text(Item.Title, X + 62, Y + 12, TitleW, 16, TitleCol, not DimRow, zaLeft, True);
  { subtitle }
  Sub := KindSubtitle(Item);
  FSurface.Text(Sub, X + 62, Y + 40, TitleW, 13, SubCol, False, zaLeft, True);

  { status badge }
  if Tone = 0 then
  begin
    FSurface.FillRoundRect(X + W - BadgeW - 12, Y + 24, BadgeW, 26, 13, ZAlpha(BadgeCol, 46));
    FSurface.StrokeRoundRect(X + W - BadgeW - 12, Y + 24, BadgeW, 26, 13, ZAlpha(BadgeCol, 115), 1);
    FSurface.Text(HintStr, X + W - BadgeW - 12, Y + 29, BadgeW, 12, BadgeCol, True, zaCenter, True);
  end
  else if Tone = 1 then
  begin
    FSurface.FillRoundRect(X + W - BadgeW - 12, Y + 24, BadgeW, 26, 13, ZAlpha(BadgeCol, 16));
    FSurface.StrokeRoundRect(X + W - BadgeW - 12, Y + 24, BadgeW, 26, 13, ZAlpha(BadgeCol, 48), 1);
    FSurface.Text(HintStr, X + W - BadgeW - 12, Y + 29, BadgeW, 12, BadgeCol, False, zaCenter, True);
  end
  else
  begin
    FSurface.FillRoundRect(X + W - BadgeW - 12, Y + 24, BadgeW, 26, 13, ZAlpha(BadgeCol, 30));
    FSurface.StrokeRoundRect(X + W - BadgeW - 12, Y + 24, BadgeW, 26, 13, ZAlpha(BadgeCol, 82), 1);
    FSurface.Text(HintStr, X + W - BadgeW - 12, Y + 29, BadgeW, 12, BadgeCol, False, zaCenter, True);
  end;
end;

procedure TZStudioMainForm.PaintDetail;
var
  RX, RY, RW, RH: Single;
  HasImage: Boolean;
  ImgW, ImgH: Single;
  TitleX, TitleY, TitleW, TitleH, Btm, SubBtm: Single;
  KindW, StatusW, HeroBottom, DividerY: Single;
  BodyX, BodyY, BodyW, BodyH: Single;
  Lines: TStringList;
  I, P, ActionTop: Integer;
  S, LabelPart, ValPart: string;
  CurY, ScrollMax, PillW, DlTop: Single;
  Col: TZColor;
begin
  FillChar(FRectDl, SizeOf(FRectDl), 0);
  RX := FRectDetailCard.X;
  RY := FRectDetailCard.Y;
  RW := FRectDetailCard.W;
  RH := FRectDetailCard.H;
  FSurface.FillRoundRect(RX + 2, RY + 6, RW, RH, 18, P_SHADOW);
  FSurface.FillRoundRectGradient(RX, RY, RW, RH, 18, C_CARD0, C_CARD1, True);
  FSurface.StrokeRoundRect(RX, RY, RW, RH, 18, C_CARD_BORDER, 1);

  if FSelected = nil then
  begin
    FSurface.StrokeCircle(RX + RW / 2, RY + RH / 2 - 46, 24, P_EMPTY_STROKE, 2);
    FSurface.Line(RX + RW / 2 - 8, RY + RH / 2 - 54, RX + RW / 2 - 8, RY + RH / 2 - 38, C_DIM, 2);
    FSurface.FillCircle(RX + RW / 2 - 8, RY + RH / 2 - 32, 1.4, C_DIM);
    FSurface.Text(FDetailTitle, RX + 20, RY + RH / 2 - 6, RW - 40, 19, C_TEXT, True, zaCenter);
    FSurface.Text(FDetailSubtitle, RX + 20, RY + RH / 2 + 28, RW - 40, 14, C_MUTED, False, zaCenter);
    Exit;
  end;

  { hero }
  HasImage := False;
  ImgW := 196;
  ImgH := 118;
  if FDetailImage <> '' then
    HasImage := FSurface.DrawImage(FDetailImage, RX + 22, RY + 54, ImgW, ImgH, 12);
  if HasImage then
  begin
    FSurface.StrokeRoundRect(RX + 22, RY + 54, ImgW, ImgH, 12, P_IMG_BORDER, 1);
    TitleX := RX + 234;
    TitleY := RY + 48;
    TitleW := RW - 234 - 24;
  end
  else
  begin
    TitleX := RX + 24;
    TitleY := RY + 48;
    TitleW := RW - 48;
  end;

  if (FSelected <> nil) and ((FSelected.Kind = 'demo') or (FSelected.Kind = 'repo')) then
  begin
    TitleW := TitleW - 144;
    if TitleW < 190 then
      TitleW := 190;
  end;

  { kind line }
  KindW := FSurface.TextWidth(FDetailKind, 13, True);

  FSurface.FillRoundRect(RX + 22, RY + 16, ZMinF(KindW + 22, RW - 160), 26, 13,
    ZAlpha(KindColor(FSelected.Kind), 32));
  FSurface.Text(FDetailKind, RX + 33, RY + 21, RW - 180, 13, KindColor(FSelected.Kind), True, zaLeft, True);

  { status pill on the right }
  StatusW := FSurface.TextWidth(FDetailStatus, 12.5, False) + 34;
  if StatusW < 64 then
    StatusW := 64;
  if StatusW > 150 then
    StatusW := 150;
  FSurface.FillRoundRect(RX + RW - StatusW - 20, RY + 16, StatusW, 26, 13,
    ZAlpha(StatusColorFor(FDetailStatus), 30));
  FSurface.StrokeRoundRect(RX + RW - StatusW - 20, RY + 16, StatusW, 26, 13,
    ZAlpha(StatusColorFor(FDetailStatus), 80), 1);
  FSurface.Text(FDetailStatus, RX + RW - StatusW - 20, RY + 21, StatusW, 12.5,
    StatusColorFor(FDetailStatus), False, zaCenter, True);

  { download source toggle (GitHub / Gitee) }
  if (FRectSource.W > 0) then
  begin
    if FDownloadSource = 'gitee' then
    begin
      FSurface.FillRoundRect(FRectSource.X, FRectSource.Y, FRectSource.W, FRectSource.H, 13, ZAlpha(C_PINK, 34));
      FSurface.StrokeRoundRect(FRectSource.X, FRectSource.Y, FRectSource.W, FRectSource.H, 13, ZAlpha(C_PINK, 150), 1);
      FSurface.Text('下载源 · Gitee', FRectSource.X, FRectSource.Y + 5, FRectSource.W, 12.5, C_PINK, True, zaCenter, True);
    end
    else
    begin
      FSurface.FillRoundRect(FRectSource.X, FRectSource.Y, FRectSource.W, FRectSource.H, 13, ZAlpha(C_CYAN, 26));
      FSurface.StrokeRoundRect(FRectSource.X, FRectSource.Y, FRectSource.W, FRectSource.H, 13, ZAlpha(C_CYAN, 140), 1);
      FSurface.Text('下载源 · GitHub', FRectSource.X, FRectSource.Y + 5, FRectSource.W, 12.5, C_CYAN, True, zaCenter, True);
    end;
  end;

  { title + subtitle }
  TitleH := FSurface.Paragraph(FDetailTitle, TitleX, TitleY, TitleW, 21, C_TEXT, True, 1.36);
  if TitleH > RY + 136 then
    TitleH := RY + 136;
  SubBtm := FSurface.Paragraph(FDetailSubtitle, TitleX, TitleH + 2, TitleW, 13.5, C_MUTED, False, 1.45);
  if SubBtm > RY + 172 then
    SubBtm := RY + 172;
  if HasImage then
  begin
    HeroBottom := RY + 186;
    DividerY := RY + 190;
  end
  else
  begin
    HeroBottom := RY + 118;
    DividerY := RY + 124;
  end;
  FSurface.Line(RX + 22, DividerY, RX + RW - 22, DividerY, P_DIVIDER, 1);

  { body }
  ActionTop := Round(RY + RH) - 66;
  BodyX := RX + 24;
  BodyY := DividerY + 12;
  BodyW := RW - 48 - 8;
  BodyH := ActionTop - 10 - BodyY;
  if BodyH < 80 then
    BodyH := 80;
  FDetailViewH := BodyH;

  { three-channel one-click downloads: zpascal.net / GitHub Releases / Gitee Releases }
  if (Length(FDlChannels) > 0) and (FSelected <> nil) and
    ((FSelected.Kind = 'demo') or (FSelected.Kind = 'repo') or (FSelected.Kind = 'project')) then
  begin
    FSurface.Text('一键下载（三套直链，任选其一）：', BodyX, BodyY, BodyW, 12.5, C_LABEL, True, zaLeft, True);
    PillW := (BodyW - 16) / 3;
    if PillW > 156 then
      PillW := 156;
    if PillW < 96 then
      PillW := 96;
    DlTop := BodyY + 24;
    for I := 0 to High(FDlChannels) do
    begin
      if I > 2 then
        Break;
      FRectDl[I] := R(BodyX + I * (PillW + 8), DlTop, PillW, 26);
      if FDlChannels[I].Key = 'zpascal' then
        Col := C_CYAN
      else if FDlChannels[I].Key = 'gitee' then
        Col := C_PINK
      else
        Col := C_GREEN;
      FSurface.FillRoundRect(FRectDl[I].X, FRectDl[I].Y, FRectDl[I].W, FRectDl[I].H, 13, ZAlpha(Col, 24));
      FSurface.StrokeRoundRect(FRectDl[I].X, FRectDl[I].Y, FRectDl[I].W, FRectDl[I].H, 13, ZAlpha(Col, 150), 1);
      FSurface.Text(FDlChannels[I].Caption, FRectDl[I].X, FRectDl[I].Y + 5, FRectDl[I].W, 11.5, Col, True, zaCenter, True);
    end;
    BodyY := BodyY + 54;
    BodyH := ActionTop - 10 - BodyY;
    if BodyH < 80 then
      BodyH := 80;
    FDetailViewH := BodyH;
  end;

  Lines := TStringList.Create;
  try
    Lines.Text := FDetailText;
    FSurface.PushClipRect(BodyX - 4, BodyY - 2, RW - 40, BodyH + 4);
    CurY := BodyY - FDetailScroll;
    for I := 0 to Lines.Count - 1 do
    begin
      S := TrimRight(Lines[I]);
      if Trim(S) = '' then
      begin
        CurY := CurY + 7;
        Continue;
      end;
      P := Pos('：', S);
      if (P > 1) and (UTF8Length(Copy(S, 1, P - 1)) <= 10) and (Copy(S, 1, 1) <> '·') then
      begin
        LabelPart := Copy(S, 1, P - 1);
        ValPart := Trim(Copy(S, P + Length('：'), MaxInt));
        CurY := CurY + 3;
        if CurY + 22 > BodyY - 2 then
        begin
          if CurY < BodyY + BodyH then
          begin
            FSurface.FillRoundRect(BodyX, CurY + 4, 3, 14, 1.5, C_CYAN);
            FSurface.Text(LabelPart, BodyX + 10, CurY, BodyW - 10, 13.5, C_LABEL, True, zaLeft, True);
          end;
        end;
        CurY := CurY + 21;
        if ValPart <> '' then
          CurY := FSurface.Paragraph(ValPart, BodyX + 10, CurY, BodyW - 10, 16, C_BODY, False, 1.62);
        CurY := CurY + 7;
      end
      else
      begin
        CurY := FSurface.Paragraph(S, BodyX, CurY, BodyW, 16, C_BODY, False, 1.62) + 4;
      end;
    end;
    FSurface.ResetClip;
    FDetailContentH := MeasureDetailHeight(BodyW);
  finally
    Lines.Free;
  end;

  ScrollMax := FDetailContentH - BodyH;
  if ScrollMax < 0 then
    ScrollMax := 0;
  if FDetailScroll > ScrollMax then
    FDetailScroll := ScrollMax;
  if FDetailContentH > BodyH then
  begin
    FSurface.FillRoundRect(RX + RW - 12, BodyY, 4, BodyH, 2, P_DIVIDER_SOFT);
    FSurface.FillRoundRect(RX + RW - 12, BodyY + Round((BodyH - ZMaxF(24, BodyH * BodyH / FDetailContentH)) * FDetailScroll / ZMaxF(1, ScrollMax)),
      4, ZMaxF(24, BodyH * BodyH / FDetailContentH), 2, C_SCROLL_THUMB);
  end;

  { action bar }
  FSurface.Line(RX + 22, ActionTop, RX + RW - 22, ActionTop, P_DIVIDER, 1);
  { primary }
  if FPrimaryEnabled then
  begin
    if FHoverId = 'primary' then
      FSurface.FillRoundRectGradient(FRectPrimary.X, FRectPrimary.Y, FRectPrimary.W, FRectPrimary.H, 12,
        C_GRAD_A_HOVER, C_GRAD_B_HOVER, False)
    else
      FSurface.FillRoundRectGradient(FRectPrimary.X, FRectPrimary.Y, FRectPrimary.W, FRectPrimary.H, 12,
        C_GRAD_A, C_GRAD_B, False);
    FSurface.Text(FPrimaryCaption, FRectPrimary.X, FRectPrimary.Y + 10, FRectPrimary.W, 14.5,
      C_ON_GRAD, True, zaCenter);
  end
  else
  begin
    FSurface.FillRoundRect(FRectPrimary.X, FRectPrimary.Y, FRectPrimary.W, FRectPrimary.H, 12,
      P_PRIMARY_DIS_BG);
    FSurface.Text(FPrimaryCaption, FRectPrimary.X, FRectPrimary.Y + 10, FRectPrimary.W, 14.5,
      P_PRIMARY_DIS_TEXT, False, zaCenter);
  end;

  { run readiness hint beside the primary button }
  if (FSelected <> nil) and (FSelected.Kind = 'demo') and (FPrimaryHint <> '') then
  begin
    if FPrimaryHintKind = 1 then
      FSurface.Text(FPrimaryHint, FRectRunHint.X, FRectRunHint.Y + 12, FRectRunHint.W, 12, C_GREEN, True, zaCenter, True)
    else
      FSurface.Text(FPrimaryHint, FRectRunHint.X, FRectRunHint.Y + 12, FRectRunHint.W, 12, C_AMBER, True, zaCenter, True);
  end;

  { secondary }
  if FSecondaryEnabled then
  begin
    if FHoverId = 'secondary' then
      FSurface.FillRoundRect(FRectSecondary.X, FRectSecondary.Y, FRectSecondary.W, FRectSecondary.H, 12,
        P_SECONDARY_HOVER)
    else
      FSurface.FillRoundRect(FRectSecondary.X, FRectSecondary.Y, FRectSecondary.W, FRectSecondary.H, 12,
        P_SECONDARY_BG);
    FSurface.StrokeRoundRect(FRectSecondary.X, FRectSecondary.Y, FRectSecondary.W, FRectSecondary.H, 12,
      P_SECONDARY_BORDER, 1);
    FSurface.Text(FSecondaryCaption, FRectSecondary.X, FRectSecondary.Y + 10, FRectSecondary.W, 13.5,
      C_TEXT, False, zaCenter);
  end
  else
  begin
    FSurface.FillRoundRect(FRectSecondary.X, FRectSecondary.Y, FRectSecondary.W, FRectSecondary.H, 12,
      P_SECONDARY_DIS_BG);
    FSurface.Text(FSecondaryCaption, FRectSecondary.X, FRectSecondary.Y + 10, FRectSecondary.W, 13.5,
      C_DIM, False, zaCenter);
  end;

  { open folder }
  if FOpenFolderEnabled then
  begin
    if FHoverId = 'openfolder' then
      FSurface.FillRoundRect(FRectOpenFolder.X, FRectOpenFolder.Y, FRectOpenFolder.W, FRectOpenFolder.H, 12,
        P_OUTLINE_HOVER)
    else
      FSurface.FillRoundRect(FRectOpenFolder.X, FRectOpenFolder.Y, FRectOpenFolder.W, FRectOpenFolder.H, 12,
        P_OUTLINE_BG);
    FSurface.Text(FOpenFolderCaption, FRectOpenFolder.X, FRectOpenFolder.Y + 10, FRectOpenFolder.W, 13,
      C_MUTED, False, zaCenter);
  end
  else
    FSurface.Text(FOpenFolderCaption, FRectOpenFolder.X, FRectOpenFolder.Y + 10, FRectOpenFolder.W, 13,
      P_OUTLINE_DIS_TEXT, False, zaCenter);

  { open url }
  if FOpenUrlEnabled then
  begin
    if FHoverId = 'openurl' then
      FSurface.FillRoundRect(FRectOpenUrl.X, FRectOpenUrl.Y, FRectOpenUrl.W, FRectOpenUrl.H, 12,
        P_OUTLINE_HOVER)
    else
      FSurface.FillRoundRect(FRectOpenUrl.X, FRectOpenUrl.Y, FRectOpenUrl.W, FRectOpenUrl.H, 12,
        P_OUTLINE_BG);
    FSurface.Text(FOpenUrlCaption, FRectOpenUrl.X, FRectOpenUrl.Y + 10, FRectOpenUrl.W, 13,
      C_MUTED, False, zaCenter);
  end
  else
    FSurface.Text(FOpenUrlCaption, FRectOpenUrl.X, FRectOpenUrl.Y + 10, FRectOpenUrl.W, 13,
      P_OUTLINE_DIS_TEXT, False, zaCenter);
  KindW := 0;
  Btm := 0;
end;

function TZStudioMainForm.MeasureDetailHeight(MaxWidth: Single): Single;
var
  Lines: TStringList;
  I, P: Integer;
  S, ValPart: string;
  H: Single;
begin
  Result := 0;
  if Trim(FDetailText) = '' then
    Exit;
  Lines := TStringList.Create;
  try
    Lines.Text := FDetailText;
    for I := 0 to Lines.Count - 1 do
    begin
      S := TrimRight(Lines[I]);
      if Trim(S) = '' then
      begin
        Result := Result + 7;
        Continue;
      end;
      P := Pos('：', S);
      if (P > 1) and (UTF8Length(Copy(S, 1, P - 1)) <= 10) and (Copy(S, 1, 1) <> '·') then
      begin
        ValPart := Trim(Copy(S, P + Length('：'), MaxInt));
        H := 3 + 21;
        if ValPart <> '' then
          H := H + FSurface.MeasureWrapped(ValPart, MaxWidth - 10, 16, False, 1.62);
        Result := Result + H + 7;
      end
      else
        Result := Result + FSurface.MeasureWrapped(S, MaxWidth, 16, False, 1.62) + 4;
    end;
  finally
    Lines.Free;
  end;
  Result := Result + 8;
end;

procedure TZStudioMainForm.PaintTask(W, H: Integer);
var
  X, Y, PW, PH: Integer;
  TrackX, TrackY, TrackW, TrackH, FillW, SheenW, SheenX, SegW, SegX: Single;
  PctText, RateTxt: string;
  Sub: array[0..1] of string;
  StepLabels: array[0..3] of string;
  StepCount, StepActive, I: Integer;
  StepW, StepX, StepY, StepH: Single;
  KC: TZColor;
  RemainSec: Integer;
  Pulse: Integer;
  StageCode: Integer;
begin
  X := 20;
  Y := H - 30 - 132;
  PW := W - 40;
  PH := 116;
  FSurface.FillRoundRect(X + 2, Y + 5, PW, PH, 16, P_TASK_SHADOW);
  FSurface.FillRoundRectGradient(X, Y, PW, PH, 16, P_TASK_BG1, P_TASK_BG2, False);
  FSurface.StrokeRoundRect(X, Y, PW, PH, 16, P_TASK_BORDER, 1.2);

  if (FTaskKind = 'model-download') or (FTaskKind = 'env-prepare') then
    KC := C_VIOLET
  else if FTaskKind = 'repo-download' then
    KC := C_BLUE
  else if FTaskKind = 'bundle-download' then
    KC := C_CYAN
  else
    KC := C_CYAN;
  FSurface.FillRoundRect(X + 18, Y + 18, 44, 44, 12, ZAlpha(KC, 40));
  FSurface.StrokeRoundRect(X + 18, Y + 18, 44, 44, 12, ZAlpha(KC, 110), 1);
  if FTaskKind = 'model-download' then
    FSurface.Text('模', X + 18, Y + 29, 44, 17, KC, True, zaCenter)
  else if FTaskKind = 'repo-download' then
    FSurface.Text('仓', X + 18, Y + 29, 44, 17, KC, True, zaCenter)
  else if FTaskKind = 'bundle-download' then
    FSurface.Text('包', X + 18, Y + 29, 44, 17, KC, True, zaCenter)
  else if FTaskKind = 'integrate-project' then
    FSurface.Text('接', X + 18, Y + 29, 44, 17, KC, True, zaCenter)
  else
    FSurface.Text('演', X + 18, Y + 29, 44, 17, KC, True, zaCenter);

  FSurface.Text(FTaskTitle, X + 78, Y + 9, PW - 78 - 150, 16, C_TEXT, True, zaLeft, True);
  Sub[0] := FTaskStage + ' · 已用 ' + FormatElapsed(FTaskStartTick);
  if (FTaskPercent >= 1) and (FTaskPercent < 100) and (FTaskRatePct > 0.5) then
  begin
    RateTxt := Format('%.0f%%/s', [FTaskRatePct]);
    RemainSec := Round((100 - FTaskPercent) / FTaskRatePct);
    if RemainSec < 1 then
      RemainSec := 1;
    if RemainSec >= 60 then
      RateTxt := RateTxt + Format(' · 约剩 %d分%02d秒', [RemainSec div 60, RemainSec mod 60])
    else
      RateTxt := RateTxt + Format(' · 约剩 %d秒', [RemainSec]);
    Sub[1] := ' · ' + RateTxt;
  end
  else
    Sub[1] := ' · 后台运行，可继续浏览';
  FSurface.Text(Sub[0] + Sub[1], X + 78, Y + 30, PW - 78 - 170, 12.5, C_MUTED, False, zaLeft, True);
  FSurface.Text(FTaskDetail, X + 78, Y + 47, PW - 78 - 170, 12, C_DIM, False, zaLeft, True);

  if FTaskPercent < 0 then
    PctText := '··'
  else
    PctText := IntToStr(FTaskPercent) + '%';
  FSurface.Text(PctText, X + PW - 144, Y + 6, 122, 25, C_TEXT, True, zaRight);

  { pipeline steps: real stage mapping from worker stage code }
  StepLabels[0] := '项目'; StepLabels[1] := '模型'; StepLabels[2] := '环境'; StepLabels[3] := '启动';
  StepCount := 4;
  StageCode := FTaskStageCode;
  StepActive := 0;
  if FTaskKind = 'demo-run' then
  begin
    StepLabels[0] := '项目'; StepLabels[1] := '模型'; StepLabels[2] := '环境'; StepLabels[3] := '启动';
    StepCount := 4;
    if (StageCode = 0) or (StageCode = 1) then
      StepActive := 0
    else if StageCode = 10 then
      StepActive := 1
    else if (StageCode = 9) or (StageCode = 7) then
      StepActive := 2
    else
      StepActive := 3;
  end
  else if FTaskKind = 'bundle-download' then
  begin
    StepLabels[0] := '项目'; StepLabels[1] := '模型'; StepLabels[2] := '校验'; StepLabels[3] := '';
    StepCount := 3;
    if StageCode = 1 then
      StepActive := 0
    else if StageCode = 10 then
      StepActive := 1
    else
      StepActive := 2;
  end
  else if FTaskKind = 'repo-download' then
  begin
    StepLabels[0] := '下载'; StepLabels[1] := '校验'; StepLabels[2] := '完成'; StepLabels[3] := '';
    StepCount := 3;
    if (StageCode = 0) or (StageCode = 1) then
      StepActive := 0
    else if StageCode = 2 then
      StepActive := 1
    else
      StepActive := 2;
  end
  else if FTaskKind = 'model-download' then
  begin
    StepLabels[0] := '环境'; StepLabels[1] := '模型'; StepLabels[2] := '校验'; StepLabels[3] := '';
    StepCount := 3;
    if (StageCode = 9) or (StageCode = 0) then
      StepActive := 0
    else if StageCode = 10 then
      StepActive := 1
    else
      StepActive := 2;
  end
  else if FTaskKind = 'env-prepare' then
  begin
    StepLabels[0] := '工具'; StepLabels[1] := '依赖'; StepLabels[2] := '完成'; StepLabels[3] := '';
    StepCount := 3;
    if StageCode = 9 then
      StepActive := 1
    else
      StepActive := 2;
  end
  else if FTaskKind = 'integrate-project' then
  begin
    StepLabels[0] := '工程'; StepLabels[1] := '引用'; StepLabels[2] := '生成'; StepLabels[3] := '校验';
    StepCount := 4;
    if StageCode <= 1 then
      StepActive := 0
    else if StageCode = 2 then
      StepActive := 1
    else if StageCode = 3 then
      StepActive := 2
    else if StageCode = 4 then
      StepActive := 3
    else
      StepActive := 4;
  end;
  StepY := Y + 68;
  StepH := 22;
  StepW := (PW - 78 - 20 - (StepCount - 1) * 6) / StepCount;
  if StepW > 168 then
    StepW := 168;
  StepX := X + 78;
  for I := 0 to StepCount - 1 do
  begin
    if I < StepActive then
    begin
      FSurface.FillRoundRect(StepX, StepY, StepW, StepH, 11, ZAlpha(C_GREEN, 18));
      FSurface.StrokeRoundRect(StepX, StepY, StepW, StepH, 11, ZAlpha(C_GREEN, 80), 1);
      FSurface.Text('✓ ' + StepLabels[I], StepX, StepY + 3, StepW, 12, C_GREEN, True, zaCenter, True);
    end
    else if I = StepActive then
    begin
      Pulse := Round(0.5 + 0.5 * Sin(GetTickCount64 / 260.0));
      FSurface.FillRoundRect(StepX, StepY, StepW, StepH, 11, ZAlpha(KC, 34 + Pulse * 24));
      FSurface.StrokeRoundRect(StepX, StepY, StepW, StepH, 11, ZAlpha(KC, 130 + Pulse * 60), 1.2);
      FSurface.Text(StepLabels[I] + ' ···', StepX, StepY + 3, StepW, 12, C_TEXT, True, zaCenter, True);
    end
    else
    begin
      FSurface.FillRoundRect(StepX, StepY, StepW, StepH, 11, P_CHIP_BG);
      FSurface.StrokeRoundRect(StepX, StepY, StepW, StepH, 11, P_CHIP_BORDER, 1);
      FSurface.Text(StepLabels[I], StepX, StepY + 3, StepW, 12, C_DIM, False, zaCenter);
    end;
    StepX := StepX + StepW + 6;
  end;

  { cancel button }
  if FTaskCancelPending then
  begin
    FSurface.FillRoundRect(FRectTaskCancel.X, FRectTaskCancel.Y, FRectTaskCancel.W, FRectTaskCancel.H, 8,
      P_TASK_CANCEL_PENDING);
    FSurface.Text('取消中', FRectTaskCancel.X, FRectTaskCancel.Y + 6, FRectTaskCancel.W, 12.5, C_DIM, False, zaCenter);
  end
  else
  begin
    if FHoverId = 'taskcancel' then
      FSurface.FillRoundRect(FRectTaskCancel.X, FRectTaskCancel.Y, FRectTaskCancel.W, FRectTaskCancel.H, 8,
        P_TASK_CANCEL_HOVER)
    else
      FSurface.FillRoundRect(FRectTaskCancel.X, FRectTaskCancel.Y, FRectTaskCancel.W, FRectTaskCancel.H, 8,
        P_TASK_CANCEL_BG);
    FSurface.StrokeRoundRect(FRectTaskCancel.X, FRectTaskCancel.Y, FRectTaskCancel.W, FRectTaskCancel.H, 8,
      P_TASK_CANCEL_BORDER, 1);
    FSurface.Text('取消', FRectTaskCancel.X, FRectTaskCancel.Y + 6, FRectTaskCancel.W, 12.5,
      P_TASK_CANCEL_TEXT, False, zaCenter);
  end;

  { animated progress bar }
  TrackX := X + 78;
  TrackY := Y + 98;
  TrackW := PW - 78 - 20;
  TrackH := 7;
  FSurface.FillRoundRect(TrackX, TrackY, TrackW, TrackH, 3.5, P_TASK_TRACK);
  if FTaskPercent > 0 then
  begin
    FillW := TrackW * Min(100, FTaskPercent) / 100;
    if FillW < 8 then
      FillW := 8;
    FSurface.FillRoundRectGradient(TrackX, TrackY, FillW, TrackH, 3.5, C_CYAN, C_VIOLET, False);
    SheenW := 46;
    SheenX := TrackX + ((GetTickCount64 div 8) mod Max(1, Round(TrackW))) - SheenW;
    if SheenX < TrackX then
      SheenX := TrackX;
    if SheenX + SheenW > TrackX + FillW then
      SheenX := TrackX + FillW - SheenW;
    if SheenX >= TrackX then
    begin
      FSurface.PushClipRound(TrackX, TrackY, FillW, TrackH, 3.5);
      FSurface.FillGradientRect(SheenX, TrackY, SheenW, TrackH, ZAlpha(TZColor($FFFFFFFF), 0), P_SHEEN_END, False);
      FSurface.ResetClip;
    end;
  end
  else
  begin
    SegW := 110;
    SegX := TrackX + ((GetTickCount64 div 6) mod Max(1, Round(TrackW + SegW))) - SegW;
    FSurface.PushClipRound(TrackX, TrackY, TrackW, TrackH, 3.5);
    FSurface.FillRoundRectGradient(SegX, TrackY, SegW, TrackH, 3.5, C_CYAN, C_VIOLET, False);
    FSurface.ResetClip;
  end;
  Pulse := 0;
end;

procedure TZStudioMainForm.PaintStatus(W, H: Integer);
var
  Y: Single;
  LeftText, RightText: string;
begin
  Y := H - 30;
  FSurface.FillRect(0, Y, W, 30, P_STATUS_BG);
  FSurface.Line(0, Y, W, Y, P_STATUS_LINE, 1);
  FSurface.FillCircle(21, Y + 15, 3.5, C_GREEN);
  if FBusy then
    LeftText := '后台任务运行中 · 界面保持可操作'
  else if FResults = nil then
    LeftText := '数据库未连接'
  else
    LeftText := Format('数据库已连接 · %d 条匹配 · %s', [FTotal, KindLabel(KindCodeForChip(FKindIndex))]);
  if FLastActivity <> '' then
    LeftText := LeftText + '  ·  ' + ShortenForDisplay(FLastActivity, 70);
  FSurface.Text(LeftText, 32, Y + 7, W - 330, 12, C_MUTED, False, zaLeft, True);
  RightText := '主入口 zpascal.net  ·  Z-Studio 2.8';
  FSurface.Text(RightText, W - 310, Y + 7, 292, 12, C_DIM, False, zaRight);
end;

procedure TZStudioMainForm.PaintPopup;
var
  I, VisibleCount: Integer;
  ItemY: Single;
  LabelText: string;
  Sel, Hov: Boolean;
begin
  FSurface.FillRoundRect(FRectPopup.X + 2, FRectPopup.Y + 4, FRectPopup.W, FRectPopup.H, 12, P_POPUP_SHADOW);
  FSurface.FillRoundRectGradient(FRectPopup.X, FRectPopup.Y, FRectPopup.W, FRectPopup.H, 12,
    P_POPUP_BG1, P_POPUP_BG2, True);
  FSurface.StrokeRoundRect(FRectPopup.X, FRectPopup.Y, FRectPopup.W, FRectPopup.H, 12, P_POPUP_BORDER, 1);
  FSurface.PushClipRect(FRectPopup.X + 6, FRectPopup.Y + 6, FRectPopup.W - 12, FRectPopup.H - 12);
  VisibleCount := FPopupVisibleRows;
  for I := 0 to VisibleCount - 1 do
  begin
    if FPopupScroll + I > FCategories.Count then
      Break;
    ItemY := FRectPopup.Y + FPopupItemsTop + (FPopupScroll + I - FPopupScroll) * 34;
    Sel := FPopupScroll + I = FCategoryIndex;
    Hov := FHoverId = 'popup:' + IntToStr(FPopupScroll + I);
    if Sel then
      FSurface.FillRoundRect(FRectPopup.X + 6, ItemY, FRectPopup.W - 12, 32, 8, P_POPUP_SEL)
    else if Hov then
      FSurface.FillRoundRect(FRectPopup.X + 6, ItemY, FRectPopup.W - 12, 32, 8, P_POPUP_HOVER);
    if FPopupScroll + I = 0 then
      LabelText := '全部分类'
    else
      LabelText := FCategories[FPopupScroll + I - 1];
    if Sel then
      FSurface.Text(LabelText, FRectPopup.X + 18, ItemY + 8, FRectPopup.W - 36, 13.5, C_CYAN, True, zaLeft, True)
    else if Hov then
      FSurface.Text(LabelText, FRectPopup.X + 18, ItemY + 8, FRectPopup.W - 36, 13.5, C_TEXT, False, zaLeft, True)
    else
      FSurface.Text(LabelText, FRectPopup.X + 18, ItemY + 8, FRectPopup.W - 36, 13.5, C_BODY, False, zaLeft, True);
    if Sel then
      FSurface.FillCircle(FRectPopup.X + FRectPopup.W - 18, ItemY + 16, 3, C_CYAN);
  end;
  FSurface.ResetClip;
  if FPopupScroll > 0 then
    FSurface.Text('▲', FRectPopup.X + FRectPopup.W / 2, FRectPopup.Y + 2, 20, 9, C_DIM, False, zaCenter)
  else
    FSurface.Text('', 0, 0, 0, 10, C_DIM);
  { small scrollbar thumb }
  if FCategories.Count + 1 > VisibleCount then
    FSurface.FillRoundRect(FRectPopup.X + FRectPopup.W - 7, FRectPopup.Y + 10 + (FRectPopup.H - 20) * FPopupScroll / (FCategories.Count + 1),
      3, 26, 1.5, C_SCROLL_THUMB);
end;

procedure TZStudioMainForm.PaintSettings(W, H: Integer);
var
  I: Integer;
  RX, RY, RW, RH, TextW: Single;
  Field, EnvPanel: TZRectF;
  Val, Ph, PyText, CppText, ModelText, Parts: string;
  IsFocused, PyReady, CppOk, ModelReady: Boolean;
  CaretX: Single;
  DotCol: TZColor;
begin
  FSurface.FillRect(0, 0, W, H, P_OVERLAY);
  RX := FRectSettingsCard.X;
  RY := FRectSettingsCard.Y;
  RW := FRectSettingsCard.W;
  RH := FRectSettingsCard.H;
  FSurface.FillRoundRect(RX + 4, RY + 10, RW, RH, 20, P_SETTINGS_SHADOW);
  FSurface.FillRoundRectGradient(RX, RY, RW, RH, 20, P_SETTINGS_BG1, P_SETTINGS_BG2, True);
  FSurface.StrokeRoundRect(RX, RY, RW, RH, 20, P_SETTINGS_BORDER, 1.2);

  FSurface.Text('设置', RX + 28, RY + 18, 0, 22, C_TEXT, True);
  FSurface.Text('本机路径与运行环境 · 右上角可切 Python 镜像 · 保存后立即生效', RX + 28, RY + 50, RW - 56, 13, C_MUTED);
  FSurface.Line(RX + 28, RY + 76, RX + RW - 28, RY + 76, P_DIVIDER, 1);

  { Python 依赖镜像：点击循环 Auto/清华/阿里/腾讯/中科大/华为/官方，立即持久化 }
  if FHoverId = 'setmirror' then
    FSurface.FillRoundRect(FRectSettingsMirror.X, FRectSettingsMirror.Y, FRectSettingsMirror.W,
      FRectSettingsMirror.H, 15, P_BROWSE_HOVER)
  else
    FSurface.FillRoundRect(FRectSettingsMirror.X, FRectSettingsMirror.Y, FRectSettingsMirror.W,
      FRectSettingsMirror.H, 15, P_BROWSE_BG);
  FSurface.StrokeRoundRect(FRectSettingsMirror.X, FRectSettingsMirror.Y, FRectSettingsMirror.W,
    FRectSettingsMirror.H, 15, ZAlpha(C_CYAN, 120), 1);
  FSurface.FillCircle(FRectSettingsMirror.X + 14, FRectSettingsMirror.Y +
    FRectSettingsMirror.H / 2, 3, C_CYAN);
  FSurface.PushClipRect(FRectSettingsMirror.X + 22, FRectSettingsMirror.Y + 2,
    FRectSettingsMirror.W - 28, FRectSettingsMirror.H - 4);
  FSurface.Text('pip 镜像 · ' + PipMirrorDisplayName(GPipMirrorChoice),
    FRectSettingsMirror.X + 24, FRectSettingsMirror.Y + 7, 0, 12.5, C_TEXT, False);
  FSurface.ResetClip;

  for I := 0 to 6 do
  begin
    Field := FRectSettingsFields[I];
    IsFocused := FActiveEdit = 2 + I;
    FSurface.Text(SettingLabel(I), Field.X, Field.Y - 21, Field.W, 13, C_MUTED, IsFocused);
    if IsFocused then
      FSurface.FillRoundRect(Field.X, Field.Y, Field.W, Field.H, 9, P_FIELD_FOCUS_BG)
    else
      FSurface.FillRoundRect(Field.X, Field.Y, Field.W, Field.H, 9, P_FIELD_BG);
    FSurface.StrokeRoundRect(Field.X, Field.Y, Field.W, Field.H, 9,
      IfThenZ(IsFocused, P_FIELD_FOCUS_BORDER, P_FIELD_BORDER), IfThenF(IsFocused, 1.4, 1));

    Val := SettingDisplayValue(I);
    if Val = '' then
    begin
      Ph := SettingPlaceholder(I);
      FSurface.PushClipRect(Field.X + 6, Field.Y + 2, Field.W - 12, Field.H - 4);
      FSurface.Text(Ph, Field.X + 10, Field.Y + 8, Field.W - 20, 13, C_DIM, False, zaLeft, True);
      FSurface.ResetClip;
    end
    else
    begin
      FSurface.PushClipRect(Field.X + 6, Field.Y + 2, Field.W - 12, Field.H - 4);
      FSurface.Text(Val, Field.X + 10, Field.Y + 8, 0, 13.5, C_TEXT, False);
      if IsFocused then
      begin
        CaretX := Field.X + 10 + FSurface.TextWidth(Copy(Val, 1, FSearchCaret), 13.5, False);
        if (GetTickCount64 div 420) mod 2 = 0 then
          FSurface.FillRect(CaretX + 1, Field.Y + 8, 1.5, 18, C_CYAN);
      end;
      FSurface.ResetClip;
    end;

    { browse button }
    if FHoverId = 'setbrowse:' + IntToStr(I) then
      FSurface.FillRoundRect(FRectSettingsBrowse[I].X, FRectSettingsBrowse[I].Y, FRectSettingsBrowse[I].W, FRectSettingsBrowse[I].H, 9,
        P_BROWSE_HOVER)
    else
      FSurface.FillRoundRect(FRectSettingsBrowse[I].X, FRectSettingsBrowse[I].Y, FRectSettingsBrowse[I].W, FRectSettingsBrowse[I].H, 9,
        P_BROWSE_BG);
    FSurface.StrokeRoundRect(FRectSettingsBrowse[I].X, FRectSettingsBrowse[I].Y, FRectSettingsBrowse[I].W, FRectSettingsBrowse[I].H, 9,
      P_BROWSE_BORDER, 1);
    FSurface.Text('浏览', FRectSettingsBrowse[I].X, FRectSettingsBrowse[I].Y + 9, FRectSettingsBrowse[I].W, 13,
      C_TEXT, False, zaCenter);
  end;

  { environment diagnostics panel }
  EnvPanel := R(RX + 28, RY + 468, RW - 56, 112);
  FSurface.FillRoundRect(EnvPanel.X, EnvPanel.Y, EnvPanel.W, EnvPanel.H, 12, P_ENV_BG);
  FSurface.StrokeRoundRect(EnvPanel.X, EnvPanel.Y, EnvPanel.W, EnvPanel.H, 12,
    IfThenZ(FHoverId = 'setprepare', P_ENV_BORDER_HOVER, P_ENV_BORDER), 1);

  TextW := EnvPanel.W - 14 - FRectSettingsPrepare.W - 18;
  if TextW < 200 then
    TextW := 200;

  PyReady := (FSettingsEnvInfo.PythonExe <> '') and FileExists(FSettingsEnvInfo.PythonExe);
  if PyReady then
    PyText := 'Python · 已就绪（' + ExtractFileName(FSettingsEnvInfo.PythonExe) + '）'
  else
    PyText := 'Python · 未找到（可指定 python.exe 或安装 Python 3.9+）';

  CppOk := ((FSettingsEnvInfo.CMakeExe <> '') and
    ((FSettingsEnvInfo.VSGenerator <> '') or (FSettingsEnvInfo.GppExe <> '') or
     (FSettingsEnvInfo.ClangPpExe <> '') or
     ((FSettingsEnvInfo.ClExe <> '') and FileExists(FSettingsEnvInfo.ClExe)))) or
    ((FSettingsEnvInfo.MSBuildExe <> '') and FileExists(FSettingsEnvInfo.MSBuildExe));
  Parts := '';
  if FSettingsEnvInfo.VSGenerator <> '' then
    Parts := 'MSVC / Visual Studio'
  else if FSettingsEnvInfo.GppExe <> '' then
    Parts := 'MinGW g++'
  else if FSettingsEnvInfo.ClangPpExe <> '' then
    Parts := 'Clang';
  if Parts <> '' then
  begin
    if FSettingsEnvInfo.CMakeExe <> '' then
      Parts := Parts + ' · CMake'
    else
      Parts := Parts + '（缺少 CMake）';
  end
  else if FSettingsEnvInfo.MSBuildExe <> '' then
    Parts := 'MSBuild'
  else
    Parts := '未找到编译器或构建工具';
  CppText := 'C++ · ' + Parts;

  ModelReady := FileExists(ManagedModelscopeExe) or
    ((FSettingsEnvInfo.ModelscopeExe <> '') and FileExists(FSettingsEnvInfo.ModelscopeExe));
  if FileExists(ManagedModelscopeExe) then
    ModelText := 'ModelScope · 已就绪（Z-Studio 托管环境）'
  else if ModelReady then
    ModelText := 'ModelScope · 已就绪（系统 CLI）'
  else
    ModelText := 'ModelScope · 未安装，可一键准备';

  FSurface.PushClipRect(EnvPanel.X + 14, EnvPanel.Y + 8, TextW, 96);

  if PyReady then DotCol := C_GREEN else DotCol := C_RED;
  FSurface.FillCircle(EnvPanel.X + 22, EnvPanel.Y + 22, 3.2, DotCol);
  FSurface.Text(PyText, EnvPanel.X + 34, EnvPanel.Y + 14, 0, 12.5, C_BODY, False);

  if CppOk then DotCol := C_GREEN else DotCol := C_RED;
  FSurface.FillCircle(EnvPanel.X + 22, EnvPanel.Y + 54, 3.2, DotCol);
  FSurface.Text(CppText, EnvPanel.X + 34, EnvPanel.Y + 46, 0, 12.5, C_BODY, False);

  if ModelReady then DotCol := C_GREEN else DotCol := C_AMBER;
  FSurface.FillCircle(EnvPanel.X + 22, EnvPanel.Y + 86, 3.2, DotCol);
  FSurface.Text(ModelText, EnvPanel.X + 34, EnvPanel.Y + 78, 0, 12.5, C_BODY, False);

  FSurface.ResetClip;

  { prepare model env button }
  if FHoverId = 'setprepare' then
    FSurface.FillRoundRect(FRectSettingsPrepare.X, FRectSettingsPrepare.Y, FRectSettingsPrepare.W, FRectSettingsPrepare.H, 10,
      P_PREP_HOVER)
  else
    FSurface.FillRoundRect(FRectSettingsPrepare.X, FRectSettingsPrepare.Y, FRectSettingsPrepare.W, FRectSettingsPrepare.H, 10,
      P_PREP_BG);
  FSurface.StrokeRoundRect(FRectSettingsPrepare.X, FRectSettingsPrepare.Y, FRectSettingsPrepare.W, FRectSettingsPrepare.H, 10,
    P_PREP_BORDER, 1);
  FSurface.Text('准备模型环境', FRectSettingsPrepare.X, FRectSettingsPrepare.Y + 9, FRectSettingsPrepare.W, 13,
    C_TEXT, False, zaCenter);

  { footer buttons }
  if FHoverId = 'setcancel' then
    FSurface.FillRoundRect(FRectSettingsCancel.X, FRectSettingsCancel.Y, FRectSettingsCancel.W, FRectSettingsCancel.H, 10,
      P_SETCANCEL_HOVER)
  else
    FSurface.FillRoundRect(FRectSettingsCancel.X, FRectSettingsCancel.Y, FRectSettingsCancel.W, FRectSettingsCancel.H, 10,
      P_SETCANCEL_BG);
  FSurface.StrokeRoundRect(FRectSettingsCancel.X, FRectSettingsCancel.Y, FRectSettingsCancel.W, FRectSettingsCancel.H, 10,
    P_SETCANCEL_BORDER, 1);
  FSurface.Text('取消', FRectSettingsCancel.X, FRectSettingsCancel.Y + 9, FRectSettingsCancel.W, 14,
    C_MUTED, False, zaCenter);

  if FHoverId = 'setsave' then
    FSurface.FillRoundRectGradient(FRectSettingsSave.X, FRectSettingsSave.Y, FRectSettingsSave.W, FRectSettingsSave.H, 10,
      C_GRAD_A_HOVER, C_GRAD_B_HOVER, False)
  else
    FSurface.FillRoundRectGradient(FRectSettingsSave.X, FRectSettingsSave.Y, FRectSettingsSave.W, FRectSettingsSave.H, 10,
      C_GRAD_A, C_GRAD_B, False);
  FSurface.Text('保存设置', FRectSettingsSave.X, FRectSettingsSave.Y + 9, FRectSettingsSave.W, 14,
    C_ON_GRAD, True, zaCenter);
end;

procedure TZStudioMainForm.PaintWizard(W, H: Integer);
var
  I, Count, RowsVisible: Integer;
  RX, RY, RW, RH, LeftW: Single;
  Field, Br, InfoPanel, RepoPanel, Row: TZRectF;
  Labels: array[0..2] of string;
  Phs: array[0..2] of string;
  Val, Ph, Dir, Id: string;
  IsFocused, Selected, Hov, PmmakeOk, IsNewHint: Boolean;
  CaretX, RowY, ListTop: Single;
  DotCol, RowBg, RowBd: TZColor;
begin
  FSurface.FillRect(0, 0, W, H, P_OVERLAY);
  RX := FRectWizardCard.X;
  RY := FRectWizardCard.Y;
  RW := FRectWizardCard.W;
  RH := FRectWizardCard.H;
  FSurface.FillRoundRect(RX + 4, RY + 10, RW, RH, 20, P_SETTINGS_SHADOW);
  FSurface.FillRoundRectGradient(RX, RY, RW, RH, 20, P_SETTINGS_BG1, P_SETTINGS_BG2, True);
  FSurface.StrokeRoundRect(RX, RY, RW, RH, 20, P_SETTINGS_BORDER, 1.2);
  FSurface.FillRoundRectGradient(RX + 28, RY, 140, 4, 2, C_CYAN, C_VIOLET, False);

  { header }
  FSurface.FillRoundRect(RX + 28, RY + 20, 202, 24, 12, ZAlpha(C_CYAN, 26));
  FSurface.StrokeRoundRect(RX + 28, RY + 20, 202, 24, 12, ZAlpha(C_CYAN, 90), 1);
  FSurface.Text('PASCALMAKE 驱动 · 用户项目接入', RX + 28, RY + 25, 202, 12, C_CYAN, True, zaCenter);
  FSurface.Text('把开源仓库接进你的 Pascal 工程', RX + 28, RY + 50, RW - 56, 22, C_TEXT, True);
  FSurface.Text('选工程、选仓库，点一下接入：写入相对引用，生成工程文件，马上能用仓库代码',
    RX + 28, RY + 82, RW - 56, 13, C_MUTED);
  FSurface.Line(RX + 28, RY + 104, RX + RW - 28, RY + 104, P_DIVIDER, 1);

  LeftW := FRectWizardFields[0].W;
  Labels[0] := '工程名';
  Labels[1] := '工程目录（已有工程或新建目录）';
  Labels[2] := '开源仓库目录（已下载 / 已克隆）';
  Phs[0] := '例如 MyPascalApp';
  Phs[1] := '默认在用户目录新建，也可填写已有工程目录';
  Phs[2] := '点右侧仓库列表，或点「浏览」选择本地目录';

  for I := 0 to 2 do
  begin
    Field := FRectWizardFields[I];
    IsFocused := FActiveEdit = 20 + I;
    FSurface.Text(Labels[I], Field.X, Field.Y - 22, Field.W, 13,
      IfThenZ(IsFocused, C_CYAN, C_MUTED), IsFocused);
    if IsFocused then
      FSurface.FillRoundRect(Field.X, Field.Y, Field.W, Field.H, 10, P_FIELD_FOCUS_BG)
    else
      FSurface.FillRoundRect(Field.X, Field.Y, Field.W, Field.H, 10, P_FIELD_BG);
    FSurface.StrokeRoundRect(Field.X, Field.Y, Field.W, Field.H, 10,
      IfThenZ(IsFocused, P_FIELD_FOCUS_BORDER, P_FIELD_BORDER), IfThenF(IsFocused, 1.4, 1));

    case I of
      0: Val := FWizardName;
      1: Val := FWizardProjectDir;
    else
      Val := FWizardRepoDir;
    end;
    FSurface.PushClipRect(Field.X + 6, Field.Y + 2, Field.W - 12, Field.H - 4);
    if Val = '' then
      FSurface.Text(Phs[I], Field.X + 12, Field.Y + 9, Field.W - 24, 13, C_DIM, False, zaLeft, True)
    else
    begin
      FSurface.Text(Val, Field.X + 12, Field.Y + 9, 0, 13.5, C_TEXT, False);
      if IsFocused then
      begin
        CaretX := Field.X + 12 + FSurface.TextWidth(Copy(Val, 1, FSearchCaret), 13.5, False);
        if (GetTickCount64 div 420) mod 2 = 0 then
          FSurface.FillRect(CaretX + 1, Field.Y + 8, 1.5, 20, C_CYAN);
      end;
    end;
    FSurface.ResetClip;

    if I >= 1 then
    begin
      Br := FRectWizardBrowse[I];
      if FHoverId = 'wizbrowse:' + IntToStr(I) then
        FSurface.FillRoundRect(Br.X, Br.Y, Br.W, Br.H, 10, P_BROWSE_HOVER)
      else
        FSurface.FillRoundRect(Br.X, Br.Y, Br.W, Br.H, 10, P_BROWSE_BG);
      FSurface.StrokeRoundRect(Br.X, Br.Y, Br.W, Br.H, 10, P_BROWSE_BORDER, 1);
      FSurface.Text('浏览', Br.X, Br.Y + 9, Br.W, 13, C_TEXT, False, zaCenter);
    end;
  end;

  { live explanation panel }
  InfoPanel := R(RX + 28, RY + 340, LeftW, 138);
  FSurface.FillRoundRect(InfoPanel.X, InfoPanel.Y, InfoPanel.W, InfoPanel.H, 12, P_ENV_BG);
  FSurface.StrokeRoundRect(InfoPanel.X, InfoPanel.Y, InfoPanel.W, InfoPanel.H, 12, P_ENV_BORDER, 1);
  FSurface.Text('一键接入会发生什么', InfoPanel.X + 16, InfoPanel.Y + 12, InfoPanel.W - 32, 12.5, C_MUTED, True);
  FSurface.Text('① ' + WizardProjectHint, InfoPanel.X + 16, InfoPanel.Y + 38, InfoPanel.W - 32,
    12.5, C_BODY, False, zaLeft, True);
  FSurface.Text('② 自动扫描仓库 Pascal 单元，写入相对 unitpath 引用', InfoPanel.X + 16, InfoPanel.Y + 68,
    InfoPanel.W - 32, 12.5, C_BODY, False, zaLeft, True);
  FSurface.Text('③ 调用 pmmake 生成 / 刷新 .lpi · .dproj，并校验引用结果', InfoPanel.X + 16,
    InfoPanel.Y + 98, InfoPanel.W - 32, 12.5, C_BODY, False, zaLeft, True);

  { local downloaded repositories panel }
  RepoPanel := FRectWizardRepoPanel;
  FSurface.FillRoundRect(RepoPanel.X, RepoPanel.Y, RepoPanel.W, RepoPanel.H, 14, P_ENV_BG);
  FSurface.StrokeRoundRect(RepoPanel.X, RepoPanel.Y, RepoPanel.W, RepoPanel.H, 14, P_ENV_BORDER, 1);
  Count := FWizardRepoIds.Count;
  FSurface.Text('本机已下载仓库', RepoPanel.X + 14, RepoPanel.Y + 12, RepoPanel.W - 70, 15, C_TEXT, True);
  FSurface.FillRoundRect(RepoPanel.X + RepoPanel.W - 52, RepoPanel.Y + 14, 38, 22, 11, ZAlpha(C_BLUE, 30));
  FSurface.Text(IntToStr(Count), RepoPanel.X + RepoPanel.W - 52, RepoPanel.Y + 18, 38, 12,
    C_BLUE, True, zaCenter);
  FSurface.Text('点选一个，自动填入仓库目录', RepoPanel.X + 14, RepoPanel.Y + 34, RepoPanel.W - 28,
    12, C_DIM, False, zaLeft, True);
  FSurface.Line(RepoPanel.X + 12, RepoPanel.Y + 54, RepoPanel.X + RepoPanel.W - 12,
    RepoPanel.Y + 54, P_DIVIDER_SOFT, 1);

  ListTop := RepoPanel.Y + 60;
  RowsVisible := 5;
  if Count = 0 then
  begin
    FSurface.FillRoundRect(RepoPanel.X + 14, RepoPanel.Y + 82, 46, 46, 13, ZAlpha(C_BLUE, 26));
    FSurface.StrokeRoundRect(RepoPanel.X + 14, RepoPanel.Y + 82, 46, 46, 13, ZAlpha(C_BLUE, 80), 1);
    FSurface.Text('仓', RepoPanel.X + 14, RepoPanel.Y + 94, 46, 18, C_BLUE, True, zaCenter);
    FSurface.Text('还没有已下载仓库', RepoPanel.X + 14, RepoPanel.Y + 140, RepoPanel.W - 28,
      13.5, C_BODY, True, zaLeft, True);
    FSurface.Text('在「仓库」页一键下载，或直接点左侧「浏览」选择任意本地仓库 / Git 克隆目录。',
      RepoPanel.X + 14, RepoPanel.Y + 166, RepoPanel.W - 28, 12.5, C_MUTED, False, zaLeft, True);
  end
  else
  begin
    for I := 0 to Count - 1 do
    begin
      if I >= RowsVisible then
        Break;
      Id := FWizardRepoIds[I];
      Dir := NormalizeDirInput(RepoPathFor(Id));
      Selected := (Dir <> '') and (LowerCase(Dir) = LowerCase(NormalizeDirInput(FWizardRepoDir)));
      Hov := FHoverId = 'wizrepo:' + IntToStr(I);
      Row := R(RepoPanel.X + 10, ListTop + I * 44, RepoPanel.W - 20, 40);
      if Selected then
      begin
        RowBg := P_SEL_BG_A;
        RowBd := P_SEL_BORDER;
      end
      else if Hov then
      begin
        RowBg := C_ROW_HOVER;
        RowBd := P_CHIP_BORDER;
      end
      else
      begin
        RowBg := C_ROW;
        RowBd := P_DIVIDER;
      end;
      FSurface.FillRoundRect(Row.X, Row.Y, Row.W, Row.H, 10, RowBg);
      FSurface.StrokeRoundRect(Row.X, Row.Y, Row.W, Row.H, 10, RowBd, 1);
      FSurface.FillRoundRect(Row.X + 8, Row.Y + 8, 28, 24, 7, ZAlpha(C_BLUE, IfThenZ(Selected, 80, 34)));
      FSurface.Text('仓', Row.X + 8, Row.Y + 12, 28, 11.5, C_BLUE, True, zaCenter);
      FSurface.Text(FWizardRepoTitles[I], Row.X + 44, Row.Y + 5, Row.W - 76, 13,
        IfThenZ(Selected, C_TEXT, C_BODY), Selected, zaLeft, True);
      FSurface.Text(Id + ' · 本地已就绪', Row.X + 44, Row.Y + 22, Row.W - 76, 11.5,
        C_MUTED, False, zaLeft, True);
      if Selected then
      begin
        FSurface.FillCircle(Row.X + Row.W - 18, Row.Y + 20, 7, ZAlpha(C_CYAN, 40));
        FSurface.StrokeCircle(Row.X + Row.W - 18, Row.Y + 20, 7, C_CYAN, 1.4);
        FSurface.Line(Row.X + Row.W - 22, Row.Y + 20, Row.X + Row.W - 19, Row.Y + 23, C_CYAN, 1.8);
        FSurface.Line(Row.X + Row.W - 19, Row.Y + 23, Row.X + Row.W - 14, Row.Y + 17, C_CYAN, 1.8);
      end;
    end;
    if Count > RowsVisible then
      FSurface.Text(Format('还有 %d 个 · 可点左侧「浏览」手动选择任意仓库目录', [Count - RowsVisible]),
        RepoPanel.X + 14, RepoPanel.Y + 290, RepoPanel.W - 28, 11.5, C_DIM, False, zaLeft, True)
    else
      FSurface.Text('仓库已就绪 · 选中后会按相对路径写入 pmmake.pms',
        RepoPanel.X + 14, RepoPanel.Y + 290, RepoPanel.W - 28, 11.5, C_DIM, False, zaLeft, True);
  end;

  { footer }
  FSurface.Text('安全提示：已有 pmmake.pms 会先备份为 pmmake.pms.zstudio.bak；失败时自动恢复原配置。',
    RX + 28, RY + RH - 88, RW - 28 - 28 - 260, 12, C_DIM, False, zaLeft, True);
  PmmakeOk := WizardPmmakeReady;
  if PmmakeOk then
    DotCol := C_GREEN
  else
    DotCol := C_AMBER;
  FSurface.FillCircle(RX + 34, RY + RH - 37, 4, DotCol);
  if PmmakeOk then
    FSurface.Text('pmmake 已就绪 · 一键接入后立即可用', RX + 46, RY + RH - 44, 280, 12.5, C_GREEN, False, zaLeft, True)
  else
    FSurface.Text('未找到 pmmake · 请到设置里指定 pmmake.exe', RX + 46, RY + RH - 44, 300, 12.5, C_AMBER, False, zaLeft, True);

  if FHoverId = 'wizcancel' then
    FSurface.FillRoundRect(FRectWizardCancel.X, FRectWizardCancel.Y, FRectWizardCancel.W, FRectWizardCancel.H, 10,
      P_SETCANCEL_HOVER)
  else
    FSurface.FillRoundRect(FRectWizardCancel.X, FRectWizardCancel.Y, FRectWizardCancel.W, FRectWizardCancel.H, 10,
      P_SETCANCEL_BG);
  FSurface.StrokeRoundRect(FRectWizardCancel.X, FRectWizardCancel.Y, FRectWizardCancel.W, FRectWizardCancel.H, 10,
    P_SETCANCEL_BORDER, 1);
  FSurface.Text('取消', FRectWizardCancel.X, FRectWizardCancel.Y + 9, FRectWizardCancel.W, 14,
    C_MUTED, False, zaCenter);

  if FHoverId = 'wizgo' then
    FSurface.FillRoundRectGradient(FRectWizardGo.X, FRectWizardGo.Y, FRectWizardGo.W, FRectWizardGo.H, 12,
      C_GRAD_A_HOVER, C_GRAD_B_HOVER, False)
  else
    FSurface.FillRoundRectGradient(FRectWizardGo.X, FRectWizardGo.Y, FRectWizardGo.W, FRectWizardGo.H, 12,
      C_GRAD_A, C_GRAD_B, False);
  FSurface.Text('一键接入  →', FRectWizardGo.X, FRectWizardGo.Y + 10, FRectWizardGo.W, 15,
    C_ON_GRAD, True, zaCenter);
end;

procedure TZStudioMainForm.PaintResult(W, H: Integer);
var
  RX, RY, RW, RH, Y, RowY, BoxW: Single;
  I: Integer;
  Labels, Values: array[0..4] of string;
  KindText, UsesStr: string;
begin
  FSurface.FillRect(0, 0, W, H, P_OVERLAY);
  RX := FRectResultCard.X;
  RY := FRectResultCard.Y;
  RW := FRectResultCard.W;
  RH := FRectResultCard.H;
  FSurface.FillRoundRect(RX + 4, RY + 10, RW, RH, 20, P_SETTINGS_SHADOW);
  FSurface.FillRoundRectGradient(RX, RY, RW, RH, 20, P_SETTINGS_BG1, P_SETTINGS_BG2, True);
  FSurface.StrokeRoundRect(RX, RY, RW, RH, 20, P_SETTINGS_BORDER, 1.2);
  FSurface.FillRoundRectGradient(RX + 28, RY, 160, 4, 2, C_GREEN, C_CYAN, False);

  { success badge }
  FSurface.FillCircle(RX + 58, RY + 60, 26, ZAlpha(C_GREEN, 34));
  FSurface.StrokeCircle(RX + 58, RY + 60, 26, C_GREEN, 1.8);
  FSurface.Line(RX + 46, RY + 60, RX + 55, RY + 69, C_GREEN, 3);
  FSurface.Line(RX + 55, RY + 69, RX + 71, RY + 50, C_GREEN, 3);
  FSurface.Text('已接入，现在可以用仓库代码了', RX + 100, RY + 26, RW - 220, 24, C_TEXT, True);
  FSurface.Text('PascalMake 已写入引用、生成工程文件并完成校验 · 移动路径后可重跑本向导自动刷新',
    RX + 100, RY + 64, RW - 132, 13, C_MUTED, False, zaLeft, True);
  FSurface.FillRoundRect(RX + RW - 28 - 96, RY + 28, 96, 28, 14, ZAlpha(C_GREEN, 32));
  FSurface.StrokeRoundRect(RX + RW - 28 - 96, RY + 28, 96, 28, 14, ZAlpha(C_GREEN, 120), 1);
  FSurface.Text('接入成功', RX + RW - 28 - 96, RY + 34, 96, 12.5, C_GREEN, True, zaCenter);
  FSurface.Line(RX + 28, RY + 106, RX + RW - 28, RY + 106, P_DIVIDER, 1);

  if FLastIntegration.ProjectKind = 'created' then
    KindText := '新建工程'
  else if FLastIntegration.ProjectKind = 'existing-generated-pms' then
    KindText := '已有工程 · 自动生成 pmmake.pms'
  else
    KindText := '现有工程 · 保留原配置并追加引用';

  Labels[0] := '工程';
  Values[0] := FLastIntegration.ProjectName + '  ·  ' + KindText;
  Labels[1] := '工程目录';
  Values[1] := FLastIntegration.ProjectDir;
  Labels[2] := '引用仓库';
  Values[2] := FLastIntegration.RepoName + '  ·  ' + FLastIntegration.RepoDir;
  Labels[3] := '引用路径';
  Values[3] := IntToStr(FLastIntegration.UnitDirCount) + ' 个单元目录  ·  ' + FLastIntegration.UnitPaths;
  Labels[4] := '生成文件';
  Values[4] := FLastIntegration.GeneratedFiles;
  if Trim(Values[4]) = '' then
    Values[4] := 'pmmake.pms（工程文件已就绪）';

  Y := RY + 122;
  for I := 0 to 4 do
  begin
    RowY := Y + I * 47;
    FSurface.Text(Labels[I], RX + 30, RowY + 2, 86, 12, C_DIM, False);
    FSurface.Text(Values[I], RX + 122, RowY, RW - 154, 13.5, C_TEXT, False, zaLeft, True);
    if I < 4 then
      FSurface.Line(RX + 30, RowY + 36, RX + RW - 30, RowY + 36, P_DIVIDER_SOFT, 1);
  end;

  { uses snippet box }
  Y := RY + 122 + 5 * 47 + 2;
  FSurface.Text('uses 示例（粘贴到你的 .lpr / 单元即可调用仓库代码）', RX + 30, Y, RW - 60, 12, C_MUTED, True);
  BoxW := RW - 60;
  FSurface.FillRoundRect(RX + 30, Y + 22, BoxW, 48, 11, P_FIELD_BG);
  FSurface.StrokeRoundRect(RX + 30, Y + 22, BoxW, 48, 11, ZAlpha(C_CYAN, 120), 1.2);
  FSurface.PushClipRect(RX + 44, Y + 26, BoxW - 28, 40);
  UsesStr := Trim(FLastIntegration.SampleUses);
  if UsesStr = '' then
    UsesStr := '// 当前仓库未发现可直接演示的单元，参考 pmmake.pms 中的 unitpath';
  FSurface.Text(UsesStr, RX + 46, Y + 35, 0, 14.5, C_CYAN, True);
  FSurface.ResetClip;
  FSurface.Text('以后移动了工程或仓库目录？再点「项目接入」选一次新路径，会自动清理旧引用并刷新，不用手工改 pmmake.pms。',
    RX + 30, Y + 80, RW - 60, 12, C_DIM, False, zaLeft, True);

  { action buttons }
  if FHoverId = 'res:open' then
    FSurface.FillRoundRect(FRectResultOpen.X, FRectResultOpen.Y, FRectResultOpen.W, FRectResultOpen.H, 10, P_PREP_HOVER)
  else
    FSurface.FillRoundRect(FRectResultOpen.X, FRectResultOpen.Y, FRectResultOpen.W, FRectResultOpen.H, 10, P_PREP_BG);
  FSurface.StrokeRoundRect(FRectResultOpen.X, FRectResultOpen.Y, FRectResultOpen.W, FRectResultOpen.H, 10, P_PREP_BORDER, 1);
  FSurface.Text('打开工程目录', FRectResultOpen.X, FRectResultOpen.Y + 10, FRectResultOpen.W, 13.5, C_TEXT, False, zaCenter);

  if FHoverId = 'res:copy' then
    FSurface.FillRoundRect(FRectResultCopy.X, FRectResultCopy.Y, FRectResultCopy.W, FRectResultCopy.H, 10, P_BROWSE_HOVER)
  else
    FSurface.FillRoundRect(FRectResultCopy.X, FRectResultCopy.Y, FRectResultCopy.W, FRectResultCopy.H, 10, P_BROWSE_BG);
  FSurface.StrokeRoundRect(FRectResultCopy.X, FRectResultCopy.Y, FRectResultCopy.W, FRectResultCopy.H, 10, P_BROWSE_BORDER, 1);
  FSurface.Text('复制 uses 示例', FRectResultCopy.X, FRectResultCopy.Y + 10, FRectResultCopy.W, 13.5, C_TEXT, False, zaCenter);

  if FHoverId = 'res:again' then
    FSurface.FillRoundRect(FRectResultAgain.X, FRectResultAgain.Y, FRectResultAgain.W, FRectResultAgain.H, 10, P_SETCANCEL_HOVER)
  else
    FSurface.FillRoundRect(FRectResultAgain.X, FRectResultAgain.Y, FRectResultAgain.W, FRectResultAgain.H, 10, P_SETCANCEL_BG);
  FSurface.StrokeRoundRect(FRectResultAgain.X, FRectResultAgain.Y, FRectResultAgain.W, FRectResultAgain.H, 10, P_SETCANCEL_BORDER, 1);
  FSurface.Text('再接入一个仓库', FRectResultAgain.X, FRectResultAgain.Y + 10, FRectResultAgain.W, 13.5, C_TEXT, False, zaCenter);

  if FHoverId = 'res:done' then
    FSurface.FillRoundRectGradient(FRectResultDone.X, FRectResultDone.Y, FRectResultDone.W, FRectResultDone.H, 10,
      C_GRAD_A_HOVER, C_GRAD_B_HOVER, False)
  else
    FSurface.FillRoundRectGradient(FRectResultDone.X, FRectResultDone.Y, FRectResultDone.W, FRectResultDone.H, 10,
      C_GRAD_A, C_GRAD_B, False);
  FSurface.Text('完成', FRectResultDone.X, FRectResultDone.Y + 10, FRectResultDone.W, 14, C_ON_GRAD, True, zaCenter);
end;

procedure TZStudioMainForm.PaintToast(W, H: Integer);
var
  TW, TH, X, Y: Single;
  Col: TZColor;
  Prefix: string;
begin
  if (FToastText = '') or (FToastUntil <= GetTickCount64) then
    Exit;
  TW := FSurface.TextWidth(FToastText, 13, False) + 58;
  if TW < 180 then
    TW := 180;
  if TW > W - 48 then
    TW := W - 48;
  TH := 38;
  X := W - 20 - TW;
  if FBusy then
    Y := H - 30 - 116 - TH
  else
    Y := H - 30 - TH - 12;
  if FToastKind = 1 then
    Col := C_GREEN
  else if FToastKind = 2 then
    Col := C_RED
  else
    Col := C_CYAN;
  FSurface.FillRoundRect(X + 2, Y + 4, TW, TH, 12, P_TOAST_SHADOW);
  FSurface.FillRoundRectGradient(X, Y, TW, TH, 12, P_TOAST_BG1, P_TOAST_BG2, False);
  FSurface.StrokeRoundRect(X, Y, TW, TH, 12, ZAlpha(Col, 110), 1);
  FSurface.FillCircle(X + 18, Y + TH / 2, 4.5, Col);
  if FToastKind = 1 then
    Prefix := ''
  else if FToastKind = 2 then
    Prefix := ''
  else
    Prefix := '';
  FSurface.Text(Prefix + FToastText, X + 32, Y + 10, TW - 44, 13, C_TEXT, False, zaLeft, True);
end;

{ ---------------------------------------------------------------------------
  Smoke test + screenshot helpers (unchanged contract with CLI --smoke)
  --------------------------------------------------------------------------- }

function TZStudioMainForm.CaptureWindowToFile(AHandle: HWND; const FileName: string): Boolean;
var
  R: TRect;
  P: TPoint;
  W, H: Integer;
  Bmp: Graphics.TBitmap;
  Png: TPortableNetworkGraphic;
  DC: HDC;
begin
  Result := False;
  if AHandle = 0 then
    Exit;
  Windows.SetWindowPos(AHandle, HWND_TOPMOST, 0, 0, 0, 0,
    SWP_NOMOVE or SWP_NOSIZE or SWP_SHOWWINDOW);
  Windows.SetForegroundWindow(AHandle);
  Sleep(150);
  Application.ProcessMessages;
  if not Windows.GetClientRect(AHandle, R) then
    Exit;
  W := R.Right - R.Left;
  H := R.Bottom - R.Top;
  if (W <= 0) or (H <= 0) then
    Exit;
  P.X := 0;
  P.Y := 0;
  if not Windows.ClientToScreen(AHandle, P) then
    Exit;
  ForceDirectories(ExtractFileDir(FileName));
  Bmp := Graphics.TBitmap.Create;
  try
    Bmp.SetSize(W, H);
    Bmp.Canvas.Brush.Color := clBlack;
    Bmp.Canvas.FillRect(0, 0, W, H);
    DC := GetDC(0);
    try
      BitBlt(Bmp.Canvas.Handle, 0, 0, W, H, DC, P.X, P.Y, SRCCOPY);
    finally
      ReleaseDC(0, DC);
    end;
    Png := TPortableNetworkGraphic.Create;
    try
      Png.Assign(Bmp);
      Png.SaveToFile(FileName);
    finally
      Png.Free;
    end;
    Result := FileExists(FileName);
  except
    Result := False;
  end;
  Bmp.Free;
  Windows.SetWindowPos(AHandle, HWND_NOTOPMOST, 0, 0, 0, 0,
    SWP_NOMOVE or SWP_NOSIZE or SWP_SHOWWINDOW);
end;

procedure TZStudioMainForm.StartSmoke;
begin
  FSmokeShotDir := GOptions.ShotDir;
  FSmokeOutFile := GOptions.OutFile;
  if FSmokeShotDir <> '' then
    ForceDirectories(FSmokeShotDir);
  FSmokeStep := 0;
  tmrAuto.Interval := 750;
  tmrAuto.Enabled := True;
end;

procedure TZStudioMainForm.SettleUI;
begin
  Invalidate;
  Repaint;
  Update;
  Application.ProcessMessages;
  Sleep(180);
  Application.ProcessMessages;
  Update;
end;

procedure TZStudioMainForm.DoAutoTimer(Sender: TObject);
var
  Found: Boolean;
  ShotDir: string;
  I: Integer;
  SmokeBase, SmokeRepoDir, SmokeProjDir, SmokePms: string;
  SmokeSaved: TZUserProject;
  SmokeDbOk, SmokeFilesOk: Boolean;
begin
  if FSmokeInTick then
    Exit;
  FSmokeInTick := True;
  try
    ShotDir := IncludeTrailingPathDelimiter(FSmokeShotDir);
    if FSmokeStep = 0 then
    begin
      FSmokeDefaultVisible := FResults.Count;
      if FResults.Count <= 0 then
        FSmokeErrors.Add('default list is empty');
      FActiveEdit := 0;
      SettleUI;
      if (FSmokeShotDir <> '') and not CaptureWindowToFile(Handle, ShotDir + 'zstudio_main.png') then
        FSmokeErrors.Add('main screenshot failed');
      FSmokeStep := 1;
    end
    else if FSmokeStep = 1 then
    begin
      FLoading := True;
      try
        FSearchText := '语音';
        FSearchCaret := Length(FSearchText);
        FKindIndex := 1;
        RebuildCategories('demo');
      finally
        FLoading := False;
      end;
      FActiveEdit := 1;
      ApplySearch;
      FSmokeSearchTotal := FTotal;
      FSmokeSearchVisible := FResults.Count;
      if FTotal <= 0 then
        FSmokeErrors.Add('voice search returned zero');
      FActiveEdit := 0;
      SettleUI;
      if (FSmokeShotDir <> '') and not CaptureWindowToFile(Handle, ShotDir + 'zstudio_filtered.png') then
        FSmokeErrors.Add('filtered screenshot failed');
      FSmokeStep := 2;
    end
    else if FSmokeStep = 2 then
    begin
      FLoading := True;
      try
        FSearchText := '';
        FSearchCaret := 0;
        FKindIndex := 0;
        RebuildCategories('');
      finally
        FLoading := False;
      end;
      ApplySearch;
      SelectByKindId('demo', 'tts-studio', Found);
      if not Found then
        SelectByKindId('demo', 'chart-overview', Found);
      if Found then
      begin
        ShowSelected;
        EnsureSelectedVisible;
        FSmokeDetailOpened := (FSelected <> nil) and (FSelected.Kind = 'demo') and (Length(FDetailText) > 50);
        FSmokeRunHintOk := (FSelected <> nil) and (FSelected.Kind = 'demo') and
          (FPrimaryCaption = '一键运行') and (FPrimaryHint <> '') and
          ((FPrimaryHintKind = 1) or (FPrimaryHintKind = 2));
        if not FSmokeRunHintOk then
          FSmokeErrors.Add('demo run hint missing');
        FSmokeBundleHintOk := (FSelected <> nil) and (FSelected.Kind = 'demo') and
          (FSelectedModelId <> '') and (Pos('配套模型', FDetailText) > 0) and (Pos('模型状态', FDetailText) > 0);
        if not FSmokeBundleHintOk then
          FSmokeErrors.Add('bundle model hint missing');
        ToggleDownloadSource;
        FSmokeSourceToggled := (FDownloadSource = 'gitee') and (FRectSource.W > 0);
        if not FSmokeSourceToggled then
          FSmokeErrors.Add('download source toggle failed');
        ToggleDownloadSource;
        if FDownloadSource <> 'github' then
          FSmokeErrors.Add('download source did not restore');
      end
      else
        FSmokeErrors.Add('curated demo not found in default list');
      SettleUI;
      if (FSmokeShotDir <> '') and not CaptureWindowToFile(Handle, ShotDir + 'zstudio_detail.png') then
        FSmokeErrors.Add('detail screenshot failed');
      FSmokeStep := 3;
    end
    else if FSmokeStep = 3 then
    begin
      FLoading := True;
      try
        FSearchText := '';
        FKindIndex := 3;
        RebuildCategories('model');
      finally
        FLoading := False;
      end;
      ApplySearch;
      if FResults.Count > 0 then
      begin
        FSelectedIndex := 0;
        ShowSelected;
      end;
      FSmokeModelOpened := (FSelected <> nil) and (FSelected.Kind = 'model') and (Length(FDetailText) > 30);
      if not FSmokeModelOpened then
        FSmokeErrors.Add('model detail not opened');
      SettleUI;
      if (FSmokeShotDir <> '') and not CaptureWindowToFile(Handle, ShotDir + 'zstudio_models.png') then
        FSmokeErrors.Add('models screenshot failed');
      FSmokeStep := 4;
    end
    else if FSmokeStep = 4 then
    begin
      FLoading := True;
      try
        FSearchText := '';
        FKindIndex := 4;
        RebuildCategories('knowledge');
      finally
        FLoading := False;
      end;
      ApplySearch;
      FSmokeKnowledgeOpened := False;
      SelectByKindId('knowledge', 'database-runtime', Found);
      if Found then
      begin
        ShowSelected;
        FSmokeKnowledgeOpened := (FSelected <> nil) and (FSelected.Kind = 'knowledge') and (Length(FSelected.Body) > 50);
      end
      else if FResults.Count > 0 then
      begin
        FSelectedIndex := 0;
        ShowSelected;
        FSmokeKnowledgeOpened := (FSelected <> nil) and (FSelected.Kind = 'knowledge') and (Length(FSelected.Body) > 50);
      end;
      if not FSmokeKnowledgeOpened then
        FSmokeErrors.Add('knowledge detail not opened');
      SettleUI;
      if (FSmokeShotDir <> '') and not CaptureWindowToFile(Handle, ShotDir + 'zstudio_knowledge.png') then
        FSmokeErrors.Add('knowledge screenshot failed');
      FSmokeStep := 5;
    end
    else if FSmokeStep = 5 then
    begin
      FLoading := True;
      try
        FSearchText := '';
        FKindIndex := 5;
        RebuildCategories('project');
      finally
        FLoading := False;
      end;
      ApplySearch;
      FSmokeProjectOpened := False;
      SelectByKindId('project', 'zstudio-desktop', Found);
      if not Found then
      begin
        Found := FResults.Count > 0;
        if Found then
          FSelectedIndex := 0;
      end;
      if Found then
      begin
        ShowSelected;
        FSmokeProjectOpened := (FSelected <> nil) and (FSelected.Kind = 'project') and
          (Length(FDetailText) > 30) and (Pos('Stars', FDetailText) > 0) and
          (Pos('站点项目页', FDetailText) > 0);
      end;
      if not FSmokeProjectOpened then
        FSmokeErrors.Add('site project detail not opened');
      SettleUI;
      if (FSmokeShotDir <> '') and not CaptureWindowToFile(Handle, ShotDir + 'zstudio_site.png') then
        FSmokeErrors.Add('site screenshot failed');
      FSmokeStep := 6;
    end
    else if FSmokeStep = 6 then
    begin
      FLoading := True;
      try
        FSearchText := '';
        FKindIndex := 6;
        RebuildCategories('update');
      finally
        FLoading := False;
      end;
      ApplySearch;
      FSmokeUpdateOpened := False;
      if FResults.Count > 0 then
      begin
        FSelectedIndex := 0;
        ShowSelected;
        FSmokeUpdateOpened := (FSelected <> nil) and (FSelected.Kind = 'update') and
          (Length(FDetailText) > 30) and (Pos('日期：', FDetailText) > 0) and
          (Pos('链接：', FDetailText) > 0);
      end;
      if not FSmokeUpdateOpened then
        FSmokeErrors.Add('site update detail not opened');
      FSmokeStep := 7;
    end
    else if FSmokeStep = 7 then
    begin
      OpenSettings;
      FActiveEdit := 0;
      FSmokeSettingsOpened := FSettingIndex >= 0;
      if not FSmokeSettingsOpened then
        FSmokeErrors.Add('settings overlay did not open');
      SettleUI;
      if (FSmokeShotDir <> '') and not CaptureWindowToFile(Handle, ShotDir + 'zstudio_settings.png') then
        FSmokeErrors.Add('settings screenshot failed');
      CloseSettings;
      FSmokeStep := 8;
    end
    else if FSmokeStep = 8 then
    begin
      FLoading := True;
      try
        FSearchText := '';
        FSearchCaret := 0;
        FKindIndex := 0;
        RebuildCategories('');
      finally
        FLoading := False;
      end;
      ApplySearch;
      SelectByKindId('demo', 'chart-overview', Found);
      if not Found then
        SelectByKindId('demo', 'tts-studio', Found);
      if Found then
      begin
        ShowSelected;
        EnsureSelectedVisible;
      end;
      if (FSelected <> nil) and (FSelected.Kind = 'demo') and SameText(FSelected.Id, 'chart-overview') then
      begin
        if (Length(FDlChannels) <> 3) or (Pos('一键下载通道', FDetailText) <= 0) then
          FSmokeErrors.Add('three-channel download strip missing for Z-Chart');
      end;
      SetThemeLight(True, False);
      FSmokeThemeToggled := GThemeLight;
      if not FSmokeThemeToggled then
        FSmokeErrors.Add('light theme not applied');
      SettleUI;
      if (FSmokeShotDir <> '') and not CaptureWindowToFile(Handle, ShotDir + 'zstudio_light.png') then
        FSmokeErrors.Add('light screenshot failed');
      FSmokeStep := 9;
    end
    else if FSmokeStep = 9 then
    begin
      OpenSettings;
      FActiveEdit := 0;
      SettleUI;
      if (FSmokeShotDir <> '') and not CaptureWindowToFile(Handle, ShotDir + 'zstudio_settings_light.png') then
        FSmokeErrors.Add('light settings screenshot failed');
      CloseSettings;
      FSmokeStep := 10;
    end
    else if FSmokeStep = 10 then
    begin
      DoShare(False, True);
      FSmokeShareOk := FLastShareOk and (FLastShareFile <> '') and FileExists(FLastShareFile) and
        (Pos(ZSTUDIO_DOWNLOAD_URL, FLastShareMessage) > 0) and
        (FLastSharePage <> '');
      FSmokeShareRemote := FLastShareRemote;
      FSmokeShareError := FLastShareError;
      if not FSmokeShareOk then
        FSmokeErrors.Add('one-click share failed');
      FSmokeStep := 11;
    end
    else if FSmokeStep = 11 then
    begin
      { UI preview of the real multi-stage task card (sample state, no network job) }
      FBusy := True;
      FTaskKind := 'demo-run';
      FTaskTitle := '准备体验 · TTS-LF Voice Studio';
      FTaskStageCode := 10;
      FTaskStage := '下载模型';
      FTaskDetail := 'ModelScope 开始下载：PassByYou888/tts-lf-qwen3-tts-12hz-0.6b-customvoice';
      FTaskPercent := 63;
      FTaskRatePct := 4.2;
      FTaskStartTick := GetTickCount64 - 48000;
      FTaskLastPercent := 60;
      FTaskLastRateTick := GetTickCount64;
      UpdateLayout;
      UpdateButtons;
      SettleUI;
      if (FSmokeShotDir <> '') and not CaptureWindowToFile(Handle, ShotDir + 'zstudio_task.png') then
        FSmokeErrors.Add('task pipeline screenshot failed');
      FBusy := False;
      FTaskKind := '';
      FTaskStage := '';
      FTaskDetail := '';
      FTaskPercent := 0;
      FTaskRatePct := 0;
      UpdateLayout;
      UpdateButtons;
      SettleUI;
      FSmokeStep := 12;
    end
    else if FSmokeStep = 12 then
    begin
      { prepare a real local repo + user project, then show the integration wizard }
      SetThemeLight(False, False);
      SmokeBase := IncludeTrailingPathDelimiter(GetTempDir) + 'zstudio_smoke_' +
        FormatDateTime('yyyymmdd_hhnnss', Now);
      SmokeRepoDir := IncludeTrailingPathDelimiter(SmokeBase) + 'SmokeRepo';
      SmokeProjDir := IncludeTrailingPathDelimiter(SmokeBase) + 'SmokeApp';
      ForceDirectories(IncludeTrailingPathDelimiter(SmokeRepoDir) + 'src');
      WriteRawTextFile(IncludeTrailingPathDelimiter(SmokeRepoDir) + 'src' + PathDelim + 'SmokeMath.pas',
        'unit SmokeMath;' + #13#10 + '{$mode objfpc}{$H+}' + #13#10 + 'interface' + #13#10 +
        'function SmokeAdd(A, B: Integer): Integer;' + #13#10 + 'implementation' + #13#10 +
        'function SmokeAdd(A, B: Integer): Integer;' + #13#10 + 'begin' + #13#10 +
        '  Result := A + B;' + #13#10 + 'end;' + #13#10 + 'end.' + #13#10);
      WriteRawTextFile(IncludeTrailingPathDelimiter(SmokeRepoDir) + 'src' + PathDelim + 'SmokeText.pas',
        'unit SmokeText;' + #13#10 + '{$mode objfpc}{$H+}' + #13#10 + 'interface' + #13#10 +
        'function SmokeHello: string;' + #13#10 + 'implementation' + #13#10 +
        'function SmokeHello: string;' + #13#10 + 'begin' + #13#10 +
        '  Result := ''Hello from SmokeRepo'';' + #13#10 + 'end;' + #13#10 + 'end.' + #13#10);
      FWizardName := 'SmokeApp';
      FWizardProjectDir := ExcludeTrailingPathDelimiter(SmokeProjDir);
      FWizardRepoDir := ExcludeTrailingPathDelimiter(SmokeRepoDir);
      FWizardRepoId := 'SmokeRepo';
      FWizardRepoName := 'SmokeRepo';
      FResultOpen := False;
      RefreshWizardRepos;
      FWizardOpen := True;
      FActiveEdit := 22;
      FSearchCaret := Length(FWizardRepoDir);
      UpdateLayout;
      SettleUI;
      FSmokeWizardOpened := FWizardOpen and Hit(FRectWizardCard,
        Round(FRectWizardCard.X + 10), Round(FRectWizardCard.Y + 10));
      if not FSmokeWizardOpened then
        FSmokeErrors.Add('integration wizard did not open');
      if (FSmokeShotDir <> '') and not CaptureWindowToFile(Handle, ShotDir + 'zstudio_integrate_wizard.png') then
        FSmokeErrors.Add('integration wizard screenshot failed');
      FSmokeStep := 13;
    end
    else if FSmokeStep = 13 then
    begin
      StartIntegrateFromWizard;
      UpdateLayout;
      SettleUI;
      if FBusy and (FSmokeShotDir <> '') then
        CaptureWindowToFile(Handle, ShotDir + 'zstudio_integrate_task.png');
      FSmokeStep := 14;
    end
    else if FSmokeStep = 14 then
    begin
      if not FBusy then
      begin
        SmokePms := IncludeTrailingPathDelimiter(FLastIntegration.ProjectDir) + 'pmmake.pms';
        SmokeFilesOk := FResultOpen and FLastIntegrationOk and FileExists(SmokePms) and
          (Pos('.lpi', FLastIntegration.GeneratedFiles) > 0);
        SmokeDbOk := GetUserProjectByDir(FStore.Db, FLastIntegration.ProjectDir, SmokeSaved) and
          (Trim(SmokeSaved.RepoName) <> '');
        FSmokeIntegrateOk := SmokeFilesOk and SmokeDbOk;
        FSmokeIntegrateProject := FLastIntegration.ProjectName;
        FSmokeIntegrateRepo := FLastIntegration.RepoName;
        if not FSmokeIntegrateOk then
          FSmokeErrors.Add('project integration failed: files=' + BoolToStr(SmokeFilesOk, True) +
            ' db=' + BoolToStr(SmokeDbOk, True) + ' msg=' + FLastIntegration.Message);
        SettleUI;
        if (FSmokeShotDir <> '') and not CaptureWindowToFile(Handle, ShotDir + 'zstudio_integrate_result.png') then
          FSmokeErrors.Add('integration result screenshot failed');
        FSmokeStep := 15;
      end;
    end
    else if FSmokeStep = 15 then
    begin
      { light theme pass: result page + wizard with the real result preloaded }
      SetThemeLight(True, False);
      SettleUI;
      if (FSmokeShotDir <> '') and not CaptureWindowToFile(Handle, ShotDir + 'zstudio_integrate_result_light.png') then
        FSmokeErrors.Add('light integration result screenshot failed');
      FWizardName := FLastIntegration.ProjectName;
      FWizardProjectDir := FLastIntegration.ProjectDir;
      FWizardRepoDir := FLastIntegration.RepoDir;
      FWizardRepoId := FLastIntegration.RepoId;
      FWizardRepoName := FLastIntegration.RepoName;
      CloseResult;
      RefreshWizardRepos;
      FWizardOpen := True;
      FActiveEdit := 22;
      FSearchCaret := Length(FWizardRepoDir);
      FResultOpen := False;
      UpdateLayout;
      SettleUI;
      if (FSmokeShotDir <> '') and not CaptureWindowToFile(Handle, ShotDir + 'zstudio_integrate_wizard_light.png') then
        FSmokeErrors.Add('light integration wizard screenshot failed');
      CloseWizard;
      SetThemeLight(False, False);
      FSmokeStep := 16;
    end
    else if FSmokeStep = 16 then
    begin
      CloseResult;
      CloseWizard;
      SetThemeLight(False, False);
      FDepsOpen := True;
      FDepsTab := 0;
      FDepsSelAsset := 0;
      FActiveEdit := 0;
      FHoverId := '';
      UpdateLayout;
      SettleUI;
      if (not FDepsOpen) or (Length(ResolveDependencyChannels(DependencyAssetAt(0), GOptions.SiteBase)) < 3) then
        FSmokeErrors.Add('deps center did not open for asset catalog');
      if (FSmokeShotDir <> '') and not CaptureWindowToFile(Handle, ShotDir + 'zstudio_deps_lingo.png') then
        FSmokeErrors.Add('deps lingo screenshot failed');
      FSmokeStep := 17;
    end
    else if FSmokeStep = 17 then
    begin
      SetThemeLight(True, False);
      FDepsTab := 2;
      FDepsProjectPath := FLastIntegration.ProjectDir;
      FDepsPythonVersion := '';
      FActiveEdit := 0;
      FHoverId := '';
      UpdateLayout;
      SettleUI;
      if (FSmokeShotDir <> '') and not CaptureWindowToFile(Handle, ShotDir + 'zstudio_deps_python_light.png') then
        FSmokeErrors.Add('deps python light screenshot failed');
      CloseDeps;
      SetThemeLight(False, False);
      FSmokeStep := 18;
    end
    else if FSmokeStep = 18 then
    begin
      tmrAuto.Enabled := False;
      WriteSmokeResult;
      Application.Terminate;
    end;
  finally
    FSmokeInTick := False;
  end;
  I := 0;
end;

procedure TZStudioMainForm.WriteSmokeResult;
var
  Obj: TJSONObject;
  ErrArr: TJSONArray;
  I: Integer;
begin
  Obj := TJSONObject.Create;
  try
    Obj.Add('ok', FSmokeErrors.Count = 0);
    Obj.Add('command', 'smoke');
    Obj.Add('repo_count', FSmokeRepos);
    Obj.Add('demo_count', FSmokeDemos);
    Obj.Add('model_count', FSmokeModels);
    Obj.Add('knowledge_count', FSmokeKnowledge);
    Obj.Add('project_count', FSmokeProjects);
    Obj.Add('update_count', FSmokeUpdates);
    Obj.Add('default_visible', FSmokeDefaultVisible);
    Obj.Add('search_voice_total', FSmokeSearchTotal);
    Obj.Add('search_voice_visible', FSmokeSearchVisible);
    Obj.Add('detail_opened', FSmokeDetailOpened);
    Obj.Add('model_opened', FSmokeModelOpened);
    Obj.Add('knowledge_opened', FSmokeKnowledgeOpened);
    Obj.Add('site_project_opened', FSmokeProjectOpened);
    Obj.Add('site_update_opened', FSmokeUpdateOpened);
    Obj.Add('settings_opened', FSmokeSettingsOpened);
    Obj.Add('theme_toggled', FSmokeThemeToggled);
    Obj.Add('run_hint_ok', FSmokeRunHintOk);
    Obj.Add('bundle_model_hint', FSmokeBundleHintOk);
    Obj.Add('source_toggled', FSmokeSourceToggled);
    Obj.Add('share_ok', FSmokeShareOk);
    Obj.Add('share_remote', FSmokeShareRemote);
    Obj.Add('integrate_wizard_opened', FSmokeWizardOpened);
    Obj.Add('integrate_ok', FSmokeIntegrateOk);
    if FSmokeIntegrateProject <> '' then
      Obj.Add('integrate_project', StrToU8(FSmokeIntegrateProject));
    if FSmokeIntegrateRepo <> '' then
      Obj.Add('integrate_repo', StrToU8(FSmokeIntegrateRepo));
    if FSmokeShareError <> '' then
      Obj.Add('share_error', StrToU8(FSmokeShareError));
    ErrArr := TJSONArray.Create;
    for I := 0 to FSmokeErrors.Count - 1 do
      ErrArr.Add(StrToU8(FSmokeErrors[I]));
    Obj.Add('errors', ErrArr);
    if Trim(FSmokeOutFile) <> '' then
      WriteRawTextFile(FSmokeOutFile, U8ToStr(Obj.AsJSON));
  finally
    Obj.Free;
  end;
  FSmokeFinished := True;
  if FSmokeErrors.Count = 0 then
    FSmokeExitCode := 0
  else
    FSmokeExitCode := 1;
end;

end.