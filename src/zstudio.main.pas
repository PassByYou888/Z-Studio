unit ZStudio.Main;

{ Z-Studio 2.14 main window — standard LCL controls defined in zstudio.main.lfm.

  All visible widgets live in the .lfm form (panels, labels, edits, grid,
  buttons, status bar). The .pas unit contains only event handlers, data
  binding and background job orchestration. There is no Z.DrawEngine or
  custom GDI+ self-drawn interface in this unit.

  2.11 website-driven runtime data: on startup the window calls
  Config.SyncRuntimeData to fetch <site>/api/zstudio/bootstrap.json, which
  replaces repos/demos/models/knowledge/search index, the online preview
  image catalog and the download rules. Preview images are fetched on demand
  from zpascal.net and cached in LocalAppDir\image-cache. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, StrUtils, Math, Windows, Forms, Controls, Graphics, Dialogs, ExtCtrls,
  StdCtrls, Grids, ComCtrls, Menus, Clipbrd, LazUTF8, LCLType, fpjson,
  ZStudio.Config, ZStudio.Store, ZStudio.Engine, ZStudio.Env, ZStudio.Online,
  ZStudio.Util, ZStudio.Projects, ZStudio.Share, ZStudio.Theme,
  ZStudio.SettingsForm, ZStudio.ProjectWizard, ZStudio.DepsForm, ZStudio.ImageViewer,
  ZStudio.AiForm, ZStudio.Render, ZStudio.Community, ZStudio.ShellUI;

type
  TZStartupSyncThread = class(TThread)
  public
    Base, DbFile: string;
    Offline: Boolean;
    Success: Boolean;
    Counts: TZStudioCounts;
    DatasetVersion, SourceKind, ErrorText: string;
    constructor Create(const ABase, ADbFile: string; AOffline: Boolean);
    procedure Execute; override;
  end;

  TZStudioMainForm = class(TForm)
    MainMenu: TMainMenu;
    MenuFile: TMenuItem;
    MiRefresh: TMenuItem;
    MiExit: TMenuItem;
    MenuTools: TMenuItem;
    MiDeps: TMenuItem;
    MiWizard: TMenuItem;
    MiSync: TMenuItem;
    MiPrepareEnv: TMenuItem;
    MenuView: TMenuItem;
    MiToggleTheme: TMenuItem;
    MenuHelp: TMenuItem;
    MiAbout: TMenuItem;
    PanelHeader: TPanel;
    LblBrand: TLabel;
    LblBrandSub: TLabel;
    BtnMainMenu: TButton;
    PopupMainMenu: TPopupMenu;
    MiMenuAI: TMenuItem;
    MiMenuDeps: TMenuItem;
    MiMenuWizard: TMenuItem;
    MiMenuShare: TMenuItem;
    MiMenuSettings: TMenuItem;
    MiMenuSync: TMenuItem;
    MiMenuTheme: TMenuItem;
    MiMenuSource: TMenuItem;
    PopupRepoMenu: TPopupMenu;
    MiRepoGithub: TMenuItem;
    MiRepoGitee: TMenuItem;
    PanelToolbar: TPanel;
    BtnRefresh: TButton;
    StatusBar: TStatusBar;
    PanelContent: TPanel;
    PanelTask: TPanel;
    LblTaskTitle: TLabel;
    LblTaskStage: TLabel;
    ProgressTask: TProgressBar;
    LblTaskPercent: TLabel;
    BtnCancelTask: TButton;
    PanelDetail: TPanel;
    PanelDetailHeader: TPanel;
    LblDetailKind: TLabel;
    LblDetailTitle: TLabel;
    LblDetailSubtitle: TLabel;
    PanelActions: TPanel;
    PanelGallery: TPanel;
    LblGalleryTitle: TLabel;
    LblGalleryHint: TLabel;
    GalleryImage0: TImage;
    GalleryImage1: TImage;
    GalleryImage2: TImage;
    GalleryImage3: TImage;
    GalleryImage4: TImage;
    GalleryImage5: TImage;
    LblRunNotice: TLabel;
    BtnPrimary: TButton;
    BtnSecondary: TButton;
    BtnOpenFolder: TButton;
    BtnOpenUrl: TButton;
    MemoDetail: TMemo;
    PanelList: TPanel;
    PanelListTop: TPanel;
    LblListTitle: TLabel;
    LblListHint: TLabel;
    GridResults: TStringGrid;
    PanelStartupSync: TPanel;
    LblStartupTitle: TLabel;
    LblStartupSub: TLabel;
    TimerPoll: TTimer;
    TimerSmoke: TTimer;
    PaintShell: TPaintBox;
    ShellHost: TPanel;
    TimerAnim: TTimer;
    EditSearch: TEdit;
    EditCommUser: TEdit;
    EditCommPass: TEdit;
    EditCommToken: TEdit;
    MemoCommMsg: TMemo;
    EditPushTitle: TEdit;
    MemoPushText: TMemo;
    EditContactName: TEdit;
    EditContactEmail: TEdit;
    EditContactSubject: TEdit;
    MemoContactMsg: TMemo;
    EditCommSearch: TEdit;
    EditShareTitle: TEdit;
    MemoShareText: TMemo;
    EditShareLink: TEdit;
    TimerCommunity: TTimer;
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormMouseWheel(Sender: TObject; Shift: TShiftState; WheelDelta: Integer;
      MousePos: TPoint; var Handled: Boolean);
    procedure PaintShellPaint(Sender: TObject);
    procedure PaintShellMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure PaintShellMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
    procedure PaintShellMouseUp(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure TimerAnimTimer(Sender: TObject);
    procedure TimerCommunityTimer(Sender: TObject);
    procedure ShellEditFocus(Sender: TObject);
    procedure ShellEditBlur(Sender: TObject);
    procedure SearchEditChange(Sender: TObject);
    procedure SearchEditKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure FormResize(Sender: TObject);
    procedure GalleryImageClick(Sender: TObject);
    procedure GridResultsClick(Sender: TObject);
    procedure GridResultsMouseUp(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure GridResultsDblClick(Sender: TObject);
    procedure GridResultsKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure GridResultsDrawCell(Sender: TObject; ACol, ARow: Integer;
      Rect: TRect; State: TGridDrawState);
    procedure GridResultsHeaderClick(Sender: TObject; IsColumn: Boolean; Index: Integer);
    procedure BtnMainMenuClick(Sender: TObject);
    procedure MiMenuShareClick(Sender: TObject);
    procedure MiMenuSettingsClick(Sender: TObject);
    procedure MiAiClick(Sender: TObject);
    procedure MiMenuSourceClick(Sender: TObject);
    procedure MiRepoGithubClick(Sender: TObject);
    procedure MiRepoGiteeClick(Sender: TObject);
    procedure BtnPrimaryClick(Sender: TObject);
    procedure BtnSecondaryClick(Sender: TObject);
    procedure BtnOpenFolderClick(Sender: TObject);
    procedure BtnOpenUrlClick(Sender: TObject);
    procedure BtnCancelTaskClick(Sender: TObject);
    procedure MiRefreshClick(Sender: TObject);
    procedure MiExitClick(Sender: TObject);
    procedure MiDepsClick(Sender: TObject);
    procedure MiWizardClick(Sender: TObject);
    procedure MiSyncClick(Sender: TObject);
    procedure MiPrepareEnvClick(Sender: TObject);
    procedure MiToggleThemeClick(Sender: TObject);
    procedure MiAboutClick(Sender: TObject);
    procedure TimerPollTimer(Sender: TObject);
    procedure TimerSmokeTimer(Sender: TObject);
  private
    FStore: TZStudioStore;
    FDbFile: string;
    FPaths: TZStudioPaths;
    FResults: TList;
    FSelected: TSearchItem;
    FTotal: Integer;
    FLoading: Boolean;
    FUpdatingFilters: Boolean;
    FCountRepos, FCountDemos, FCountModels, FCountKnowledge, FCountProjects, FCountUpdates: Integer;
    FKindIndex, FSelectedIndex: Integer;
    FSearchQuery: string;
    FRepoMenuGithub, FRepoMenuGitee: string;
    FCategories: TStringList;
    FReadyCache: TStringList;
    FThemeLight: Boolean;
    FDownloadSource: string;
    FLastActivity: string;

    { selected detail state }
    FSelExePath, FSelRepoPath, FSelModelPath: string;
    FSelectedModelId: string;
    FDetailKind, FDetailTitle, FDetailSubtitle, FDetailStatus: string;
    FDlChannels: TZDownloadChannels;

    { child forms }
    FSettingsForm: TZSettingsForm;
    FWizardForm: TZProjectWizardForm;
    FDepsForm: TZDepsForm;
    FAiForm: TZStudioAiForm;
    FDepsLastTab: Integer;

    { integration }
    FLastIntegration: TZProjectIntegrationResult;
    FLastIntegrationOk: Boolean;

    { worker / task center }
    FWorker: TZStudioWorker;
    FSyncThread: TZStartupSyncThread;
    FStartupSyncing, FStartupSyncStarted: Boolean;
    FSortColumn: Integer;
    FSortAscending: Boolean;
    FBusy: Boolean;
    FSharing: Boolean;
    FWorkerJobId: Integer;
    FWorkerJobKind, FWorkerEntityId, FWorkerRelatedRepo, FWorkerLogFile: string;
    FTaskTitle, FTaskStage, FTaskDetail: string;
    FTaskPercent, FTaskLastPercent: Integer;
    FTaskLastRateTick: UInt64;
    FTaskRatePct: Double;
    FTaskBytesDone, FTaskBytesTotal: Int64;
    FTaskStartTick, FTaskUpdatedTick: UInt64;
    FTaskCancelPending: Boolean;

    { share state }
    FLastShareOk, FLastShareRemote: Boolean;
    FLastShareFile, FLastSharePage, FLastShareMessage, FLastShareError: string;

    { embedded demo preview gallery (2.10) }
    FImages: TList;
    FViewer: TZImageViewerForm;

    { smoke state }
    FSmokeSyncOk: Boolean;
    FSmokeRuntimeSource, FSmokeDatasetVersion: string;
    FSmokeMode: Boolean;
    FSmokeFinished: Boolean;
    FSmokeExitCode: Integer;
    FSmokeShotDir, FSmokeOutFile: string;
    FSmokeStep: Integer;
    FSmokeInTick: Boolean;
    FSmokeErrors: TStringList;
    FSmokeRepos, FSmokeDemos, FSmokeModels, FSmokeKnowledge, FSmokeProjects, FSmokeUpdates: Integer;
    FSmokeDefaultVisible, FSmokeSearchTotal, FSmokeSearchVisible: Integer;
    FSmokeDetailOpened, FSmokeModelOpened, FSmokeKnowledgeOpened, FSmokeProjectOpened, FSmokeUpdateOpened: Boolean;
    FSmokeSettingsOpened, FSmokeThemeToggled, FSmokeRunHintOk, FSmokeSourceToggled, FSmokeBundleHintOk: Boolean;
    FSmokeWizardOpened, FSmokeIntegrateOk, FSmokeDepsOk: Boolean;
    FSmokeCommunityOk: Boolean;
    FSmokeGalleryOk, FSmokeViewerOk: Boolean;
    FSmokeNameDescOk, FSmokeRepoMenuOk, FSmokeUpdatedAtOk: Boolean;
    FSmokeRepoDir, FSmokeProjDir, FSmokeShareChecked: string;
    FSmokeTaskShotTaken: Boolean;
    FSmokeStartupShotTaken: Boolean;

    { 2.14 rendered shell + zpascal.net community integration }
    FShellUI: TZShellUI;
    FShellModel: TZShellModel;
    FCommunity: TZCommunity;
    FShellTicker: TStringArray;
    FShellTickerBuilt: Boolean;
    FToastText: string;
    FToastTone: Integer;
    FToastTick: QWord;
    FSuppressSearchChange: Boolean;
    FShellClosing: Boolean;
    FShellRowsSrc: Pointer;
    FShellRowsN: Integer;
    FShellRowsSort: Integer;
    FShellRowsAsc: Boolean;
    FShellDataGen: Integer;
    FShellGalleryKey: string;
    FShellGalleryFiles: TStringArray;

    procedure ShellRepaint;
    procedure ShellLayoutInputs;
    procedure SyncShellFromState;
    procedure SyncShellRowsAndDetail;
    procedure SyncShellGalleryFiles;
    procedure BuildShellTicker;
    procedure ShellAction(const ActionId: string; AInt: Integer; const AStr: string);
    procedure CommunityChanged;
    procedure OpenCommunityCenter(Tab: Integer);
    procedure CloseCommunityCenter;
    procedure ApplyShellEditTheme;
    procedure StyleShellEdit(AEdit: TCustomEdit; BgColor: TColor);
    function PlaceShellEdit(AEdit: TCustomEdit; const Id: string; BgColor: TColor): Boolean;
    procedure ShellFocusInput(const Id: string);

    procedure ApplyTheme;
    function SyncRuntimeNow(Quiet: Boolean): Boolean;
    procedure StartStartupSync;
    procedure FinishStartupSync;
    function CompareSearchRows(A, B: TSearchItem): Integer;
    procedure SortResults;
    function GridHeaderText(ACol: Integer): string;
    procedure UpdateStatusText;
    function GalleryTile(Index: Integer): TImage;
    procedure ClearGallery;
    procedure LoadImageInto(AImage: TImage; const AData: RawByteString);
    procedure LoadGalleryForSelected;
    procedure LayoutGallery;
    procedure LayoutDetail;
    procedure OpenViewer(AIndex: Integer; AModal: Boolean = True);
    procedure RebuildCategories(const Kind: string);
    function CurrentCategory: string;
    function KindCodeForIndex(Idx: Integer): string;
    function KindLabel(const Kind: string): string;
    procedure RefreshStats;
    procedure ApplySearch;
    procedure ShowEmptyDetail;
    procedure ShowSelected;
    procedure UpdateDetail;
    procedure UpdateButtons;
    function BuildDetailText(Item: TSearchItem): string;
    function LocalHintFor(Item: TSearchItem): string;
    function ItemReadyCached(Item: TSearchItem): Boolean;
    function RepoPathFor(const RepoId: string): string;
    function ModelPathFor(const ModelId: string): string;
    function ModelReadyFor(const ModelId: string): Boolean;
    function RecommendedModelFor(const Item: TSearchItem): string;
    procedure SetThemeLight(ALight: Boolean; Persist: Boolean);
    procedure ToggleTheme;
    procedure ToggleDownloadSource;
    function FillRepoLinkMenu(Item: TSearchItem): Boolean;
    procedure ShowRepoLinkMenu(Item: TSearchItem; X, Y: Integer);
    procedure SelectByKindId(const Kind, Id: string; out Found: Boolean);
    procedure SetActivity(const Msg: string);
    procedure Notify(const Msg: string; Kind: Integer = 0);
    procedure CopyText(const BodyText, Confirm: string);

    procedure LaunchOrQueueDemo(Item: TSearchItem);
    procedure StartRepoWorker(const RepoId, RepoUrl, GiteeUrl: string; Force: Boolean);
    procedure StartBundleWorker(Item: TSearchItem; Force: Boolean);
    procedure StartModelWorker(const ModelId, IncludePattern: string);
    procedure StartEnvWorker;
    procedure StartWorker(Worker: TZStudioWorker; const JobKind, EntityId, RelatedRepo: string);
    procedure WorkerFinished;
    procedure UpdateTaskUI;
    procedure DoPrimary;
    procedure DoSecondary;
    procedure DoOpenFolder;
    procedure DoOpenUrl;
    procedure DoSync;
    procedure DoShare(OpenBrowser, Quiet: Boolean);

    procedure EnsureSettingsForm;
    procedure OpenSettings;
    procedure SettingsSaveRequested(Sender: TObject);
    procedure SettingsPrepareEnvRequested(Sender: TObject);
    procedure EnsureWizardForm;
    procedure OpenWizard;
    procedure WizardIntegrateRequested(const AName, AProjectDir, ARepoDir: string);
    procedure EnsureDepsForm;
    procedure OpenDeps(InitialTab: Integer);
    procedure RefreshDepsProjects;
    procedure DepsDownloadAsset(AssetIndex: Integer; ToProject: Boolean; const ProjectDir: string);
    procedure DepsCreateEnv(const ProjectDir, PyVersion, TorchVariant: string; WithTorch: Boolean);
    procedure DepsDownloadUrl(const Url: string; ToProject: Boolean; const ProjectDir: string);
    procedure DepsCancelTask(Sender: TObject);

    { smoke }
    procedure StartSmoke;
    procedure SettleUI(AMs: Integer = 180);
    function Shot(const FileName: string): Boolean;
    function ShotWindow(AHandle: HWND; const FileName: string): Boolean;
    function ShotForm(AForm: TCustomForm; const FileName: string): Boolean;
    procedure SmokeFail(const Msg: string);
    procedure SmokeGo(Step: Integer);
    procedure WriteSmokeResult;
    function CaptureWindowToFile(AHandle: HWND; const FileName: string): Boolean;
  public
    property SmokeFinished: Boolean read FSmokeFinished;
    property SmokeExitCode: Integer read FSmokeExitCode;
  end;

var
  ZStudioMainForm: TZStudioMainForm;

implementation

{$R *.lfm}

const
  ZSTUDIO_UI_VERSION = '2.15.0';

{ TZStartupSyncThread }

constructor TZStartupSyncThread.Create(const ABase, ADbFile: string; AOffline: Boolean);
begin
  inherited Create(True);
  FreeOnTerminate := False;
  Base := ABase;
  DbFile := ADbFile;
  Offline := AOffline;
  Success := False;
  DatasetVersion := '';
  SourceKind := '';
  ErrorText := '';
  FillChar(Counts, SizeOf(Counts), 0);
end;

procedure TZStartupSyncThread.Execute;
begin
  Success := False;
  DatasetVersion := '';
  SourceKind := '';
  ErrorText := '';
  FillChar(Counts, SizeOf(Counts), 0);
  try
    Success := SyncRuntimeData(Base, DbFile, Offline, Counts, DatasetVersion, SourceKind, ErrorText);
  except
    on E: Exception do
    begin
      Success := False;
      SourceKind := '';
      ErrorText := E.Message;
    end;
  end;
end;

function KindLabelImpl(const Kind: string): string; forward;
function PickText(const A, B: string): string; forward;
function CleanOneLine(const Value: string): string; forward;

function ShortRepoName(const Value: string): string;
var
  T: string;
  P: Integer;
begin
  T := Trim(Value);
  while (Length(T) > 0) and ((T[Length(T)] = '/') or (T[Length(T)] = '\')) do
    Delete(T, Length(T), 1);
  if (Length(T) > 4) and SameText(Copy(T, Length(T) - 3, 4), '.git') then
    SetLength(T, Length(T) - 4);
  P := Length(T);
  while (P > 0) and (T[P] <> '/') and (T[P] <> '\') do
    Dec(P);
  if P > 0 then
    T := Copy(T, P + 1, MaxInt);
  Result := Trim(T);
end;

function SearchItemRepoName(Item: TSearchItem): string;
begin
  Result := '';
  if Item = nil then
    Exit;
  Result := ShortRepoName(Item.RepoId);
  if Result = '' then
    Result := ShortRepoName(Item.ProjectId);
  if (Result = '') and (Item.Kind = 'repo') then
    Result := ShortRepoName(Item.Id);
  if (Result = '') and (Item.Kind = 'project') then
    Result := ShortRepoName(Item.RepoUrl);
end;

function SearchItemTypeRepoText(Item: TSearchItem): string;
var
  R: string;
begin
  if Item = nil then
    Exit('');
  Result := KindLabelImpl(Item.Kind);
  R := SearchItemRepoName(Item);
  if (R <> '') and (not SameText(R, CleanOneLine(Item.Title))) then
    Result := Result + ' · ' + R;
end;

function CleanOneLine(const Value: string): string;
var
  I: Integer;
  Ch: Char;
begin
  Result := '';
  for I := 1 to Length(Value) do
  begin
    Ch := Value[I];
    if (Ch = #9) or (Ch = #10) or (Ch = #13) then
      Ch := ' ';
    if (Ch = ' ') and ((Result = '') or (Result[Length(Result)] = ' ')) then
      Continue;
    Result := Result + Ch;
  end;
  Result := Trim(Result);
end;

function EarliestPausePos(const S: string; IncludeList: Boolean): Integer;
var
  Best, Q: Integer;

  procedure Consider(const D: string);
  begin
    Q := Pos(D, S);
    if (Q > 0) and ((Best = 0) or (Q < Best)) then
      Best := Q;
  end;

begin
  Best := 0;
  Consider('。');
  Consider('：');
  Consider('，');
  Consider('；');
  Consider('（');
  Consider(';');
  Consider(',');
  Consider('(');
  if IncludeList then
    Consider('、');
  Result := Best;
end;

function ShortenPurpose(const Raw, Title: string; MaxChars: Integer; CutFirst: Boolean): string;
var
  S, Head: string;
  P: Integer;
begin
  Result := '';
  S := CleanOneLine(Raw);
  if S = '' then
    Exit;
  if CutFirst then
  begin
    P := EarliestPausePos(S, True);
    if P > 1 then
      S := Trim(Copy(S, 1, P - 1));
  end
  else if UTF8Length(S) > MaxChars then
  begin
    P := EarliestPausePos(S, True);
    if P > 1 then
      S := Trim(Copy(S, 1, P - 1));
  end;
  if UTF8Length(S) > MaxChars then
  begin
    Head := UTF8Copy(S, 1, MaxChars);
    P := EarliestPausePos(Head, True);
    if P > 6 then
      S := Trim(Copy(Head, 1, P - 1))
    else
      S := Head + '…';
  end;
  if (Length(S) >= 3) and (Copy(S, Length(S) - 2, 3) = '。') then
    Delete(S, Length(S) - 2, 3);
  if SameText(S, CleanOneLine(Title)) then
    S := '';
  Result := S;
end;

function DisplayItemName(Item: TSearchItem): string;
var
  P: Integer;
begin
  Result := '';
  if Item = nil then
    Exit;
  Result := CleanOneLine(Item.Title);
  if (Item.Kind = 'model') and (Result <> '') then
  begin
    P := Pos('/', Result);
    if P > 0 then
      Result := Copy(Result, P + 1, MaxInt);
  end;
end;

function DisplayItemPurpose(Item: TSearchItem): string;
var
  S: string;
begin
  Result := '';
  if Item = nil then
    Exit;
  if Item.Kind = 'demo' then
    Exit
  else if Item.Kind = 'repo' then
    Result := ShortenPurpose(PickText(Item.Summary, Item.Subtitle), Item.Title, 30, True)
  else if Item.Kind = 'model' then
    Result := CleanOneLine(Item.Category)
  else if Item.Kind = 'project' then
    Result := ShortenPurpose(PickText(Item.Subtitle, Item.Summary), Item.Title, 30, False)
  else if Item.Kind = 'knowledge' then
  begin
    S := ShortenPurpose(PickText(Item.Subtitle, Item.Summary), Item.Title, 30, False);
    if (S <> '') and (Pos(S, CleanOneLine(Item.Title)) = 0) then
      Result := S;
  end
  else if Item.Kind = 'update' then
  begin
    if Pos('发布', Item.Title) = 0 then
      Result := ShortenPurpose(PickText(Item.Summary, Item.Subtitle), Item.Title, 30, True);
  end;
end;

function SearchItemHasRepoLink(Item: TSearchItem): Boolean;
begin
  Result := False;
  if Item = nil then
    Exit;
  Result := (Copy(Trim(Item.RepoUrl), 1, 4) = 'http') or
    (Copy(Trim(Item.GiteeUrl), 1, 4) = 'http');
end;

function DisplayUpdatedAt(const Value: string): string;
var
  T: string;
begin
  T := Trim(Value);
  if T = '' then
    Exit('—');
  T := StringReplace(T, 'T', ' ', [rfReplaceAll]);
  if Length(T) >= 16 then
    T := Copy(T, 1, 16)
  else if (Length(T) = 10) and (T[5] = '-') and (T[8] = '-') then
    T := T + ' 00:00'
  else if Length(T) > 10 then
    T := Copy(T, 1, 10) + ' 00:00';
  Result := T;
end;

function KindCodeForIndexImpl(Idx: Integer): string;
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

function KindLabelImpl(const Kind: string): string;
begin
  if Kind = 'demo' then Result := 'Demo'
  else if Kind = 'repo' then Result := '仓库'
  else if Kind = 'model' then Result := '模型'
  else if Kind = 'knowledge' then Result := '知识'
  else if Kind = 'project' then Result := '项目'
  else if Kind = 'update' then Result := '动态'
  else Result := '条目';
end;

function PickText(const A, B: string): string;
begin
  if Trim(A) <> '' then
    Result := A
  else
    Result := B;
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

function MakeProjectIdentHint(const S: string): string;
var
  I: Integer;
  Ch: Char;
  CapNext: Boolean;
  Raw: string;
  N: Integer;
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

function ZShellHashHex(const S: string): string;
var
  H: Cardinal;
  I: Integer;
begin
  H := 2166136261;
  for I := 1 to Length(S) do
  begin
    H := H xor Ord(S[I]);
    H := H * 16777619;
  end;
  Result := IntToHex(H, 8);
end;

function ZShellKindShort(const Kind: string): string;
begin
  if Kind = 'demo' then Result := 'Demo'
  else if Kind = 'repo' then Result := '仓库'
  else if Kind = 'model' then Result := '模型'
  else if Kind = 'knowledge' then Result := '知识'
  else if Kind = 'project' then Result := '项目'
  else if Kind = 'update' then Result := '动态'
  else Result := '全部';
end;

function ZShellKindIndex(const Code: string): Integer;
begin
  if Code = 'demo' then Result := 1
  else if Code = 'repo' then Result := 2
  else if Code = 'model' then Result := 3
  else if Code = 'knowledge' then Result := 4
  else if Code = 'project' then Result := 5
  else if Code = 'update' then Result := 6
  else Result := 0;
end;

function ZShellShortWhen(const S: string): string;
begin
  Result := Trim(S);
  if Length(Result) >= 16 then
    Result := Copy(Result, 6, 11)
  else if Length(Result) = 10 then
    Result := Copy(Result, 6, 5);
end;

function ZShellStatusTone(const S: string): Integer;
begin
  if (Pos('就绪', S) > 0) or (Pos('已下载', S) > 0) or (Pos('已核验', S) > 0) then
    Result := 1
  else if (Pos('需', S) > 0) or (Pos('待', S) > 0) or (Pos('未', S) > 0) or (Pos('失败', S) > 0) then
    Result := 2
  else
    Result := 0;
end;

function ZShellNoticeTone(AColor: TColor): Integer;
begin
  if AColor = GZPalette.Success then
    Result := 1
  else if AColor = GZPalette.Warning then
    Result := 2
  else if AColor = GZPalette.Accent then
    Result := 3
  else
    Result := 0;
end;

function ZShellSurfaceColor(Light, Alt: Boolean): TColor;
begin
  if Light then
  begin
    if Alt then Result := RGBToColor($F8, $FA, $FC) else Result := clWhite;
  end
  else
  begin
    if Alt then Result := RGBToColor($16, $22, $36) else Result := RGBToColor($11, $1A, $2C);
  end;
end;

function ZShellTextColor(Light: Boolean): TColor;
begin
  if Light then
    Result := RGBToColor($0F, $17, $2A)
  else
    Result := RGBToColor($F1, $F5, $F9);
end;

procedure TZStudioMainForm.ShellRepaint;
begin
  if FShellClosing or (FShellUI = nil) or (PaintShell = nil) then
    Exit;
  SyncShellFromState;
  PaintShell.Invalidate;
end;

procedure TZStudioMainForm.StyleShellEdit(AEdit: TCustomEdit; BgColor: TColor);
begin
  if AEdit = nil then
    Exit;
  AEdit.BorderStyle := bsNone;
  AEdit.Font.Name := 'Microsoft YaHei UI';
  AEdit.Font.Size := ZFontSizeBody;
  AEdit.Font.Color := ZShellTextColor(FThemeLight);
  AEdit.Color := BgColor;
end;

procedure TZStudioMainForm.ApplyShellEditTheme;
var
  AltBg: TColor;
begin
  AltBg := ZShellSurfaceColor(FThemeLight, True);
  StyleShellEdit(EditSearch, ZShellSurfaceColor(FThemeLight, False));
  StyleShellEdit(EditCommUser, AltBg);
  StyleShellEdit(EditCommPass, AltBg);
  StyleShellEdit(EditCommToken, AltBg);
  if EditCommPass <> nil then
    EditCommPass.PasswordChar := '*';
  StyleShellEdit(MemoCommMsg, AltBg);
  StyleShellEdit(EditPushTitle, AltBg);
  StyleShellEdit(MemoPushText, AltBg);
  StyleShellEdit(EditContactName, AltBg);
  StyleShellEdit(EditContactEmail, AltBg);
  StyleShellEdit(EditContactSubject, AltBg);
  StyleShellEdit(MemoContactMsg, AltBg);
  StyleShellEdit(EditCommSearch, AltBg);
  StyleShellEdit(EditShareTitle, AltBg);
  StyleShellEdit(MemoShareText, AltBg);
  StyleShellEdit(EditShareLink, AltBg);
end;

function TZStudioMainForm.PlaceShellEdit(AEdit: TCustomEdit; const Id: string;
  BgColor: TColor): Boolean;
var
  R: TRect;
begin
  Result := False;
  if (AEdit = nil) or (FShellUI = nil) then
    Exit;
  if FShellUI.InputRect(Id, R) and (R.Right - R.Left >= 8) and (R.Bottom - R.Top >= 8) then
  begin
    if (AEdit.Left <> R.Left) or (AEdit.Top <> R.Top) or
       (AEdit.Width <> R.Right - R.Left) or (AEdit.Height <> R.Bottom - R.Top) then
      AEdit.SetBounds(R.Left, R.Top, R.Right - R.Left, R.Bottom - R.Top);
    if AEdit.Color <> BgColor then
      AEdit.Color := BgColor;
    if not AEdit.Visible then
    begin
      AEdit.Visible := True;
      AEdit.BringToFront;
    end;
    Result := True;
  end
  else if AEdit.Visible then
    AEdit.Visible := False;
end;

procedure TZStudioMainForm.ShellLayoutInputs;
var
  C: TZCommunity;
  NormalBg, AltBg: TColor;
  ShowSearch: Boolean;
  LoginTabs: Boolean;
begin
  if FShellClosing or (FShellUI = nil) then
    Exit;
  NormalBg := ZShellSurfaceColor(FThemeLight, False);
  AltBg := ZShellSurfaceColor(FThemeLight, True);
  C := FCommunity;
  ShowSearch := ((not FStartupSyncing) and ((C = nil) or (not C.Open)));
  if ShowSearch then
  begin
    if (ActiveControl = EditSearch) or (Trim(FSearchQuery) <> '') then
      PlaceShellEdit(EditSearch, 'search', NormalBg)
    else
      EditSearch.Visible := False;
  end
  else
    EditSearch.Visible := False;

  { Login form (messages / friends / online tabs share one login card) }
  LoginTabs := (C <> nil) and C.Open and (not C.LoggedIn) and (C.Tab >= 0) and (C.Tab <= 2);
  if LoginTabs and (not C.TokenMode) then
  begin
    PlaceShellEdit(EditCommUser, 'comm.user', AltBg);
    PlaceShellEdit(EditCommPass, 'comm.pass', AltBg);
  end
  else
  begin
    EditCommUser.Visible := False;
    EditCommPass.Visible := False;
  end;
  if LoginTabs and C.TokenMode then
    PlaceShellEdit(EditCommToken, 'comm.token', AltBg)
  else
    EditCommToken.Visible := False;

  { Messages tab: compose box + optional push card compose }
  if (C <> nil) and C.Open and C.LoggedIn and (C.Tab = 0) and (C.ActivePeer > 0) then
  begin
    PlaceShellEdit(MemoCommMsg, 'comm.msg', AltBg);
    if C.PushCompose then
    begin
      PlaceShellEdit(EditShareTitle, 'share.title', AltBg);
      PlaceShellEdit(MemoShareText, 'share.summary', AltBg);
      PlaceShellEdit(EditShareLink, 'share.link', AltBg);
    end
    else
    begin
      EditShareTitle.Visible := False;
      MemoShareText.Visible := False;
      EditShareLink.Visible := False;
    end;
  end
  else
  begin
    MemoCommMsg.Visible := False;
    EditShareTitle.Visible := False;
    MemoShareText.Visible := False;
    EditShareLink.Visible := False;
  end;

  { Friends tab: search box }
  if (C <> nil) and C.Open and C.LoggedIn and (C.Tab = 1) then
    PlaceShellEdit(EditCommSearch, 'comm.search', AltBg)
  else
    EditCommSearch.Visible := False;

  { Dynamic feed tab: official push submission form }
  if (C <> nil) and C.Open and C.LoggedIn and (C.Tab = 3) and C.PushAgreementAccepted then
  begin
    PlaceShellEdit(EditPushTitle, 'push.title', AltBg);
    PlaceShellEdit(MemoPushText, 'push.text', AltBg);
  end
  else
  begin
    EditPushTitle.Visible := False;
    MemoPushText.Visible := False;
  end;

  { Contact tab }
  if (C <> nil) and C.Open and (C.Tab = 4) then
  begin
    PlaceShellEdit(EditContactName, 'contact.name', AltBg);
    PlaceShellEdit(EditContactEmail, 'contact.email', AltBg);
    PlaceShellEdit(EditContactSubject, 'contact.subject', AltBg);
    PlaceShellEdit(MemoContactMsg, 'contact.msg', AltBg);
  end
  else
  begin
    EditContactName.Visible := False;
    EditContactEmail.Visible := False;
    EditContactSubject.Visible := False;
    MemoContactMsg.Visible := False;
  end;
end;

procedure TZStudioMainForm.SyncShellGalleryFiles;
var
  Key, Dir, FileName, Url, Ext: string;
  I, Count, ExistingSize: Integer;
  Img: TZDemoImage;
  FS: TFileStream;
  NeedWrite: Boolean;
begin
  if (FSelected <> nil) and (FImages <> nil) and (FImages.Count > 0) then
    Key := FSelected.Id + '|' + IntToStr(FImages.Count) + '|' + TZDemoImage(FImages[0]).Url
  else
    Key := '(none)';
  if Key = FShellGalleryKey then
    Exit;
  FShellGalleryKey := Key;
  SetLength(FShellGalleryFiles, 0);
  if (FSelected = nil) or (FSelected.Kind <> 'demo') or (FImages = nil) or (FImages.Count = 0) then
    Exit;
  Dir := IncludeTrailingPathDelimiter(LocalAppDir) + 'shell-gallery';
  if not ForceDirectories(Dir) then
    Exit;
  Count := FImages.Count;
  if Count > 6 then
    Count := 6;
  for I := 0 to Count - 1 do
  begin
    Img := TZDemoImage(FImages[I]);
    if (Img = nil) or (Length(Img.Data) = 0) then
      Continue;
    Url := LowerCase(Img.Url);
    Ext := '.png';
    if (Pos('.jpg', Url) > 0) or (Pos('.jpeg', Url) > 0) then
      Ext := '.jpg'
    else if Pos('.png', Url) > 0 then
      Ext := '.png';
    FileName := Dir + PathDelim + ZShellHashHex(FSelected.Kind + '|' + FSelected.Id) + '_' + IntToStr(I) + Ext;
    NeedWrite := True;
    if FileExists(FileName) then
    begin
      ExistingSize := -1;
      try
        FS := TFileStream.Create(FileName, fmOpenRead or fmShareDenyNone);
        try
          ExistingSize := FS.Size;
        finally
          FS.Free;
        end;
      except
        ExistingSize := -1;
      end;
      NeedWrite := ExistingSize <> Length(Img.Data);
    end;
    if NeedWrite then
    begin
      try
        FS := TFileStream.Create(FileName, fmCreate);
        try
          FS.WriteBuffer(Img.Data[1], Length(Img.Data));
        finally
          FS.Free;
        end;
      except
        Continue;
      end;
    end;
    SetLength(FShellGalleryFiles, Length(FShellGalleryFiles) + 1);
    FShellGalleryFiles[High(FShellGalleryFiles)] := FileName;
  end;
end;

procedure TZStudioMainForm.SyncShellRowsAndDetail;
var
  I, N, GCount: Integer;
  It: TSearchItem;
  NeedRows: Boolean;
  D: ^TZShellDetail;
  TotalAll: Integer;
begin
  TotalAll := FCountRepos + FCountDemos + FCountModels + FCountKnowledge + FCountProjects + FCountUpdates;
  FShellModel.TotalInDb := TotalAll;

  { Kinds navigation }
  SetLength(FShellModel.Kinds, 7);
  FShellModel.Kinds[0].Code := ''; FShellModel.Kinds[0].Caption := '全部资料'; FShellModel.Kinds[0].CountText := IntToStr(TotalAll);
  FShellModel.Kinds[1].Code := 'demo'; FShellModel.Kinds[1].Caption := 'Demo 演示'; FShellModel.Kinds[1].CountText := IntToStr(FCountDemos);
  FShellModel.Kinds[2].Code := 'repo'; FShellModel.Kinds[2].Caption := '开源仓库'; FShellModel.Kinds[2].CountText := IntToStr(FCountRepos);
  FShellModel.Kinds[3].Code := 'model'; FShellModel.Kinds[3].Caption := '模型资源'; FShellModel.Kinds[3].CountText := IntToStr(FCountModels);
  FShellModel.Kinds[4].Code := 'knowledge'; FShellModel.Kinds[4].Caption := '知识文档'; FShellModel.Kinds[4].CountText := IntToStr(FCountKnowledge);
  FShellModel.Kinds[5].Code := 'project'; FShellModel.Kinds[5].Caption := '站点项目'; FShellModel.Kinds[5].CountText := IntToStr(FCountProjects);
  FShellModel.Kinds[6].Code := 'update'; FShellModel.Kinds[6].Caption := '更新动态'; FShellModel.Kinds[6].CountText := IntToStr(FCountUpdates);

  { Rows (rebuilt only when the result set or sort changes) }
  if FResults <> nil then
    N := FResults.Count
  else
    N := 0;
  NeedRows := (FShellRowsSrc <> Pointer(FResults)) or (FShellRowsN <> N) or
    (FShellRowsSort <> FSortColumn) or (FShellRowsAsc <> FSortAscending) or
    (FShellModel.ResultCount <> N);
  { ResultCount is assigned below; compare against a stored generation too }
  if FShellRowsN < 0 then
    NeedRows := True;
  if not NeedRows and (FShellRowsSort = FSortColumn) and (FShellRowsAsc = FSortAscending) then
  begin
    { pointer/count/sort equal: rows are current enough }
  end;
  if NeedRows then
  begin
    FShellRowsSrc := Pointer(FResults);
    FShellRowsN := N;
    FShellRowsSort := FSortColumn;
    FShellRowsAsc := FSortAscending;
    SetLength(FShellModel.Rows, N);
    for I := 0 to N - 1 do
    begin
      It := TSearchItem(FResults[I]);
      FShellModel.Rows[I].ListIndex := I;
      FShellModel.Rows[I].Title := DisplayItemName(It);
      FShellModel.Rows[I].Subtitle := DisplayItemPurpose(It);
      FShellModel.Rows[I].KindCode := It.Kind;
      FShellModel.Rows[I].KindLabel := ZShellKindShort(It.Kind);
      FShellModel.Rows[I].ShortWhen := ZShellShortWhen(DisplayUpdatedAt(It.UpdatedAt));
      FShellModel.Rows[I].Ready := (It.Kind = 'demo') and ItemReadyCached(It);
    end;
  end;
  FShellModel.ResultCount := N;

  { Detail }
  D := @FShellModel.Detail;
  D^.HasItem := FSelected <> nil;
  D^.GalleryTotal := 0;
  SetLength(D^.GalleryFiles, 0);
  if FSelected <> nil then
  begin
    D^.KindCode := FSelected.Kind;
    D^.KindLabel := FDetailKind;
    D^.Title := FDetailTitle;
    D^.Subtitle := FDetailSubtitle;
    D^.StatusText := FDetailStatus;
    D^.StatusTone := ZShellStatusTone(FDetailStatus);
    if MemoDetail <> nil then
      D^.BodyText := MemoDetail.Text
    else
      D^.BodyText := '';
    if LblRunNotice <> nil then
    begin
      D^.Notice := LblRunNotice.Caption;
      D^.NoticeTone := ZShellNoticeTone(LblRunNotice.Font.Color);
    end
    else
    begin
      D^.Notice := '';
      D^.NoticeTone := 0;
    end;
    D^.BtnCaption[0] := BtnPrimary.Caption; D^.BtnEnabled[0] := BtnPrimary.Enabled;
    D^.BtnCaption[1] := BtnSecondary.Caption; D^.BtnEnabled[1] := BtnSecondary.Enabled;
    D^.BtnCaption[2] := BtnOpenFolder.Caption; D^.BtnEnabled[2] := BtnOpenFolder.Enabled;
    D^.BtnCaption[3] := BtnOpenUrl.Caption; D^.BtnEnabled[3] := BtnOpenUrl.Enabled;
    if (FSelected.Kind = 'demo') and (FImages <> nil) and (FImages.Count > 0) then
    begin
      SyncShellGalleryFiles;
      D^.GalleryTotal := FImages.Count;
      GCount := Length(FShellGalleryFiles);
      SetLength(D^.GalleryFiles, GCount);
      for I := 0 to GCount - 1 do
        D^.GalleryFiles[I] := FShellGalleryFiles[I];
    end;
  end
  else
  begin
    D^.KindCode := '';
    D^.KindLabel := FDetailKind;
    D^.Title := FDetailTitle;
    D^.Subtitle := FDetailSubtitle;
    D^.StatusText := '';
    D^.StatusTone := 0;
    if MemoDetail <> nil then
      D^.BodyText := MemoDetail.Text
    else
      D^.BodyText := '';
    if LblRunNotice <> nil then
    begin
      D^.Notice := LblRunNotice.Caption;
      D^.NoticeTone := ZShellNoticeTone(LblRunNotice.Font.Color);
    end
    else
    begin
      D^.Notice := '';
      D^.NoticeTone := 0;
    end;
    D^.BtnCaption[0] := BtnPrimary.Caption; D^.BtnEnabled[0] := BtnPrimary.Enabled;
    D^.BtnCaption[1] := BtnSecondary.Caption; D^.BtnEnabled[1] := BtnSecondary.Enabled;
    D^.BtnCaption[2] := BtnOpenFolder.Caption; D^.BtnEnabled[2] := BtnOpenFolder.Enabled;
    D^.BtnCaption[3] := BtnOpenUrl.Caption; D^.BtnEnabled[3] := BtnOpenUrl.Enabled;
  end;
end;

procedure TZStudioMainForm.BuildShellTicker;
var
  Tmp: TList;
  I, N: Integer;
  It: TSearchItem;
begin
  FShellTickerBuilt := True;
  SetLength(FShellTicker, 0);
  if FStore = nil then
  begin
    SetLength(FShellTicker, 1);
    FShellTicker[0] := 'Z-Studio 2.15 · Flux Workbench 上线：图标导航、全弹窗重设计与双主题主壳';
    Exit;
  end;
  Tmp := nil;
  try
    Tmp := FStore.Search('', 'update', '', 6, N);
    if Tmp <> nil then
    begin
      for I := 0 to Tmp.Count - 1 do
      begin
        It := TSearchItem(Tmp[I]);
        if (It <> nil) and (Trim(It.Title) <> '') then
        begin
          SetLength(FShellTicker, Length(FShellTicker) + 1);
          FShellTicker[High(FShellTicker)] := Trim(It.Title);
        end;
      end;
    end;
  except
  end;
  if Tmp <> nil then
  begin
    while Tmp.Count > 0 do
    begin
      TObject(Tmp[0]).Free;
      Tmp.Delete(0);
    end;
    Tmp.Free;
  end;
  if Length(FShellTicker) = 0 then
  begin
    SetLength(FShellTicker, 1);
    FShellTicker[0] := 'Z-Studio 2.15 · Flux Workbench 上线：图标导航、全弹窗重设计与双主题主壳';
  end;
end;

procedure TZStudioMainForm.SyncShellFromState;
var
  I, N, Extra, BaseLen: Integer;
  S: string;
begin
  FShellModel.ThemeLight := FThemeLight;
  FShellModel.Version := ZSTUDIO_UI_VERSION;
  if FDownloadSource = 'gitee' then
    FShellModel.SourceName := 'Gitee'
  else
    FShellModel.SourceName := 'GitHub';
  FShellModel.ActiveKind := KindCodeForIndex(FKindIndex);
  FShellModel.SearchText := FSearchQuery;
  FShellModel.SortColumn := FSortColumn;
  FShellModel.SelectedListIndex := FSelectedIndex;
  FShellModel.Busy := FBusy;
  FShellModel.TaskTitle := FTaskTitle;
  S := FTaskStage;
  if FTaskDetail <> '' then
    S := S + ' · ' + FTaskDetail;
  FShellModel.TaskStage := S;
  FShellModel.TaskPercent := FTaskPercent;
  FShellModel.TaskCanCancel := FBusy and (FWorker <> nil) and (not FTaskCancelPending);
  FShellModel.StartupSyncing := FStartupSyncing;
  if FStartupSyncing then
  begin
    FShellModel.StartupText := '正在同步 zpascal.net 运营数据';
    FShellModel.StartupDetail := '正在下载最新目录、截图索引与下载规则，完成后自动进入。';
  end
  else
  begin
    FShellModel.StartupText := '';
    FShellModel.StartupDetail := '';
  end;
  FShellModel.CountRepos := FCountRepos;
  FShellModel.CountDemos := FCountDemos;
  FShellModel.CountModels := FCountModels;
  FShellModel.CountKnowledge := FCountKnowledge;
  FShellModel.CountProjects := FCountProjects;
  FShellModel.CountUpdates := FCountUpdates;
  FShellModel.Activity := FLastActivity;
  FShellModel.ToastText := FToastText;
  FShellModel.ToastTone := FToastTone;
  FShellModel.ToastTick := FToastTick;
  FShellModel.Community := FCommunity;

  if not FShellTickerBuilt then
    BuildShellTicker;
  BaseLen := Length(FShellTicker);
  Extra := 0;
  if (FCommunity <> nil) and FCommunity.FeedLoaded then
  begin
    Extra := Length(FCommunity.Feed);
    if Extra > 4 then
      Extra := 4;
  end;
  SetLength(FShellModel.Ticker, BaseLen + Extra);
  for I := 0 to BaseLen - 1 do
    FShellModel.Ticker[I] := FShellTicker[I];
  for I := 0 to Extra - 1 do
  begin
    if Trim(FCommunity.Feed[I].Tag) <> '' then
      FShellModel.Ticker[BaseLen + I] := '[' + FCommunity.Feed[I].Tag + '] ' + FCommunity.Feed[I].Title
    else
      FShellModel.Ticker[BaseLen + I] := FCommunity.Feed[I].Title;
  end;
  N := 0;
  SyncShellRowsAndDetail;
end;

procedure TZStudioMainForm.ShellFocusInput(const Id: string);
begin
  if FShellUI = nil then
    Exit;
  if Id = 'search' then
  begin
    if EditSearch <> nil then
    begin
      PlaceShellEdit(EditSearch, 'search', ZShellSurfaceColor(FThemeLight, False));
      if not EditSearch.Visible then
      begin
        EditSearch.Visible := True;
        EditSearch.BringToFront;
      end;
      EditSearch.SetFocus;
      EditSearch.SelStart := Length(EditSearch.Text);
    end;
    FShellUI.SetActiveInput('search');
  end;
end;

procedure TZStudioMainForm.CommunityChanged;
begin
  if FShellClosing or (FShellUI = nil) then
    Exit;
  if (FCommunity <> nil) and FCommunity.Open then
    ShellLayoutInputs;
  ShellRepaint;
end;

procedure TZStudioMainForm.OpenCommunityCenter(Tab: Integer);
begin
  if FCommunity = nil then
    Exit;
  FCommunity.Tab := Tab;
  FCommunity.OpenCenter;
  if FShellUI <> nil then
  begin
    FShellUI.SetActiveInput('');
    FShellUI.ResetCommunityScroll;
  end;
  ActiveControl := nil;
  ShellLayoutInputs;
  ShellRepaint;
end;

procedure TZStudioMainForm.CloseCommunityCenter;
begin
  if FCommunity <> nil then
    FCommunity.CloseCenter;
  if FShellUI <> nil then
  begin
    FShellUI.SetActiveInput('');
    FShellUI.ResetCommunityScroll;
  end;
  Self.SetFocus;
  ShellLayoutInputs;
  ShellRepaint;
end;

procedure TZStudioMainForm.ShellAction(const ActionId: string; AInt: Integer;
  const AStr: string);
var
  Idx, I, PID: Integer;
  PeerName, U, FileId, FileName, TitleV, SumV, LinkV, Q: string;
  R: Boolean;
  OpenDlg: TOpenDialog;
begin
  if FShellClosing then
    Exit;
  if ActionId = 'nav' then
  begin
    Idx := ZShellKindIndex(AStr);
    FUpdatingFilters := True;
    try
      FKindIndex := Idx;
      RebuildCategories(AStr);
    finally
      FUpdatingFilters := False;
    end;
    ApplySearch;
    if FShellUI <> nil then
      FShellUI.ResetScroll;
    ShellRepaint;
  end
  else if ActionId = 'tool' then
  begin
    if AStr = 'deps' then OpenDeps(0)
    else if AStr = 'wizard' then OpenWizard
    else if AStr = 'ai' then MiAiClick(nil)
    else if AStr = 'settings' then OpenSettings
    else if AStr = 'community' then OpenCommunityCenter(0);
  end
  else if ActionId = 'theme' then
  begin
    ToggleTheme;
    ShellRepaint;
  end
  else if ActionId = 'refresh' then
  begin
    MiRefreshClick(nil);
    ShellRepaint;
  end
  else if ActionId = 'menu' then
  begin
    if PopupMainMenu <> nil then
      PopupMainMenu.Popup(Mouse.CursorPos.X, Mouse.CursorPos.Y);
  end
  else if ActionId = 'site' then
  begin
    OpenExternalUrl('https://zpascal.net');
  end
  else if ActionId = 'comm.open' then
  begin
    if Trim(AStr) = 'profile' then
      OpenExternalUrl('https://zpascal.net/me.html')
    else if Trim(AStr) = 'pushpage' then
      OpenExternalUrl('https://zpascal.net/im.html?push=1')
    else if Copy(Trim(AStr), 1, 4) = 'http' then
      OpenExternalUrl(Trim(AStr))
    else
      OpenCommunityCenter(0);
  end
  else if ActionId = 'comm.feed' then
    OpenCommunityCenter(3)
  else if (ActionId = 'comm.close') or (ActionId = 'comm.scrim') then
    CloseCommunityCenter
  else if ActionId = 'sort' then
  begin
    if (FResults <> nil) and (not FBusy) then
    begin
      FUpdatingFilters := True;
      try
        GridResultsHeaderClick(Self, True, AInt);
      finally
        FUpdatingFilters := False;
      end;
      ShellRepaint;
    end;
  end
  else if ActionId = 'row' then
  begin
    if (FResults <> nil) and (AInt >= 0) and (AInt < FResults.Count) then
    begin
      FSelectedIndex := AInt;
      GridResults.Row := AInt + 1;
      ShowSelected;
      if FShellUI <> nil then
        FShellUI.ResetDetailScroll;
      ShellRepaint;
    end;
  end
  else if ActionId = 'gallery' then
  begin
    if (FImages <> nil) and (FImages.Count > 0) then
      OpenViewer(AInt, True);
    ShellRepaint;
  end
  else if ActionId = 'primary' then
  begin
    if not FBusy then DoPrimary;
    ShellRepaint;
  end
  else if ActionId = 'secondary' then
  begin
    if not FBusy then DoSecondary;
    ShellRepaint;
  end
  else if ActionId = 'openfolder' then
  begin
    if not FBusy then DoOpenFolder;
    ShellRepaint;
  end
  else if ActionId = 'openurl' then
  begin
    if not FBusy then DoOpenUrl;
    ShellRepaint;
  end
  else if ActionId = 'task.cancel' then
  begin
    if FBusy then BtnCancelTaskClick(nil);
  end
  else if ActionId = 'search.clear' then
  begin
    FSuppressSearchChange := True;
    try
      if EditSearch <> nil then
        EditSearch.Text := '';
    finally
      FSuppressSearchChange := False;
    end;
    FSearchQuery := '';
    ApplySearch;
    if FShellUI <> nil then
      FShellUI.ResetScroll;
    ShellRepaint;
  end
  else if ActionId = 'focus' then
  begin
    if AStr = 'search' then
      ShellFocusInput('search')
    else
    begin
      Self.SetFocus;
      if FShellUI <> nil then
        FShellUI.SetActiveInput('');
    end;
  end
  else if ActionId = 'textfocus.lost' then
  begin
    if FShellUI <> nil then
      FShellUI.SetActiveInput('');
  end
  else if ActionId = 'comm.tab' then
  begin
    if FCommunity <> nil then
    begin
      if (AInt < 0) or (AInt > 4) then Exit;
      FCommunity.Tab := AInt;
      FCommunity.Error := '';
      FCommunity.Info := '';
      if AInt = 3 then
        FCommunity.EnsurePublicFeed
      else if (AInt = 2) and FCommunity.LoggedIn then
        FCommunity.RefreshOnline;
      if FShellUI <> nil then
      begin
        FShellUI.SetActiveInput('');
        FShellUI.ResetCommunityScroll;
      end;
    end;
    ShellLayoutInputs;
    ShellRepaint;
  end
  else if ActionId = 'comm.mode' then
  begin
    if FCommunity <> nil then
    begin
      FCommunity.TokenMode := AInt = 1;
      FCommunity.Error := '';
    end;
    ShellLayoutInputs;
    ShellRepaint;
  end
  else if ActionId = 'comm.login.pwd' then
  begin
    if FCommunity <> nil then
      FCommunity.LoginPassword(Trim(EditCommUser.Text), EditCommPass.Text);
    EditCommPass.Text := '';
    ShellRepaint;
  end
  else if ActionId = 'comm.login.token' then
  begin
    if FCommunity <> nil then
      FCommunity.LoginToken(Trim(EditCommToken.Text));
    ShellRepaint;
  end
  else if ActionId = 'comm.loginprompt' then
  begin
    if FCommunity <> nil then
    begin
      FCommunity.Tab := 0;
      FCommunity.TokenMode := False;
      FCommunity.Error := '';
      FCommunity.OpenCenter;
    end;
    ShellLayoutInputs;
    ShellRepaint;
  end
  else if ActionId = 'comm.logout' then
  begin
    if FCommunity <> nil then
      FCommunity.Logout;
    if FShellUI <> nil then
      FShellUI.ResetCommunityScroll;
    EditShareTitle.Text := '';
    MemoShareText.Text := '';
    EditShareLink.Text := '';
    ShellLayoutInputs;
    ShellRepaint;
  end
  else if ActionId = 'comm.refresh' then
  begin
    if FCommunity <> nil then
    begin
      if FCommunity.Tab = 3 then
      begin
        FCommunity.FeedLoaded := False;
        FCommunity.EnsurePublicFeed;
      end
      else if FCommunity.Tab = 2 then
        FCommunity.RefreshOnline
      else if FCommunity.Tab = 1 then
      begin
        if FCommunity.LoggedIn then
          FCommunity.RefreshBootstrap
        else
          FCommunity.RefreshCurrent;
      end
      else
        FCommunity.RefreshCurrent;
    end;
    ShellRepaint;
  end
  else if ActionId = 'comm.thread' then
  begin
    if FCommunity <> nil then
    begin
      PID := AInt;
      PeerName := AStr;
      if PeerName = '' then
        for I := 0 to High(FCommunity.Threads) do
          if FCommunity.Threads[I].PeerId = PID then
          begin
            PeerName := FCommunity.Threads[I].Name;
            Break;
          end;
      FCommunity.OpenThread(PID, PeerName);
      if FShellUI <> nil then
        FShellUI.ResetCommunityScroll;
    end;
    ShellLayoutInputs;
    ShellRepaint;
  end
  else if ActionId = 'comm.selectuser' then
  begin
    if FCommunity <> nil then
      FCommunity.SelectUser(AInt);
    ShellLayoutInputs;
    ShellRepaint;
  end
  else if ActionId = 'comm.message' then
  begin
    if FCommunity <> nil then
    begin
      FCommunity.OpenConversation(AInt, AStr);
      if FShellUI <> nil then
        FShellUI.ResetCommunityScroll;
    end;
    ShellLayoutInputs;
    ShellRepaint;
  end
  else if ActionId = 'comm.addfriend' then
  begin
    if FCommunity <> nil then
      FCommunity.RequestFriend(AInt);
    ShellRepaint;
  end
  else if ActionId = 'comm.acceptfriend' then
  begin
    if FCommunity <> nil then
      FCommunity.RespondFriend(AInt, True);
    ShellRepaint;
  end
  else if ActionId = 'comm.rejectfriend' then
  begin
    if FCommunity <> nil then
      FCommunity.RespondFriend(AInt, False);
    ShellRepaint;
  end
  else if ActionId = 'comm.removefriend' then
  begin
    if (FCommunity <> nil) and
       (MessageDlg('移除好友', '确定移除这位好友吗？移除后将不能互发文件与推送卡片。', mtConfirmation,
         [mbYes, mbNo], 0) = mrYes) then
    begin
      if FCommunity.SelectedUserId = AInt then
        FCommunity.SelectedUserId := 0;
      FCommunity.RemoveFriend(AInt);
    end;
    ShellRepaint;
  end
  else if ActionId = 'comm.search' then
  begin
    if FCommunity <> nil then
    begin
      Q := Trim(EditCommSearch.Text);
      if Q = '' then
        FCommunity.ClearSearch
      else
        FCommunity.SearchUsers(Q);
      if FShellUI <> nil then
        FShellUI.ResetCommunityScroll;
    end;
    ShellRepaint;
  end
  else if ActionId = 'comm.clearsearch' then
  begin
    EditCommSearch.Text := '';
    if FCommunity <> nil then
      FCommunity.ClearSearch;
    if FShellUI <> nil then
      FShellUI.ResetCommunityScroll;
    ShellRepaint;
  end
  else if ActionId = 'comm.send' then
  begin
    if (FCommunity <> nil) and (MemoCommMsg <> nil) then
    begin
      U := Trim(MemoCommMsg.Lines.Text);
      if U <> '' then
      begin
        FCommunity.SendMessage(U);
        MemoCommMsg.Lines.Clear;
      end;
    end;
    ShellRepaint;
  end
  else if ActionId = 'comm.sendfile' then
  begin
    if (FCommunity <> nil) and FCommunity.LoggedIn and (FCommunity.ActiveRelation = 'friends') then
    begin
      OpenDlg := TOpenDialog.Create(nil);
      try
        OpenDlg.Title := '选择要发送给好友的文件（最大 20 MB）';
        OpenDlg.Filter := '所有文件 (*.*)|*.*';
        OpenDlg.Options := [ofFileMustExist, ofEnableSizing];
        if OpenDlg.Execute then
          FCommunity.SendFile(OpenDlg.FileName);
      finally
        OpenDlg.Free;
      end;
    end;
    ShellRepaint;
  end
  else if ActionId = 'comm.download' then
  begin
    if (FCommunity <> nil) and (AStr <> '') then
    begin
      FileName := '';
      for I := 0 to High(FCommunity.Messages) do
        if FCommunity.Messages[I].FileId = AStr then
        begin
          FileName := FCommunity.Messages[I].FileName;
          Break;
        end;
      FileId := AStr;
      FCommunity.DownloadFile(FileId, FileName);
    end;
    ShellRepaint;
  end
  else if ActionId = 'comm.pushcompose' then
  begin
    if FCommunity <> nil then
      FCommunity.PushCompose := not FCommunity.PushCompose;
    Self.SetFocus;
    ShellLayoutInputs;
    ShellRepaint;
  end
  else if ActionId = 'comm.pushcard' then
  begin
    if FCommunity <> nil then
    begin
      TitleV := Trim(EditShareTitle.Text);
      SumV := Trim(MemoShareText.Lines.Text);
      LinkV := Trim(EditShareLink.Text);
      if TitleV = '' then
      begin
        FCommunity.Error := '推送卡片需要填写标题。';
        FCommunity.Info := '';
      end
      else
      begin
        FCommunity.SendPushCard(TitleV, SumV, LinkV);
        EditShareTitle.Text := '';
        MemoShareText.Text := '';
        EditShareLink.Text := '';
      end;
    end;
    ShellRepaint;
  end
  else if ActionId = 'comm.agree' then
  begin
    if FCommunity <> nil then
      FCommunity.AcceptPushAgreement;
    ShellLayoutInputs;
    ShellRepaint;
  end
  else if ActionId = 'comm.push' then
  begin
    if FCommunity <> nil then
      FCommunity.SubmitPush(Trim(EditPushTitle.Text), Trim(MemoPushText.Lines.Text), '');
    ShellRepaint;
  end
  else if ActionId = 'comm.contact' then
  begin
    if FCommunity <> nil then
      FCommunity.SendContact(Trim(EditContactName.Text), Trim(EditContactEmail.Text),
        Trim(EditContactSubject.Text), Trim(MemoContactMsg.Lines.Text));
    ShellRepaint;
  end;
  if (ActionId <> '') and (FShellUI <> nil) then
    R := True;
end;

procedure TZStudioMainForm.PaintShellPaint(Sender: TObject);
begin
  if FShellClosing or (FShellUI = nil) or (PaintShell = nil) then
    Exit;
  try
    FShellUI.SetModel(@FShellModel);
    FShellUI.Paint(PaintShell.Canvas.Handle, PaintShell.ClientWidth, PaintShell.ClientHeight);
  except
    on E: Exception do
    begin
      try
        with TStringList.Create do
        begin
          Add(FormatDateTime('yyyy-mm-dd hh:nn:ss', Now) + ' paint error: ' + E.ClassName + ': ' + E.Message);
          SaveToFile(IncludeTrailingPathDelimiter(LocalAppDir) + 'paint-error.log');
          Free;
        end;
      except
      end;
    end;
  end;
end;

procedure TZStudioMainForm.PaintShellMouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
  if FShellClosing or (FShellUI = nil) then
    Exit;
  if Button = mbLeft then
  begin
    if (ActiveControl <> nil) and (ActiveControl <> EditSearch) then
      Self.SetFocus;
    FShellUI.MouseDown(X, Y);
  end;
end;

procedure TZStudioMainForm.PaintShellMouseMove(Sender: TObject; Shift: TShiftState;
  X, Y: Integer);
begin
  if (not FShellClosing) and (FShellUI <> nil) then
    FShellUI.MouseMove(X, Y);
end;

procedure TZStudioMainForm.PaintShellMouseUp(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
  if FShellClosing or (FShellUI = nil) then
    Exit;
  if Button = mbLeft then
  begin
    FShellUI.MouseUp(X, Y);
    ShellLayoutInputs;
    ShellRepaint;
  end;
end;

procedure TZStudioMainForm.TimerAnimTimer(Sender: TObject);
begin
  if FShellClosing or (FShellUI = nil) or (PaintShell = nil) then
    Exit;
  if (not Visible) or (WindowState = wsMinimized) then
    Exit;
  PaintShell.Repaint;
end;

procedure TZStudioMainForm.TimerCommunityTimer(Sender: TObject);
begin
  if FShellClosing or FSmokeMode then
    Exit;
  if FCommunity <> nil then
    FCommunity.Poll;
end;

procedure TZStudioMainForm.FormMouseWheel(Sender: TObject; Shift: TShiftState;
  WheelDelta: Integer; MousePos: TPoint; var Handled: Boolean);
var
  P: TPoint;
begin
  if FShellClosing or (FShellUI = nil) then
    Exit;
  P := Mouse.CursorPos;
  P := ScreenToClient(P);
  FShellUI.MouseWheel(P.X, P.Y, WheelDelta);
  Handled := True;
end;

procedure TZStudioMainForm.FormKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
var
  Idx: Integer;
begin
  if FShellClosing or (FShellUI = nil) then
    Exit;
  if Key = VK_ESCAPE then
  begin
    if (FCommunity <> nil) and FCommunity.Open then
    begin
      CloseCommunityCenter;
      Key := 0;
      Exit;
    end;
    if (ActiveControl = EditSearch) or (ActiveControl = EditCommUser) or
       (ActiveControl = EditCommPass) or (ActiveControl = EditCommToken) or
       (ActiveControl = MemoCommMsg) or (ActiveControl = EditPushTitle) or
       (ActiveControl = MemoPushText) or (ActiveControl = EditContactName) or
       (ActiveControl = EditContactEmail) or (ActiveControl = EditContactSubject) or
       (ActiveControl = MemoContactMsg) or (ActiveControl = EditCommSearch) or
       (ActiveControl = EditShareTitle) or (ActiveControl = MemoShareText) or
       (ActiveControl = EditShareLink) then
    begin
      Self.SetFocus;
      FShellUI.SetActiveInput('');
      Key := 0;
      Exit;
    end;
  end;
  if ActiveControl is TCustomEdit then
    Exit;
  if (FCommunity <> nil) and FCommunity.Open then
  begin
    if FShellUI.KeyDown(Key) then
      Key := 0;
    Exit;
  end;
  if (Key = VK_DOWN) or (Key = VK_UP) then
  begin
    if (FResults <> nil) and (FResults.Count > 0) then
    begin
      Idx := FSelectedIndex;
      if Key = VK_DOWN then
        Inc(Idx)
      else
        Dec(Idx);
      if Idx < 0 then
        Idx := 0;
      if Idx >= FResults.Count then
        Idx := FResults.Count - 1;
      if Idx <> FSelectedIndex then
      begin
        FSelectedIndex := Idx;
        GridResults.Row := Idx + 1;
        ShowSelected;
        FShellUI.ScrollListToIndex(Idx);
        FShellUI.ResetDetailScroll;
        ShellRepaint;
      end;
    end;
    Key := 0;
    Exit;
  end;
  if Key = VK_RETURN then
  begin
    if (FSelected <> nil) and (not FBusy) and BtnPrimary.Enabled then
      DoPrimary;
    Key := 0;
    Exit;
  end;
  if FShellUI.KeyDown(Key) then
    Key := 0;
end;

procedure TZStudioMainForm.ShellEditFocus(Sender: TObject);
var
  Id: string;
begin
  if FShellUI = nil then
    Exit;
  Id := '';
  if Sender = EditSearch then Id := 'search'
  else if Sender = EditCommUser then Id := 'comm.user'
  else if Sender = EditCommPass then Id := 'comm.pass'
  else if Sender = EditCommToken then Id := 'comm.token'
  else if Sender = MemoCommMsg then Id := 'comm.msg'
  else if Sender = EditPushTitle then Id := 'push.title'
  else if Sender = MemoPushText then Id := 'push.text'
  else if Sender = EditContactName then Id := 'contact.name'
  else if Sender = EditContactEmail then Id := 'contact.email'
  else if Sender = EditContactSubject then Id := 'contact.subject'
  else if Sender = MemoContactMsg then Id := 'contact.msg'
  else if Sender = EditCommSearch then Id := 'comm.search'
  else if Sender = EditShareTitle then Id := 'share.title'
  else if Sender = MemoShareText then Id := 'share.summary'
  else if Sender = EditShareLink then Id := 'share.link';
  if Id <> '' then
    FShellUI.SetActiveInput(Id);
end;

procedure TZStudioMainForm.ShellEditBlur(Sender: TObject);
begin
  { keep active input indicator until another edit or shell action takes over }
end;

procedure TZStudioMainForm.SearchEditChange(Sender: TObject);
begin
  if FSuppressSearchChange or FShellClosing then
    Exit;
  FSearchQuery := EditSearch.Text;
  ApplySearch;
  if FShellUI <> nil then
    FShellUI.ResetScroll;
  ShellRepaint;
end;

procedure TZStudioMainForm.SearchEditKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if Key = VK_ESCAPE then
  begin
    Self.SetFocus;
    if FShellUI <> nil then
      FShellUI.SetActiveInput('');
    Key := 0;
  end
  else if Key = VK_DOWN then
  begin
    Self.SetFocus;
    FormKeyDown(Self, Key, Shift);
    Key := 0;
  end;
end;

procedure TZStudioMainForm.ApplyTheme;
begin
  SetZTheme(FThemeLight);
  Color := GZPalette.Bg;
  PanelHeader.Color := GZPalette.Header;
  PanelToolbar.Color := GZPalette.Header;
  PanelContent.Color := GZPalette.Bg;
  PanelList.Color := GZPalette.Bg;
  PanelListTop.Color := GZPalette.Bg;
  PanelDetail.Color := GZPalette.Bg;
  PanelDetailHeader.Color := GZPalette.Bg;
  PanelGallery.Color := GZPalette.SurfaceAlt;
  PanelActions.Color := GZPalette.Bg;
  PanelTask.Color := GZPalette.SurfaceAlt;
  if PanelStartupSync <> nil then
  begin
    PanelStartupSync.Color := GZPalette.Bg;
    LblStartupTitle.Font.Color := GZPalette.Text;
    LblStartupSub.Font.Color := GZPalette.Muted;
  end;
  StyleStatusBar(StatusBar);

  LblBrand.Font.Color := GZPalette.Text;
  LblBrandSub.Font.Color := GZPalette.Muted;
  LblListTitle.Font.Color := GZPalette.Text;
  LblListHint.Font.Color := GZPalette.Muted;
  LblDetailKind.Font.Color := GZPalette.Accent;
  LblDetailTitle.Font.Color := GZPalette.Text;
  LblDetailSubtitle.Font.Color := GZPalette.Muted;
  LblGalleryTitle.Font.Color := GZPalette.Text;
  LblGalleryHint.Font.Color := GZPalette.Muted;
  LblTaskTitle.Font.Color := GZPalette.Text;
  LblTaskStage.Font.Color := GZPalette.Muted;
  LblTaskPercent.Font.Color := GZPalette.Text;
  StyleMemo(MemoDetail, GZPalette.SurfaceAlt);
  StyleGrid(GridResults, 1);
  GridResults.Color := GZPalette.Surface;
  GridResults.FixedColor := GZPalette.SurfaceAlt;
  ProgressTask.Color := GZPalette.Surface;
  if MiMenuTheme <> nil then
    if FThemeLight then
      MiMenuTheme.Caption := '切换到深色'
    else
      MiMenuTheme.Caption := '切换到浅色';
  if MiMenuSource <> nil then
    MiMenuSource.Caption := '下载源：' + IfThen(FDownloadSource = 'gitee', 'Gitee', 'GitHub');
  if FSettingsForm <> nil then
    FSettingsForm.RefreshTheme;
  if FWizardForm <> nil then
    FWizardForm.RefreshTheme;
  if FDepsForm <> nil then
    FDepsForm.RefreshTheme;
  if FAiForm <> nil then
    FAiForm.RefreshTheme;
  GridResults.Invalidate;
  MemoDetail.Invalidate;
  UpdateButtons;
  if FShellUI <> nil then
  begin
    ApplyShellEditTheme;
    ShellRepaint;
  end;
end;

function TZStudioMainForm.SyncRuntimeNow(Quiet: Boolean): Boolean;
var
  Base, Ver, Src, Err: string;
  C: TZStudioCounts;
begin
  Result := False;
  Base := Trim(GOptions.SiteBase);
  if Base = '' then
    Base := DefaultSiteBase;
  if FStore = nil then
    Exit;
  Result := SyncRuntimeData(Base, FDbFile, GOptions.Offline, C, Ver, Src, Err);
  if Result then
  begin
    FSmokeSyncOk := True;
    FSmokeRuntimeSource := Src;
    FSmokeDatasetVersion := Ver;
    if Src = 'cache' then
      FLastActivity := '已载入网站运行数据 ' + Ver + '（离线缓存）'
    else
      FLastActivity := '已从网站同步运行数据 ' + Ver;
  end
  else
  begin
    FSmokeSyncOk := False;
    FSmokeRuntimeSource := '';
    FLastActivity := '网站运行数据同步失败：' + Err;
    try
      FStore.LoadCounts(C);
    except
      FillChar(C, SizeOf(C), 0);
    end;
    if C.Repos > 0 then
      FLastActivity := '网站同步失败，沿用本机已有运行数据：' + Err
    else if FSmokeMode then
      FSmokeErrors.Add('runtime sync failed: ' + Err);
  end;
end;

procedure TZStudioMainForm.StartStartupSync;
var
  Base: string;
begin
  if FStartupSyncStarted or FStartupSyncing then
    Exit;
  FStartupSyncStarted := True;
  if (FStore = nil) or (Trim(FDbFile) = '') then
    Exit;
  Base := Trim(GOptions.SiteBase);
  if Base = '' then
    Base := DefaultSiteBase;
  FStartupSyncing := True;
  FBusy := True;
  FLastActivity := '正在从网站读取数据…';
  if PanelStartupSync <> nil then
  begin
    PanelStartupSync.Color := GZPalette.Bg;
    if PanelContent <> nil then
      PanelStartupSync.SetBounds(0, 0, PanelContent.ClientWidth, PanelContent.ClientHeight);
    PanelStartupSync.Visible := True;
    PanelStartupSync.BringToFront;
  end;
  if ShellHost <> nil then
    ShellHost.BringToFront;
  LblListHint.Caption := '正在从网站读取数据…';
  UpdateStatusText;
  UpdateButtons;
  FSyncThread := TZStartupSyncThread.Create(Base, FDbFile, GOptions.Offline);
  TimerPoll.Enabled := True;
  FSyncThread.Start;
end;

procedure TZStudioMainForm.FinishStartupSync;
var
  Ok, Found: Boolean;
  Src, Err, Ver, KeepKind, KeepId: string;
  C: TZStudioCounts;
begin
  if FSyncThread = nil then
    Exit;
  FSyncThread.WaitFor;
  Ok := FSyncThread.Success;
  Src := FSyncThread.SourceKind;
  Ver := FSyncThread.DatasetVersion;
  Err := FSyncThread.ErrorText;
  FreeAndNil(FSyncThread);
  FStartupSyncing := False;
  FBusy := False;
  if PanelStartupSync <> nil then
    PanelStartupSync.Visible := False;
  LblListHint.Caption := '深色加粗 = 已就绪 · 灰字 = 用途 · 点“类型 / 仓库”打开 GitHub / Gitee · 点表头排序';
  if Ok then
  begin
    FSmokeSyncOk := True;
    FSmokeRuntimeSource := Src;
    FSmokeDatasetVersion := Ver;
    if Src = 'cache' then
      FLastActivity := '已载入网站运行数据 ' + Ver + '（离线缓存）'
    else
      FLastActivity := '已从网站同步运行数据 ' + Ver;
  end
  else
  begin
    FSmokeSyncOk := False;
    FSmokeRuntimeSource := '';
    FLastActivity := '网站运行数据同步失败：' + Err;
    try
      FStore.LoadCounts(C);
    except
      FillChar(C, SizeOf(C), 0);
    end;
    if C.Repos > 0 then
      FLastActivity := '网站同步失败，沿用本机已有运行数据：' + Err
    else if FSmokeMode then
      FSmokeErrors.Add('runtime sync failed: ' + Err);
  end;
  RebuildCategories(KindCodeForIndex(FKindIndex));
  RefreshStats;
  KeepKind := '';
  KeepId := '';
  if FSelected <> nil then
  begin
    KeepKind := FSelected.Kind;
    KeepId := FSelected.Id;
  end;
  ApplySearch;
  if (KeepKind <> '') and (KeepId <> '') then
  begin
    SelectByKindId(KeepKind, KeepId, Found);
    if Found then
      ShowSelected;
  end;
  UpdateButtons;
  UpdateStatusText;
  BuildShellTicker;
  ShellRepaint;
end;

function TZStudioMainForm.CompareSearchRows(A, B: TSearchItem): Integer;
var
  SA, SB: string;
  EmptyA, EmptyB: Boolean;
begin
  if (A = nil) or (B = nil) then
    Exit(0);
  case FSortColumn of
    0:
      begin
        SA := A.Title;
        SB := B.Title;
      end;
    1:
      begin
        SA := SearchItemTypeRepoText(A);
        SB := SearchItemTypeRepoText(B);
      end;
  else
    begin
      SA := Trim(A.UpdatedAt);
      SB := Trim(B.UpdatedAt);
    end;
  end;
  if FSortColumn = 2 then
  begin
    EmptyA := SA = '';
    EmptyB := SB = '';
    if EmptyA and (not EmptyB) then
      Exit(1);
    if EmptyB and (not EmptyA) then
      Exit(-1);
  end;
  Result := AnsiCompareText(SA, SB);
  if Result = 0 then
    Result := AnsiCompareText(A.Title, B.Title);
  if not FSortAscending then
    Result := -Result;
end;

procedure TZStudioMainForm.SortResults;
var
  I, J: Integer;
  Cur, Prev: TSearchItem;
begin
  if (FResults = nil) or (FResults.Count < 2) then
    Exit;
  for I := 1 to FResults.Count - 1 do
  begin
    Cur := TSearchItem(FResults[I]);
    J := I - 1;
    while J >= 0 do
    begin
      Prev := TSearchItem(FResults[J]);
      if CompareSearchRows(Prev, Cur) <= 0 then
        Break;
      FResults[J + 1] := Prev;
      Dec(J);
    end;
    FResults[J + 1] := Cur;
  end;
end;

function TZStudioMainForm.GridHeaderText(ACol: Integer): string;
begin
  case ACol of
    0: Result := '名称 / 用途';
    1: Result := '类型 / 仓库';
    2: Result := '更新时间';
  else
    Result := '';
  end;
  if ACol = FSortColumn then
  begin
    if FSortAscending then
      Result := Result + ' ▲'
    else
      Result := Result + ' ▼';
  end;
end;

procedure TZStudioMainForm.UpdateStatusText;
var
  S: string;
begin
  S := FLastActivity;
  if S = '' then
    S := '就绪';
  S := S + '  ·  ' + IntToStr(FCountRepos) + ' 仓库 / ' + IntToStr(FCountDemos) + ' Demo / ' +
    IntToStr(FCountModels) + ' 模型 / ' + IntToStr(FCountKnowledge) + ' 知识 / ' +
    IntToStr(FCountProjects) + ' 项目 / ' + IntToStr(FCountUpdates) + ' 动态';
  StatusBar.SimpleText := S;
end;

procedure TZStudioMainForm.FormCreate(Sender: TObject);
var
  Imported, Skipped: Integer;
  Err: string;
begin
  FLoading := True;
  FUpdatingFilters := True;
  FStore := nil;
  FSelected := nil;
  FResults := nil;
  FTotal := 0;
  FSelectedIndex := -1;
  FKindIndex := 0;
  FCountRepos := 0;
  FCountDemos := 0;
  FCountModels := 0;
  FCountKnowledge := 0;
  FCountProjects := 0;
  FCountUpdates := 0;
  FBusy := False;
  FSharing := False;
  FWorker := nil;
  FWorkerJobId := 0;
  FSyncThread := nil;
  FStartupSyncing := False;
  FStartupSyncStarted := False;
  FSortColumn := 0;
  FSortAscending := True;
  FDepsLastTab := 0;
  FLastActivity := '就绪';
  FSettingsForm := nil;
  FWizardForm := nil;
  FDepsForm := nil;
  FAiForm := nil;
  FLastIntegrationOk := False;
  FLastShareOk := False;
  FLastShareRemote := False;
  FImages := TList.Create;
  FViewer := nil;
  FSmokeGalleryOk := False;
  FSmokeViewerOk := False;
  FCategories := TStringList.Create;
  FReadyCache := TStringList.Create;
  FSmokeErrors := TStringList.Create;
  FSmokeMode := (GOptions.Mode = zmSmoke);
  FSmokeFinished := False;
  FSmokeExitCode := 0;
  FSmokeStep := 0;
  FSmokeInTick := False;
  FSmokeShotDir := GOptions.ShotDir;
  FSmokeOutFile := GOptions.OutFile;
  FSmokeRepos := 0;
  FSmokeDemos := 0;
  FSmokeModels := 0;
  FSmokeKnowledge := 0;
  FSmokeProjects := 0;
  FSmokeUpdates := 0;
  FSmokeDefaultVisible := 0;
  FSmokeSearchTotal := 0;
  FSmokeSearchVisible := 0;
  FSmokeDetailOpened := False;
  FSmokeModelOpened := False;
  FSmokeKnowledgeOpened := False;
  FSmokeProjectOpened := False;
  FSmokeUpdateOpened := False;
  FSmokeSettingsOpened := False;
  FSmokeThemeToggled := False;
  FSmokeRunHintOk := False;
  FSmokeSourceToggled := False;
  FSmokeBundleHintOk := False;
  FSmokeWizardOpened := False;
  FSmokeIntegrateOk := False;
  FSmokeDepsOk := False;
  FSmokeCommunityOk := False;
  FSmokeRepoDir := '';
  FSmokeProjDir := '';
  FSmokeShareChecked := '';
  FSmokeTaskShotTaken := False;
  FSmokeStartupShotTaken := False;
  FSmokeSyncOk := False;
  FSmokeRuntimeSource := '';
  FSmokeDatasetVersion := '';
  FSmokeNameDescOk := False;
  FSmokeRepoMenuOk := False;
  FSmokeUpdatedAtOk := False;
  FSearchQuery := '';
  FRepoMenuGithub := '';
  FRepoMenuGitee := '';
  FShellClosing := False;
  FSuppressSearchChange := False;
  FToastText := '';
  FToastTone := 0;
  FToastTick := 0;
  FShellTickerBuilt := False;
  FShellRowsSrc := nil;
  FShellRowsN := -1;
  FShellDataGen := 0;
  FShellGalleryKey := '';
  SetLength(FShellGalleryFiles, 0);
  SetLength(FShellTicker, 0);

  FDownloadSource := LoadDownloadSource;
  if FDownloadSource = '' then
    FDownloadSource := 'github';
  if Trim(GPipMirrorChoice) = '' then
    GPipMirrorChoice := LoadPipMirrorPreference;
  if Trim(GTorchVariant) = '' then
    GTorchVariant := LoadTorchVariantPreference;
  if FSmokeMode then
    FThemeLight := True
  else
    FThemeLight := LowerCase(LoadThemePreference) <> 'dark';

  GridResults.ColCount := 3;
  GridResults.RowCount := 1;
  GridResults.Cells[0, 0] := '名称 / 用途';
  GridResults.Cells[1, 0] := '类型 / 仓库';
  GridResults.Cells[2, 0] := '更新时间';
  GridResults.DefaultRowHeight := 40;
  GridResults.RowHeights[0] := 32;
  GridResults.ColWidths[0] := 338;
  GridResults.ColWidths[1] := 164;
  GridResults.ColWidths[2] := 138;
  if MiMenuSource <> nil then
    MiMenuSource.Caption := '下载源：' + IfThen(FDownloadSource = 'gitee', 'Gitee', 'GitHub');
  if MiRepoGithub <> nil then
    MiRepoGithub.Enabled := False;
  if MiRepoGitee <> nil then
    MiRepoGitee.Enabled := False;

  FCommunity := TZCommunity.Create(@CommunityChanged);
  FillChar(FShellModel, SizeOf(FShellModel), 0);
  FShellModel.Community := FCommunity;
  FShellModel.Version := ZSTUDIO_UI_VERSION;
  FShellModel.ThemeLight := FThemeLight;
  FShellUI := TZShellUI.Create;
  FShellUI.OnAction := @ShellAction;
  FShellUI.OnNeedRepaint := @ShellRepaint;
  FShellUI.OnLayoutInputs := @ShellLayoutInputs;
  if TimerAnim <> nil then
  begin
    TimerAnim.Interval := 180;
    TimerAnim.Enabled := True;
  end;
  if TimerCommunity <> nil then
  begin
    TimerCommunity.Interval := 15000;
    TimerCommunity.Enabled := not FSmokeMode;
  end;
  ApplyShellEditTheme;
  if ShellHost <> nil then
  begin
    ShellHost.SetBounds(0, 0, ClientWidth, ClientHeight);
    ShellHost.BringToFront;
  end;
  ApplyTheme;

  try
    FDbFile := EnsureDatabase(GOptions);
    FStore := TZStudioStore.Create(FDbFile);
    FPaths := ResolvePaths(GOptions);
    if Trim(FPaths.KnowledgeRoot) <> '' then
      FStore.ImportKnowledgeDir(FPaths.KnowledgeRoot, Imported, Skipped, Err);
  except
    on E: Exception do
    begin
      FLastActivity := '数据库初始化失败：' + E.Message;
      if FSmokeMode then
        FSmokeErrors.Add('init: ' + E.Message);
    end;
  end;

  FLoading := False;
  FUpdatingFilters := False;
  RebuildCategories('');
  RefreshStats;
  GridResults.OnKeyUp := @GridResultsKeyUp;
end;

procedure TZStudioMainForm.FormShow(Sender: TObject);
begin
  ApplyTheme;
  LayoutDetail;
  if FSmokeMode then
    SetBounds(30, 24, 1340, 880);
  if ShellHost <> nil then
  begin
    ShellHost.SetBounds(0, 0, ClientWidth, ClientHeight);
    ShellHost.BringToFront;
    if PaintShell <> nil then
      PaintShell.Invalidate;
  end;
  if FStore <> nil then
  begin
    RefreshStats;
    StartStartupSync;
  end;
  BuildShellTicker;
  if FCommunity <> nil then
    FCommunity.RestoreSession;
  ShellRepaint;
  if FSmokeMode then
    StartSmoke;
end;

procedure TZStudioMainForm.FormDestroy(Sender: TObject);
begin
  FShellClosing := True;
  TimerAnim.Enabled := False;
  TimerPoll.Enabled := False;
  TimerSmoke.Enabled := False;
  if TimerCommunity <> nil then
    TimerCommunity.Enabled := False;
  if FShellUI <> nil then
    FreeAndNil(FShellUI);
  if FWorker <> nil then
  begin
    try
      FWorker.RequestCancel;
      FWorker.WaitFor;
    except
    end;
    FreeAndNil(FWorker);
  end;
  if FSyncThread <> nil then
  begin
    try
      FSyncThread.WaitFor;
    except
    end;
    FreeAndNil(FSyncThread);
  end;
  FreeAndNil(FSelected);
  if FViewer <> nil then
    FreeAndNil(FViewer);
  ClearGallery;
  FreeAndNil(FImages);
  if FResults <> nil then
  begin
    while FResults.Count > 0 do
    begin
      TObject(FResults[0]).Free;
      FResults.Delete(0);
    end;
    FreeAndNil(FResults);
  end;
  FreeAndNil(FStore);
  FreeAndNil(FCategories);
  FreeAndNil(FReadyCache);
  FreeAndNil(FSmokeErrors);
end;

procedure TZStudioMainForm.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  if FSmokeMode then
  begin
    CanClose := True;
    Exit;
  end;
  if FBusy and (FWorker <> nil) then
  begin
    if MessageDlg('后台任务仍在运行，确定退出 Z-Studio？', mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
    begin
      CanClose := False;
      Exit;
    end;
    FWorker.RequestCancel;
  end;
  CanClose := True;
end;

function TZStudioMainForm.KindCodeForIndex(Idx: Integer): string;
begin
  Result := KindCodeForIndexImpl(Idx);
end;

function TZStudioMainForm.KindLabel(const Kind: string): string;
begin
  Result := KindLabelImpl(Kind);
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
end;

function TZStudioMainForm.CurrentCategory: string;
begin
  Result := '';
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
  UpdateStatusText;
end;

procedure TZStudioMainForm.ApplySearch;
var
  K, Cat: string;
  I: Integer;
  It: TSearchItem;
begin
  Inc(FShellDataGen);
  if FLoading or (FStore = nil) then
    Exit;
  K := KindCodeForIndex(FKindIndex);
  Cat := CurrentCategory;
  if FResults <> nil then
  begin
    while FResults.Count > 0 do
    begin
      TObject(FResults[0]).Free;
      FResults.Delete(0);
    end;
    FreeAndNil(FResults);
  end;
  FUpdatingFilters := True;
  try
    FResults := FStore.Search(Trim(FSearchQuery), K, Cat, 300, FTotal);
  finally
    FUpdatingFilters := False;
  end;
  if FResults = nil then
  begin
    GridResults.RowCount := 1;
    FSelectedIndex := -1;
    ShowEmptyDetail;
    GridResults.Invalidate;
    ShellRepaint;
    Exit;
  end;
  SortResults;
  GridResults.RowCount := Max(1, FResults.Count + 1);
  for I := 0 to FResults.Count - 1 do
  begin
    It := TSearchItem(FResults[I]);
    GridResults.Cells[0, I + 1] := DisplayItemName(It);
    GridResults.Cells[1, I + 1] := SearchItemTypeRepoText(It);
    GridResults.Cells[2, I + 1] := DisplayUpdatedAt(It.UpdatedAt);
  end;
  GridResults.Invalidate;
  if FResults.Count > 0 then
  begin
    FSelectedIndex := 0;
    GridResults.Row := 1;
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
  UpdateStatusText;
  GridResults.Invalidate;
  ShellRepaint;
end;

function TZStudioMainForm.GalleryTile(Index: Integer): TImage;
begin
  case Index of
    0: Result := GalleryImage0;
    1: Result := GalleryImage1;
    2: Result := GalleryImage2;
    3: Result := GalleryImage3;
    4: Result := GalleryImage4;
    5: Result := GalleryImage5;
  else
    Result := nil;
  end;
end;

procedure TZStudioMainForm.ClearGallery;
var
  I: Integer;
  Img: TImage;
begin
  if FImages <> nil then
  begin
    while FImages.Count > 0 do
    begin
      TObject(FImages[0]).Free;
      FImages.Delete(0);
    end;
  end;
  for I := 0 to 5 do
  begin
    Img := GalleryTile(I);
    if Img <> nil then
    begin
      Img.Picture.Graphic := nil;
      Img.Tag := I;
      Img.Visible := False;
    end;
  end;
  if PanelGallery <> nil then
  begin
    PanelGallery.Visible := False;
    LblGalleryHint.Caption := '';
  end;
end;

procedure TZStudioMainForm.LoadImageInto(AImage: TImage; const AData: RawByteString);
var
  MS: TMemoryStream;
begin
  if AImage = nil then
    Exit;
  AImage.Picture.Graphic := nil;
  if Length(AData) = 0 then
    Exit;
  MS := TMemoryStream.Create;
  try
    MS.WriteBuffer(AData[1], Length(AData));
    MS.Position := 0;
    try
      AImage.Picture.LoadFromStream(MS);
    except
      AImage.Picture.Graphic := nil;
    end;
  finally
    MS.Free;
  end;
end;

procedure TZStudioMainForm.LoadGalleryForSelected;
var
  Tmp: TList;
  I, Count: Integer;
begin
  ClearGallery;
  if (FSelected = nil) or (FSelected.Kind <> 'demo') or (FStore = nil) or (FImages = nil) then
  begin
    LayoutDetail;
    Exit;
  end;
  Tmp := FStore.GetDemoImages(FSelected.Id);
  if Tmp <> nil then
  begin
    try
      while Tmp.Count > 0 do
      begin
        FImages.Add(Tmp[0]);
        Tmp.Delete(0);
      end;
    finally
      Tmp.Free;
    end;
  end;
  if FImages.Count = 0 then
  begin
    PanelGallery.Visible := False;
    LayoutDetail;
    Exit;
  end;
  Count := FImages.Count;
  if Count > 6 then
    Count := 6;
  for I := 0 to Count - 1 do
  begin
    if (Length(TZDemoImage(FImages[I]).Data) = 0) and (Trim(TZDemoImage(FImages[I]).Url) <> '') then
      TZDemoImage(FImages[I]).Data := RuntimeImageBytes(TZDemoImage(FImages[I]).Url);
    LoadImageInto(GalleryTile(I), TZDemoImage(FImages[I]).Data);
  end;
  PanelGallery.Visible := True;
  if FImages.Count > 6 then
    LblGalleryHint.Caption := Format('共 %d 张 · 当前显示前 6 张，点击任意图片查看全部', [FImages.Count])
  else
    LblGalleryHint.Caption := Format('共 %d 张 · 点击任意图片放大查看', [FImages.Count]);
  LayoutGallery;
  LayoutDetail;
end;

procedure TZStudioMainForm.LayoutGallery;
var
  I, Count, Cols, Rows, Gap, Left0, Top0, AvailW, TileW, TileH, Col, Row, RowCount, RowOffset, X, Y: Integer;
  Img: TImage;
begin
  if (PanelGallery = nil) or (not PanelGallery.Visible) then
    Exit;
  Count := 0;
  if FImages <> nil then
  begin
    Count := FImages.Count;
    if Count > 6 then
      Count := 6;
  end;
  if Count <= 0 then
    Exit;
  Left0 := 18;
  Top0 := 32;
  Gap := 8;
  AvailW := PanelGallery.ClientWidth - Left0 * 2;
  if Count <= 3 then
  begin
    Cols := Count;
    Rows := 1;
  end
  else
  begin
    Cols := 3;
    Rows := 2;
  end;
  TileW := (AvailW - Gap * (Cols - 1)) div Cols;
  TileH := (PanelGallery.ClientHeight - Top0 - 16 - Gap * (Rows - 1)) div Rows;
  if TileW < 80 then
    TileW := 80;
  if TileH < 70 then
    TileH := 70;
  for I := 0 to 5 do
  begin
    Img := GalleryTile(I);
    if Img = nil then
      Continue;
    if I < Count then
    begin
      Col := I mod Cols;
      Row := I div Cols;
      RowCount := Count - Row * Cols;
      if RowCount > Cols then
        RowCount := Cols;
      RowOffset := Left0;
      if RowCount < Cols then
        RowOffset := Left0 + ((Cols - RowCount) * (TileW + Gap)) div 2;
      X := RowOffset + Col * (TileW + Gap);
      Y := Top0 + Row * (TileH + Gap);
      Img.SetBounds(X, Y, TileW, TileH);
      Img.Tag := I;
      Img.Visible := True;
    end
    else
    begin
      Img.Visible := False;
      Img.Picture.Graphic := nil;
    end;
  end;
end;

procedure TZStudioMainForm.LayoutDetail;
var
  TopPos, H: Integer;
begin
  if (MemoDetail = nil) or (PanelDetail = nil) or (PanelActions = nil) then
    Exit;
  if PanelGallery.Visible then
    TopPos := PanelGallery.Top + PanelGallery.Height + 4
  else
    TopPos := PanelDetailHeader.Top + PanelDetailHeader.Height + 4;
  MemoDetail.Left := 16;
  MemoDetail.Width := PanelDetail.ClientWidth - 32;
  MemoDetail.Top := TopPos;
  H := PanelActions.Top - TopPos - 6;
  if H < 80 then
    H := 80;
  MemoDetail.Height := H;
end;

procedure TZStudioMainForm.FormResize(Sender: TObject);
begin
  if FLoading then
    Exit;
  if PanelGallery <> nil then
    LayoutGallery;
  if MemoDetail <> nil then
    LayoutDetail;
  if (PanelStartupSync <> nil) and PanelStartupSync.Visible and (PanelContent <> nil) then
    PanelStartupSync.SetBounds(0, 0, PanelContent.ClientWidth, PanelContent.ClientHeight);
  if ShellHost <> nil then
  begin
    ShellHost.SetBounds(0, 0, ClientWidth, ClientHeight);
    ShellHost.BringToFront;
    if PaintShell <> nil then
      PaintShell.Invalidate;
  end;
end;

procedure TZStudioMainForm.GalleryImageClick(Sender: TObject);
var
  Idx: Integer;
begin
  if not (Sender is TImage) then
    Exit;
  Idx := TImage(Sender).Tag;
  if (FImages <> nil) and (Idx >= 0) and (Idx < FImages.Count) then
    OpenViewer(Idx, True);
end;

procedure TZStudioMainForm.OpenViewer(AIndex: Integer; AModal: Boolean);
begin
  if (FImages = nil) or (FImages.Count = 0) then
    Exit;
  if AIndex < 0 then
    AIndex := 0;
  if AIndex >= FImages.Count then
    AIndex := FImages.Count - 1;
  if FViewer = nil then
    FViewer := TZImageViewerForm.Create(Self);
  if AModal then
  begin
    try
      FViewer.ShowFor(FDetailTitle, FImages, AIndex, True);
    finally
      FreeAndNil(FViewer);
    end;
  end
  else
  begin
    FViewer.ShowFor(FDetailTitle, FImages, AIndex, False);
    FViewer.BringToFront;
  end;
end;

procedure TZStudioMainForm.ShowEmptyDetail;
begin
  FreeAndNil(FSelected);
  FDetailKind := '条目详情';
  FDetailTitle := '没有匹配的条目';
  FDetailSubtitle := '调整关键词、类型或分类后重试。';
  FDetailStatus := '';
  FSelExePath := '';
  FSelRepoPath := '';
  FSelModelPath := '';
  FSelectedModelId := '';
  SetLength(FDlChannels, 0);
  LblDetailKind.Caption := FDetailKind;
  LblDetailTitle.Caption := FDetailTitle;
  LblDetailSubtitle.Caption := FDetailSubtitle;
  ClearGallery;
  LayoutDetail;
  MemoDetail.Text := '没有找到符合筛选条件的条目。' + sLineBreak + sLineBreak +
    '点击上方“刷新”按钮重新载入结果列表，或在右上角菜单中选择“同步站点数据”。';
  BtnPrimary.Enabled := False;
  BtnSecondary.Enabled := False;
  BtnOpenFolder.Enabled := False;
  BtnOpenUrl.Enabled := False;
  MiMenuShare.Enabled := False;
  LblRunNotice.Caption := '请选择左侧条目查看详情。';
  LblRunNotice.Font.Color := GZPalette.Muted;
  UpdateStatusText;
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
  UpdateDetail;
  GridResults.Invalidate;
  ShellRepaint;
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
  Ready: Boolean;
begin
  if Item = nil then
    Exit(False);
  if Item.Kind = 'demo' then
    Ready := Trim(ResolveDemoExe(Item.ExeRel, Item.ExeName, Item.RepoId, FPaths)) <> ''
  else if Item.Kind = 'repo' then
    Ready := DirectoryExists(RepoPathFor(Item.Id))
  else if Item.Kind = 'model' then
    Ready := DirectoryExists(ModelPathFor(Item.Id))
  else
    Ready := True;
  Result := Ready;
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

function TZStudioMainForm.LocalHintFor(Item: TSearchItem): string;
begin
  Result := '';
  if Item = nil then
    Exit('—');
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

function TZStudioMainForm.BuildDetailText(Item: TSearchItem): string;
var
  L: TStringList;
  Slash, I: Integer;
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
    end;
    Result := L.Text;
  finally
    L.Free;
  end;
end;

procedure TZStudioMainForm.UpdateDetail;
var
  Slash: Integer;
  TmpTitle, HintStr: string;
begin
  if FSelected = nil then
    Exit;
  FSelExePath := '';
  FSelRepoPath := RepoPathFor(FSelected.RepoId);
  FSelModelPath := ModelPathFor(FSelected.Id);
  FSelectedModelId := RecommendedModelFor(FSelected);
  HintStr := LocalHintFor(FSelected);
  FDetailStatus := HintStr;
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
    FDetailStatus := HintStr;
  end
  else
  begin
    FDetailKind := '知识 · ' + FSelected.Category;
    FDetailTitle := FSelected.Title;
    FDetailSubtitle := FSelected.Summary;
    FDetailStatus := HintStr;
  end;
  LblDetailKind.Caption := FDetailKind;
  LblDetailTitle.Caption := FDetailTitle;
  LblDetailSubtitle.Caption := FDetailSubtitle;
  LoadGalleryForSelected;
  MemoDetail.Text := BuildDetailText(FSelected);
  MemoDetail.SelStart := 0;
  MemoDetail.SelLength := 0;
  UpdateButtons;
  if FSelected.Kind = 'demo' then
  begin
    if FSelExePath <> '' then
      FLastActivity := '本机已就绪：' + FSelected.ExeRel
    else
      FLastActivity := '本机未找到可执行文件；点“一键运行”将后台下载仓库并自动定位或构建。';
  end
  else if FSelected.Kind = 'repo' then
  begin
    if DirectoryExists(FSelRepoPath) then
      FLastActivity := '本机仓库已下载：' + FSelected.Id
    else
      FLastActivity := '点“一键下载仓库”拉取到本机安装目录。';
  end
  else if FSelected.Kind = 'model' then
    FLastActivity := '目标目录：<模型目录>' + PathDelim + FSelected.Id
  else if FSelected.Kind = 'project' then
    FLastActivity := '点“打开项目页”查看能力详情；点“打开仓库”打开源码。'
  else if FSelected.Kind = 'update' then
    FLastActivity := '点“打开原文”在浏览器查看这条更新。'
  else
    FLastActivity := '按 Enter 或“复制正文”可带走当前知识。';
  UpdateStatusText;
end;

procedure TZStudioMainForm.UpdateButtons;
var
  Installed: Boolean;
  Notice: string;
  NoticeColor: TColor;
begin
  MiMenuShare.Enabled := (FSelected <> nil) and (not FBusy) and (not FSharing);
  if FSelected = nil then
  begin
    BtnPrimary.Enabled := False;
    BtnSecondary.Enabled := False;
    BtnOpenFolder.Enabled := False;
    BtnOpenUrl.Enabled := False;
    LblRunNotice.Caption := '请选择左侧条目查看详情。';
    LblRunNotice.Font.Color := GZPalette.Muted;
    Exit;
  end;
  BtnPrimary.Enabled := not FBusy;
  BtnSecondary.Enabled := not FBusy;
  BtnOpenUrl.Enabled := not FBusy;
  BtnOpenFolder.Enabled := False;
  BtnPrimary.Caption := '一键运行';
  BtnSecondary.Caption := '辅助操作';
  BtnOpenFolder.Caption := '打开目录';
  BtnOpenUrl.Caption := '打开链接';
  Notice := '';
  NoticeColor := GZPalette.Muted;

  if FSelected.Kind = 'demo' then
  begin
    BtnPrimary.Caption := '一键运行';
    if (FSelectedModelId <> '') and (not ModelReadyFor(FSelectedModelId)) then
    begin
      if FSelExePath <> '' then
        Notice := '需下载配套模型后才能运行：' + FSelectedModelId
      else
        Notice := '需下载后才能运行：将自动下载项目和配套模型，并准备环境。';
      NoticeColor := GZPalette.Warning;
    end
    else if FSelExePath <> '' then
    begin
      Notice := '已就绪，可直接一键运行。';
      NoticeColor := GZPalette.Success;
    end
    else
    begin
      Notice := '需下载后才能运行：点“一键运行”自动下载仓库、准备环境并启动。';
      NoticeColor := GZPalette.Warning;
    end;
    if FSelectedModelId <> '' then
      BtnSecondary.Caption := '下载模型'
    else
      BtnSecondary.Caption := '仅下载仓库';
    BtnSecondary.Enabled := (not FBusy) and (Trim(FSelected.RepoId) <> '');
    BtnOpenUrl.Caption := '打开仓库';
    BtnOpenUrl.Enabled := (not FBusy) and (Trim(FSelected.Url) <> '');
    if FSelExePath <> '' then
      BtnOpenFolder.Enabled := not FBusy
    else
      BtnOpenFolder.Enabled := (not FBusy) and DirectoryExists(FSelRepoPath);
  end
  else if FSelected.Kind = 'repo' then
  begin
    Installed := DirectoryExists(FSelRepoPath);
    if FSelectedModelId <> '' then
    begin
      if Installed then
        BtnPrimary.Caption := '更新+模型'
      else
        BtnPrimary.Caption := '项目+模型';
      BtnSecondary.Caption := '下载配套模型';
    end
    else
    begin
      if Installed then
        BtnPrimary.Caption := '更新仓库'
      else
        BtnPrimary.Caption := '一键下载仓库';
      BtnSecondary.Caption := '运行代表 Demo';
    end;
    BtnSecondary.Enabled := (not FBusy) and (Trim(FSelected.PrimaryDemoId) <> '');
    BtnOpenUrl.Caption := '打开仓库';
    BtnOpenUrl.Enabled := (not FBusy) and (Trim(FSelected.Url) <> '');
    BtnOpenFolder.Enabled := (not FBusy) and Installed;
    if Installed and (FSelectedModelId <> '') and (not ModelReadyFor(FSelectedModelId)) then
    begin
      Notice := '项目已下载，配套模型待下载；可点“项目+模型”一次完成。';
      NoticeColor := GZPalette.Warning;
    end
    else if Installed then
    begin
      Notice := '已下载到本机，可更新、打开目录或运行代表 Demo。';
      NoticeColor := GZPalette.Success;
    end
    else
    begin
      Notice := '需下载后才能运行：点“一键下载仓库”或“项目+模型”。';
      NoticeColor := GZPalette.Warning;
    end;
  end
  else if FSelected.Kind = 'model' then
  begin
    BtnPrimary.Caption := '一键下载模型';
    BtnSecondary.Caption := '复制命令';
    BtnOpenUrl.Caption := '打开模型页';
    BtnOpenUrl.Enabled := (not FBusy) and (Trim(FSelected.Url) <> '');
    BtnOpenFolder.Enabled := (not FBusy) and DirectoryExists(FSelModelPath);
    if DirectoryExists(FSelModelPath) then
    begin
      Notice := '模型已下载到本机。';
      NoticeColor := GZPalette.Success;
    end
    else
    begin
      Notice := '需下载模型：点“一键下载模型”从 ModelScope 拉取。';
      NoticeColor := GZPalette.Warning;
    end;
  end
  else if FSelected.Kind = 'knowledge' then
  begin
    BtnPrimary.Caption := '复制正文';
    BtnSecondary.Caption := '复制链接';
    BtnSecondary.Enabled := (not FBusy) and (Copy(Trim(FSelected.Url), 1, 4) = 'http');
    BtnOpenUrl.Caption := '打开来源';
    BtnOpenUrl.Enabled := (not FBusy) and (Copy(Trim(FSelected.Url), 1, 4) = 'http');
    Notice := '知识条目：可复制正文到剪贴板，或打开来源链接。';
  end
  else if FSelected.Kind = 'project' then
  begin
    BtnPrimary.Caption := '打开项目页';
    BtnPrimary.Enabled := (not FBusy) and (Copy(Trim(FSelected.Url), 1, 4) = 'http');
    BtnSecondary.Caption := '复制项目链接';
    BtnSecondary.Enabled := (not FBusy) and (Copy(Trim(FSelected.Url), 1, 4) = 'http');
    BtnOpenUrl.Caption := '打开仓库';
    BtnOpenUrl.Enabled := (not FBusy) and (Copy(Trim(FSelected.RepoUrl), 1, 4) = 'http');
    Notice := '站点项目：打开项目页查看能力与演示。';
  end
  else if FSelected.Kind = 'update' then
  begin
    BtnPrimary.Caption := '打开原文';
    BtnPrimary.Enabled := (not FBusy) and (Copy(Trim(FSelected.Url), 1, 4) = 'http');
    BtnSecondary.Caption := '复制摘要';
    BtnSecondary.Enabled := (not FBusy) and (Trim(FSelected.Summary) <> '');
    BtnOpenUrl.Caption := '复制链接';
    BtnOpenUrl.Enabled := (not FBusy) and (Copy(Trim(FSelected.Url), 1, 4) = 'http');
    Notice := '运营动态：打开原文或复制摘要与链接。';
  end;

  LblRunNotice.Caption := Notice;
  LblRunNotice.Font.Color := NoticeColor;
  if FSmokeMode then
  begin
    if (FSelected.Kind <> 'demo') or (Pos('需下载后才能运行', Notice) > 0) or (Pos('已就绪', Notice) > 0) then
      FSmokeRunHintOk := True;
    if (FSelected.Kind = 'repo') and (Pos('模型', Notice) > 0) then
      FSmokeBundleHintOk := True;
  end;
end;

procedure TZStudioMainForm.SetThemeLight(ALight: Boolean; Persist: Boolean);
begin
  FThemeLight := ALight;
  if Persist and (not FSmokeMode) then
  begin
    if FThemeLight then
      SaveThemePreference('light')
    else
      SaveThemePreference('dark');
  end;
  ApplyTheme;
end;

procedure TZStudioMainForm.ToggleTheme;
begin
  SetThemeLight(not FThemeLight, True);
  if FSmokeMode then
    FSmokeThemeToggled := True;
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
  if MiMenuSource <> nil then
    MiMenuSource.Caption := '下载源：' + IfThen(FDownloadSource = 'gitee', 'Gitee', 'GitHub');
  FSmokeSourceToggled := True;
  if FDownloadSource = 'gitee' then
    Notify('下载源已切换为 Gitee，优先从 Gitee 拉取项目和 ZIP', 1)
  else
    Notify('下载源已切换为 GitHub，优先从 GitHub 拉取项目', 1);
  if FSelected <> nil then
    UpdateDetail;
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
    if (It.Kind = Kind) and SameText(It.Id, Id) then
    begin
      FSelectedIndex := I;
      GridResults.Row := I + 1;
      ShowSelected;
      Found := True;
      Exit;
    end;
  end;
end;

procedure TZStudioMainForm.SetActivity(const Msg: string);
begin
  FLastActivity := Msg;
  UpdateStatusText;
end;

procedure TZStudioMainForm.Notify(const Msg: string; Kind: Integer);
var
  Tone: Integer;
begin
  FLastActivity := Msg;
  UpdateStatusText;
  if (Kind = 2) and (FSelected <> nil) then
    LblRunNotice.Caption := Msg;
  Tone := Kind;
  if Tone < 0 then
    Tone := 0;
  if Tone > 3 then
    Tone := 0;
  if Msg <> '' then
  begin
    FToastText := Msg;
    FToastTone := Tone;
    FToastTick := GetTickCount64;
  end;
  if FShellUI <> nil then
    ShellRepaint;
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
    UpdateButtons;
    Exit;
  end;
  StartWorker(TZStudioWorker.CreateDemo(Item.Id, Item.RepoId, Item.Url, Item.GiteeUrl,
    Item.ExeRel, Item.ExeName, FPaths, True, ModelId), 'demo-run', Item.Id, Item.RepoId);
end;

procedure TZStudioMainForm.DoPrimary;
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
  C: TZStudioCounts;
  KeepKind, KeepId: string;
  Found, Ok: Boolean;
begin
  if FBusy then
  begin
    Notify('后台任务运行中，完成后再同步网站数据。', 0);
    Exit;
  end;
  KeepKind := '';
  KeepId := '';
  if FSelected <> nil then
  begin
    KeepKind := FSelected.Kind;
    KeepId := FSelected.Id;
  end;
  Screen.Cursor := crHourGlass;
  try
    SetActivity('正在从网站同步运行数据（目录、截图索引、下载规则）…');
    Application.ProcessMessages;
    Ok := SyncRuntimeNow(True);
    if Ok then
    begin
      RefreshStats;
      ApplySearch;
      if (KeepKind <> '') and (KeepId <> '') then
      begin
        SelectByKindId(KeepKind, KeepId, Found);
        if Found then
          ShowSelected;
      end;
      FStore.LoadCounts(C);
      if FSmokeRuntimeSource = 'cache' then
        Notify(Format('运行数据同步未联网，已使用本机缓存：仓库 %d / Demo %d / 模型 %d / 截图 %d / 项目 %d / 动态 %d',
          [C.Repos, C.Demos, C.Models, C.Images, C.Projects, C.Updates]), 0)
      else
        Notify(Format('网站运行数据同步完成：仓库 %d / Demo %d / 模型 %d / 知识 %d / 截图 %d / 项目 %d / 动态 %d',
          [C.Repos, C.Demos, C.Models, C.Knowledge, C.Images, C.Projects, C.Updates]), 1);
      UpdateStatusText;
    end
    else
      Notify('网站运行数据同步失败：' + FLastActivity, 2);
  finally
    Screen.Cursor := crDefault;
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
  try
    Base := Trim(GOptions.SiteBase);
    if Base = '' then
      Base := DefaultSiteBase;
    if not Quiet then
    begin
      SetActivity('正在截取当前界面并生成分享页...');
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
    if Res.Ok and Res.Remote then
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
      if Res.Ok and Res.Remote then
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
  FTaskPercent := 0;
  FTaskLastPercent := 0;
  FTaskLastRateTick := 0;
  FTaskRatePct := 0;
  FTaskStage := '准备任务';
  FTaskDetail := EntityId;
  FTaskBytesDone := 0;
  FTaskBytesTotal := 0;
  FTaskCancelPending := False;
  FTaskStartTick := GetTickCount64;
  FTaskUpdatedTick := FTaskStartTick;
  if JobKind = 'model-download' then
    FTaskTitle := '下载模型 · ' + EntityId
  else if JobKind = 'repo-download' then
    FTaskTitle := '下载仓库 · ' + EntityId
  else if JobKind = 'bundle-download' then
    FTaskTitle := '下载项目 + 配套模型 · ' + EntityId
  else if JobKind = 'env-prepare' then
    FTaskTitle := '准备模型运行环境'
  else if JobKind = 'integrate-project' then
    FTaskTitle := '项目接入 · ' + EntityId
  else if JobKind = 'asset-download' then
    FTaskTitle := '下载依赖库 · ' + EntityId
  else if JobKind = 'project-env' then
    FTaskTitle := '准备项目独立环境 · ' + EntityId
  else
    FTaskTitle := '准备体验 · ' + EntityId;
  PanelTask.Visible := True;
  ProgressTask.Position := 0;
  LblTaskTitle.Caption := FTaskTitle;
  LblTaskStage.Caption := FTaskStage + ' · ' + FTaskDetail;
  LblTaskPercent.Caption := '0%';
  BtnCancelTask.Enabled := True;
  BtnCancelTask.Caption := '取消任务';
  FWorker.Start;
  TimerPoll.Enabled := True;
  UpdateButtons;
  SetActivity('后台任务进行中：' + EntityId + '（可继续浏览或搜索）');
  ShellRepaint;
  UpdateTaskUI;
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

procedure TZStudioMainForm.UpdateTaskUI;
var
  S: string;
begin
  S := FTaskStage;
  if FTaskDetail <> '' then
    S := S + ' · ' + FTaskDetail;
  LblTaskTitle.Caption := FTaskTitle;
  LblTaskStage.Caption := S;
  LblTaskPercent.Caption := IntToStr(FTaskPercent) + '%';
  ProgressTask.Position := FTaskPercent;
  if (FDepsForm <> nil) and FDepsForm.Visible then
    FDepsForm.UpdateTaskProgress(FTaskPercent, S);
  if (FShellUI <> nil) and (not FShellClosing) then
  begin
    FShellModel.Busy := FBusy;
    FShellModel.TaskTitle := FTaskTitle;
    FShellModel.TaskStage := S;
    FShellModel.TaskPercent := FTaskPercent;
    FShellModel.TaskCanCancel := FBusy and (FWorker <> nil) and (not FTaskCancelPending);
    if PaintShell <> nil then
      PaintShell.Invalidate;
  end;
end;

procedure TZStudioMainForm.TimerPollTimer(Sender: TObject);
var
  StageCode: Integer;
  StageText, Detail: string;
  B1, B2: Int64;
  UT, ST: UInt64;
  C: Boolean;
  InstRate: Double;
  Last: string;
begin
  if FSyncThread <> nil then
  begin
    if FSyncThread.Finished then
    begin
      FinishStartupSync;
      if FWorker = nil then
        TimerPoll.Enabled := False;
    end;
    Exit;
  end;
  if FWorker = nil then
  begin
    TimerPoll.Enabled := False;
    Exit;
  end;
  FWorker.Snapshot(StageCode, FTaskPercent, StageText, Detail, B1, B2, UT, ST, C);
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
    UpdateTaskUI;
end;

procedure TZStudioMainForm.WorkerFinished;
var
  Outcome: TJobOutcome;
  StatusText: string;
  KeepKind, KeepId: string;
  Found: Boolean;
  WasCancelled, WasIntegrate: Boolean;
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
  TimerPoll.Enabled := False;
  FBusy := False;
  FTaskCancelPending := False;
  PanelTask.Visible := False;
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
  if (FinishedKind = 'asset-download') or (FinishedKind = 'project-env') then
  begin
    if FDepsForm <> nil then
    begin
      FDepsForm.SetBusy(False);
      if Outcome.Success then
        FDepsForm.ShowTabResult(FDepsLastTab, True, Outcome.Message + IfThen(Outcome.Path <> '', ' · ' + Outcome.Path, ''))
      else
        FDepsForm.ShowTabResult(FDepsLastTab, False, Outcome.Message);
    end;
    if FSmokeMode then
      FSmokeDepsOk := Outcome.Success;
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
        if FSmokeMode then
          FSmokeIntegrateOk := True;
        if FWizardForm <> nil then
        begin
          FWizardForm.SetBusy(False);
          FWizardForm.ShowIntegrationResult(IntRes);
          FWizardForm.Show;
          FWizardForm.BringToFront;
        end;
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
      if FWizardForm <> nil then
      begin
        FWizardForm.SetBusy(False);
        FWizardForm.ShowErrorResult(Outcome.Message);
        if not WasCancelled then
        begin
          FWizardForm.Show;
          FWizardForm.BringToFront;
        end;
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
  ApplySearch;
  if (KeepKind <> '') and (KeepId <> '') then
  begin
    SelectByKindId(KeepKind, KeepId, Found);
    if Found then
      ShowSelected;
  end;
  UpdateButtons;
end;

{ Settings }

procedure TZStudioMainForm.EnsureSettingsForm;
begin
  if FSettingsForm = nil then
  begin
    FSettingsForm := TZSettingsForm.Create(Self);
    FSettingsForm.OnSaveRequested := @SettingsSaveRequested;
    FSettingsForm.OnPrepareEnvRequested := @SettingsPrepareEnvRequested;
  end;
  FSettingsForm.RefreshTheme;
end;

procedure TZStudioMainForm.OpenSettings;
begin
  EnsureSettingsForm;
  FSettingsForm.LoadFromPaths(FPaths);
  FSettingsForm.Show;
  FSettingsForm.BringToFront;
  if FSmokeMode then
    FSmokeSettingsOpened := True;
end;

procedure TZStudioMainForm.SettingsSaveRequested(Sender: TObject);
var
  NewPaths: TZStudioPaths;
  Imported, Skipped: Integer;
  Err: string;
begin
  if FSettingsForm = nil then
    Exit;
  NewPaths := FPaths;
  FSettingsForm.ApplyToPaths(NewPaths);
  FPaths := NewPaths;
  try
    SaveSettings(FPaths);
  except
    on E: Exception do
      Notify('保存设置失败：' + E.Message, 2);
  end;
  GPipMirrorChoice := FSettingsForm.SelectedPipMirrorKey;
  SavePipMirrorPreference(GPipMirrorChoice);
  if Trim(FPaths.KnowledgeRoot) <> '' then
    if FStore.ImportKnowledgeDir(FPaths.KnowledgeRoot, Imported, Skipped, Err) then
      SetActivity(Format('已导入本机知识 %d 篇（跳过 %d）', [Imported, Skipped]));
  FSettingsForm.Hide;
  RefreshStats;
  ApplySearch;
  Notify('设置已保存，路径立即生效。', 1);
end;

procedure TZStudioMainForm.SettingsPrepareEnvRequested(Sender: TObject);
begin
  if FSettingsForm <> nil then
    FSettingsForm.Hide;
  StartEnvWorker;
end;

{ Project integration wizard }

procedure TZStudioMainForm.EnsureWizardForm;
begin
  if FWizardForm = nil then
  begin
    FWizardForm := TZProjectWizardForm.Create(Self);
    FWizardForm.OnIntegrateRequested := @WizardIntegrateRequested;
  end;
  FWizardForm.RefreshTheme;
end;

procedure TZStudioMainForm.OpenWizard;
var
  All: TList;
  Total, I: Integer;
  Item: TSearchItem;
  Dir, DefName, DefProj, DefRepo, SelRepo, FirstDir: string;
  HasDirChoices: Boolean;
  Dirs, Names: TStringList;
  P: TZUserProject;
begin
  if FBusy then
  begin
    Notify('后台任务运行中，请等待完成或取消后再接入项目。', 0);
    Exit;
  end;
  EnsureWizardForm;
  HasDirChoices := False;
  FirstDir := '';
  Dirs := TStringList.Create;
  Names := TStringList.Create;
  try
    All := FStore.Search('', 'repo', '', 400, Total);
    try
      for I := 0 to All.Count - 1 do
      begin
        Item := TSearchItem(All[I]);
        Dir := RepoPathFor(Item.Id);
        if (Dir <> '') and DirectoryExists(Dir) then
        begin
          Dirs.Add(ExcludeTrailingPathDelimiter(Dir));
          Names.Add(PickText(Item.Title, Item.Id) + ' · ' + Item.Id);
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
  FWizardForm.SetRepoChoices(Dirs, Names);
  finally
    Dirs.Free;
    Names.Free;
  end;

  DefName := 'MyPascalApp';
  DefProj := '';
  DefRepo := '';
  if GetLatestUserProject(FStore.Db, P) and DirectoryExists(P.ProjectDir) then
  begin
    DefName := P.Name;
    DefProj := P.ProjectDir;
    if DirectoryExists(P.RepoDir) then
      DefRepo := P.RepoDir;
  end;
  if DefRepo = '' then
  begin
    SelRepo := '';
    if (FSelected <> nil) and (Trim(FSelected.RepoId) <> '') then
      SelRepo := FSelected.RepoId
    else if (FSelected <> nil) and (FSelected.Kind = 'repo') then
      SelRepo := FSelected.Id;
    if SelRepo <> '' then
    begin
      Dir := RepoPathFor(SelRepo);
      if (Dir <> '') and DirectoryExists(Dir) then
      begin
        DefRepo := ExcludeTrailingPathDelimiter(Dir);
        DefName := MakeProjectIdentHint(SelRepo);
      end;
    end;
  end;
  if (DefRepo = '') and HasDirChoices then
  begin
    DefRepo := FirstDir;
    DefName := MakeProjectIdentHint(ExtractFileName(ExcludeTrailingPathDelimiter(DefRepo)));
  end;
  if DefProj = '' then
    DefProj := IncludeTrailingPathDelimiter(LocalAppDir) + 'projects' + PathDelim + DefName;
  FWizardForm.ResetForm(DefName, DefProj, DefRepo);
  FWizardForm.Show;
  FWizardForm.BringToFront;
  FWizardForm.FocusName;
  if FSmokeMode then
    FSmokeWizardOpened := True;
  Notify('项目接入向导已打开：填写工程名与目录，选择已下载仓库后一键接入。', 0);
end;

procedure TZStudioMainForm.WizardIntegrateRequested(const AName, AProjectDir, ARepoDir: string);
var
  RepoId, RepoName, Dir, SelId: string;
  All: TList;
  Total, I: Integer;
  It: TSearchItem;
  Worker: TZStudioWorker;
begin
  if FBusy then
  begin
    if FWizardForm <> nil then
      FWizardForm.ShowErrorResult('已有后台任务正在运行，请等待完成或取消。');
    Exit;
  end;
  if ResolvePmmakeExe(FPaths) = '' then
  begin
    if FWizardForm <> nil then
      FWizardForm.ShowErrorResult('未找到 pmmake：请到“设置”指定 pmmake.exe 或先准备 PascalMake 工具。');
    Exit;
  end;
  RepoId := '';
  RepoName := ExtractFileName(ExcludeTrailingPathDelimiter(ARepoDir));
  All := FStore.Search('', 'repo', '', 400, Total);
  try
    for I := 0 to All.Count - 1 do
    begin
      It := TSearchItem(All[I]);
      SelId := It.Id;
      Dir := RepoPathFor(SelId);
      if (Dir <> '') and SameText(ExcludeTrailingPathDelimiter(ExpandFileName(Dir)),
        ExcludeTrailingPathDelimiter(ExpandFileName(ARepoDir))) then
      begin
        RepoId := SelId;
        RepoName := PickText(It.Title, SelId);
        Break;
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
  if RepoId = '' then
    RepoId := RepoName;
  if FWizardForm <> nil then
  begin
    FWizardForm.SetBusy(True);
    FWizardForm.SetStatusText('正在调用 pmmake 分析目录、写入相对引用并生成工程配置…');
  end;
  Worker := TZStudioWorker.CreateIntegrate(Trim(AName), Trim(AProjectDir), RepoId, RepoName,
    Trim(ARepoDir), FPaths);
  StartWorker(Worker, 'integrate-project', Trim(AName), '');
end;

{ Dependency center }

procedure TZStudioMainForm.EnsureDepsForm;
begin
  if FDepsForm = nil then
  begin
    FDepsForm := TZDepsForm.Create(Self);
    FDepsForm.OnDownloadAsset := @DepsDownloadAsset;
    FDepsForm.OnCreateEnv := @DepsCreateEnv;
    FDepsForm.OnDownloadUrl := @DepsDownloadUrl;
    FDepsForm.OnCancelTask := @DepsCancelTask;
  end;
  FDepsForm.RefreshTheme;
end;

procedure TZStudioMainForm.RefreshDepsProjects;
var
  All: TList;
  I, Total, J: Integer;
  Item: TSearchItem;
  Dir: string;
  Dup: Boolean;
  Paths: TStringList;
begin
  if (FDepsForm = nil) or (FStore = nil) then
    Exit;
  Paths := TStringList.Create;
  try
    All := FStore.Search('', '', '', 500, Total);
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
        for J := 0 to Paths.Count - 1 do
          if SameText(Paths[J], Dir) then
          begin
            Dup := True;
            Break;
          end;
        if not Dup then
          Paths.Add(Dir);
      end;
    finally
      while All.Count > 0 do
      begin
        TObject(All[0]).Free;
        All.Delete(0);
      end;
      All.Free;
    end;
    FDepsForm.SetProjects(Paths);
    if (FSelected <> nil) and (FSelected.RepoId <> '') and
      DirectoryExists(RepoPathFor(FSelected.RepoId)) then
      FDepsForm.SetCurrentProject(ExcludeTrailingPathDelimiter(RepoPathFor(FSelected.RepoId)))
    else if Paths.Count > 0 then
      FDepsForm.SetCurrentProject(Paths[0]);
  finally
    Paths.Free;
  end;
end;

procedure TZStudioMainForm.OpenDeps(InitialTab: Integer);
begin
  if FBusy then
    Notify('后台任务进行中，可在依赖库窗口查看或取消当前任务。', 0);
  EnsureDepsForm;
  RefreshDepsProjects;
  FDepsForm.SelectTab(InitialTab);
  FDepsForm.Show;
  FDepsForm.BringToFront;
end;

procedure TZStudioMainForm.DepsDownloadAsset(AssetIndex: Integer; ToProject: Boolean; const ProjectDir: string);
var
  Spec: TZDependencyAsset;
  Channels: TZDownloadChannels;
  DestDir, SiteBase: string;
  Worker: TZStudioWorker;
begin
  if FBusy then
  begin
    Notify('已有后台任务正在运行，请等待完成或点击“取消”。', 0);
    Exit;
  end;
  if (AssetIndex < 0) or (AssetIndex >= DependencyAssetCount) then
    Exit;
  Spec := DependencyAssetAt(AssetIndex);
  SiteBase := Trim(GOptions.SiteBase);
  if SiteBase = '' then
    SiteBase := 'https://zpascal.net';
  Channels := ResolveDependencyChannels(Spec, SiteBase);
  if Length(Channels) = 0 then
  begin
    FDepsForm.ShowErrorInActiveTab('当前依赖没有可用下载通道。');
    Exit;
  end;
  if ToProject and (Trim(ProjectDir) <> '') then
    DestDir := IncludeTrailingPathDelimiter(ExcludeTrailingPathDelimiter(ProjectDir)) + '.zstudio\deps'
  else
    DestDir := IncludeTrailingPathDelimiter(LocalAppDir) + 'deps\' + SafeFileComponent(Spec.Category) +
      PathDelim + SafeFileComponent(Spec.Platform);
  FDepsLastTab := 0;
  FDepsForm.SetBusy(True);
  FDepsForm.UpdateTaskProgress(0, '正在准备下载 ' + Spec.Title + ' …');
  Worker := TZStudioWorker.CreateAssetDownload(Channels, DestDir, 'auto');
  StartWorker(Worker, 'asset-download', Spec.Id, '');
end;

procedure TZStudioMainForm.DepsCreateEnv(const ProjectDir, PyVersion, TorchVariant: string; WithTorch: Boolean);
var
  Worker: TZStudioWorker;
  Variant: string;
begin
  if FBusy then
  begin
    Notify('已有后台任务正在运行，请等待完成或点击“取消”。', 0);
    Exit;
  end;
  Variant := NormalizeTorchVariant(TorchVariant);
  if Variant = '' then
    Variant := 'auto';
  FDepsLastTab := 1;
  FDepsForm.SetBusy(True);
  FDepsForm.UpdateTaskProgress(0, '正在为项目创建独立环境…');
  Worker := TZStudioWorker.CreateProjectEnv(ProjectDir, Trim(PyVersion), Variant, FPaths, True);
  StartWorker(Worker, 'project-env', ExtractFileName(ExcludeTrailingPathDelimiter(ProjectDir)), '');
end;

procedure TZStudioMainForm.DepsDownloadUrl(const Url: string; ToProject: Boolean; const ProjectDir: string);
var
  Raw, Rest, OneUrl, DestDir, SiteBase: string;
  P, J, K, N: Integer;
  Channels, OneChannels: TZDownloadChannels;
  Dup: Boolean;
  Worker: TZStudioWorker;
begin
  if FBusy then
  begin
    Notify('已有后台任务正在运行，请等待完成或点击“取消”。', 0);
    Exit;
  end;
  Raw := Trim(Url);
  if Raw = '' then
    Exit;
  SiteBase := Trim(GOptions.SiteBase);
  if SiteBase = '' then
    SiteBase := 'https://zpascal.net';
  SetLength(Channels, 0);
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
    FDepsForm.ShowErrorInActiveTab('没有可用的 URL。');
    Exit;
  end;
  if ToProject and (Trim(ProjectDir) <> '') then
    DestDir := IncludeTrailingPathDelimiter(ExcludeTrailingPathDelimiter(ProjectDir)) + '.zstudio\deps'
  else
    DestDir := IncludeTrailingPathDelimiter(LocalAppDir) + 'deps' + PathDelim + 'custom';
  FDepsLastTab := 2;
  FDepsForm.SetBusy(True);
  FDepsForm.UpdateTaskProgress(0, '正在准备下载自定义 URL…');
  Worker := TZStudioWorker.CreateAssetDownload(Channels, DestDir, 'auto');
  StartWorker(Worker, 'asset-download', 'custom-url', '');
end;

procedure TZStudioMainForm.DepsCancelTask(Sender: TObject);
begin
  if FWorker <> nil then
  begin
    FWorker.RequestCancel;
    FTaskCancelPending := True;
    BtnCancelTask.Caption := '正在取消…';
    BtnCancelTask.Enabled := False;
    if FDepsForm <> nil then
      FDepsForm.UpdateTaskProgress(FTaskPercent, '正在请求取消任务…');
  end;
end;

{ Button / menu event handlers }

procedure TZStudioMainForm.GridResultsClick(Sender: TObject);
begin
  if (GridResults.Row >= 1) and (FResults <> nil) and (GridResults.Row - 1 < FResults.Count) then
  begin
    if FSelectedIndex <> GridResults.Row - 1 then
    begin
      FSelectedIndex := GridResults.Row - 1;
      ShowSelected;
    end;
  end;
end;

procedure TZStudioMainForm.GridResultsMouseUp(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
var
  ACol, ARow: Integer;
begin
  if Button <> mbLeft then
    Exit;
  ACol := -1;
  ARow := -1;
  GridResults.MouseToCell(X, Y, ACol, ARow);
  if (ACol <> 1) or (ARow < 1) or (FResults = nil) or (ARow - 1 >= FResults.Count) then
    Exit;
  GridResults.Row := ARow;
  if FSelectedIndex <> ARow - 1 then
  begin
    FSelectedIndex := ARow - 1;
    ShowSelected;
  end;
  ShowRepoLinkMenu(TSearchItem(FResults[ARow - 1]), X, Y);
end;

procedure TZStudioMainForm.GridResultsDblClick(Sender: TObject);
begin
  GridResultsClick(Sender);
  if BtnPrimary.Enabled then
    DoPrimary;
end;

procedure TZStudioMainForm.GridResultsKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if (Key = VK_UP) or (Key = VK_DOWN) or (Key = VK_HOME) or (Key = VK_END) or (Key = VK_PRIOR) or (Key = VK_NEXT) then
    GridResultsClick(Sender);
end;

procedure TZStudioMainForm.GridResultsDrawCell(Sender: TObject; ACol, ARow: Integer;
  Rect: TRect; State: TGridDrawState);
var
  It: TSearchItem;
  S, Purpose: string;
  Ready, Selected: Boolean;
  Bg, Fg: TColor;
  R2, RLine: TRect;
  W: UnicodeString;
  Flags: Cardinal;
begin
  if ARow = 0 then
  begin
    GridResults.Canvas.Brush.Color := GZPalette.SurfaceAlt;
    GridResults.Canvas.FillRect(Rect);
    if ACol = FSortColumn then
      GridResults.Canvas.Font.Color := GZPalette.Accent
    else
      GridResults.Canvas.Font.Color := GZPalette.Text;
    GridResults.Canvas.Font.Name := 'Microsoft YaHei UI';
    GridResults.Canvas.Font.Style := [fsBold];
    S := GridHeaderText(ACol);
    R2 := Rect;
    InflateRect(R2, -10, 0);
    W := UTF8Decode(S);
    DrawTextW(GridResults.Canvas.Handle, PWideChar(W), Length(W), R2,
      DT_SINGLELINE or DT_VCENTER or DT_END_ELLIPSIS or DT_NOPREFIX or DT_LEFT);
    Exit;
  end;
  if (FResults = nil) or (ARow - 1 < 0) or (ARow - 1 >= FResults.Count) then
    Exit;
  It := TSearchItem(FResults[ARow - 1]);
  if It = nil then
    Exit;
  Selected := (ARow = GridResults.Row);
  Ready := (It.Kind = 'demo') and ItemReadyCached(It);
  if Selected then
    Bg := GZPalette.SelectionBg
  else if Odd(ARow - 1) then
    Bg := GZPalette.SurfaceAlt
  else
    Bg := GZPalette.Surface;
  if (It.Kind = 'demo') and (not Ready) and (not Selected) then
    Fg := GZPalette.Muted
  else
    Fg := GZPalette.Text;
  GridResults.Canvas.Brush.Color := Bg;
  GridResults.Canvas.FillRect(Rect);
  GridResults.Canvas.Font.Color := Fg;
  GridResults.Canvas.Font.Name := 'Microsoft YaHei UI';
  if GridResults.Canvas.Font.Size < ZFontSizeBody then
    GridResults.Canvas.Font.Size := ZFontSizeBody;
  if (Ready or Selected) then
    GridResults.Canvas.Font.Style := [fsBold]
  else
    GridResults.Canvas.Font.Style := [];
  if ACol = 0 then
  begin
    Purpose := DisplayItemPurpose(It);
    W := UTF8Decode(DisplayItemName(It));
    if Purpose <> '' then
    begin
      RLine := Rect;
      InflateRect(RLine, -10, 0);
      RLine.Top := Rect.Top + 3;
      RLine.Bottom := Rect.Top + 22;
      DrawTextW(GridResults.Canvas.Handle, PWideChar(W), Length(W), RLine,
        DT_SINGLELINE or DT_VCENTER or DT_END_ELLIPSIS or DT_NOPREFIX or DT_LEFT);
      GridResults.Canvas.Font.Size := ZFontSizeCaption;
      GridResults.Canvas.Font.Style := [];
      if not Selected then
        GridResults.Canvas.Font.Color := GZPalette.Muted;
      W := UTF8Decode(Purpose);
      RLine := Rect;
      InflateRect(RLine, -10, 0);
      RLine.Top := Rect.Top + 21;
      RLine.Bottom := Rect.Bottom - 2;
      DrawTextW(GridResults.Canvas.Handle, PWideChar(W), Length(W), RLine,
        DT_SINGLELINE or DT_VCENTER or DT_END_ELLIPSIS or DT_NOPREFIX or DT_LEFT);
    end
    else
    begin
      RLine := Rect;
      InflateRect(RLine, -10, 0);
      DrawTextW(GridResults.Canvas.Handle, PWideChar(W), Length(W), RLine,
        DT_SINGLELINE or DT_VCENTER or DT_END_ELLIPSIS or DT_NOPREFIX or DT_LEFT);
    end;
    Exit;
  end;
  case ACol of
    1:
      begin
        S := SearchItemTypeRepoText(It);
        if SearchItemHasRepoLink(It) then
          S := S + ' ▾';
      end;
  else
    S := DisplayUpdatedAt(It.UpdatedAt);
  end;
  R2 := Rect;
  InflateRect(R2, -10, 0);
  W := UTF8Decode(S);
  Flags := DT_SINGLELINE or DT_VCENTER or DT_END_ELLIPSIS or DT_NOPREFIX or DT_LEFT;
  DrawTextW(GridResults.Canvas.Handle, PWideChar(W), Length(W), R2, Flags);
end;

procedure TZStudioMainForm.GridResultsHeaderClick(Sender: TObject; IsColumn: Boolean; Index: Integer);
var
  I, J: Integer;
  It: TSearchItem;
begin
  if (not IsColumn) or (Index < 0) or (Index > 2) then
    Exit;
  if FBusy or FLoading or FUpdatingFilters or (FResults = nil) then
    Exit;
  if Index = FSortColumn then
    FSortAscending := not FSortAscending
  else
  begin
    FSortColumn := Index;
    FSortAscending := True;
  end;
  SortResults;
  GridResults.BeginUpdate;
  try
    GridResults.RowCount := Max(1, FResults.Count + 1);
    for I := 0 to FResults.Count - 1 do
    begin
      It := TSearchItem(FResults[I]);
      GridResults.Cells[0, I + 1] := DisplayItemName(It);
      GridResults.Cells[1, I + 1] := SearchItemTypeRepoText(It);
      GridResults.Cells[2, I + 1] := DisplayUpdatedAt(It.UpdatedAt);
    end;
    if FSelected <> nil then
    begin
      J := FResults.IndexOf(FSelected);
      if J >= 0 then
      begin
        FSelectedIndex := J;
        GridResults.Row := J + 1;
      end;
    end;
  finally
    GridResults.EndUpdate;
  end;
  GridResults.Invalidate;
end;

function TZStudioMainForm.FillRepoLinkMenu(Item: TSearchItem): Boolean;
var
  G, T: string;
begin
  Result := False;
  FRepoMenuGithub := '';
  FRepoMenuGitee := '';
  if Item <> nil then
  begin
    G := Trim(Item.RepoUrl);
    if Copy(G, 1, 4) = 'http' then
      FRepoMenuGithub := G;
    T := Trim(Item.GiteeUrl);
    if Copy(T, 1, 4) = 'http' then
      FRepoMenuGitee := T;
  end;
  if MiRepoGithub <> nil then
    MiRepoGithub.Enabled := FRepoMenuGithub <> '';
  if MiRepoGitee <> nil then
    MiRepoGitee.Enabled := FRepoMenuGitee <> '';
  Result := (FRepoMenuGithub <> '') or (FRepoMenuGitee <> '');
end;

procedure TZStudioMainForm.ShowRepoLinkMenu(Item: TSearchItem; X, Y: Integer);
var
  P: TPoint;
begin
  if not FillRepoLinkMenu(Item) then
  begin
    Notify('该条目没有可访问的 GitHub / Gitee 仓库。', 0);
    Exit;
  end;
  P.X := X;
  P.Y := Y;
  P := GridResults.ClientToScreen(P);
  PopupRepoMenu.Popup(P.X, P.Y);
end;

procedure TZStudioMainForm.BtnMainMenuClick(Sender: TObject);
var
  P: TPoint;
begin
  P.X := 0;
  P.Y := BtnMainMenu.Height;
  P := BtnMainMenu.ClientToScreen(P);
  PopupMainMenu.Popup(P.X, P.Y);
end;

procedure TZStudioMainForm.MiMenuShareClick(Sender: TObject);
begin
  DoShare(True, False);
end;

procedure TZStudioMainForm.MiMenuSettingsClick(Sender: TObject);
begin
  OpenSettings;
end;

procedure TZStudioMainForm.MiMenuSourceClick(Sender: TObject);
begin
  ToggleDownloadSource;
end;

procedure TZStudioMainForm.MiRepoGithubClick(Sender: TObject);
begin
  if FRepoMenuGithub = '' then
    Exit;
  if not OpenExternalUrl(FRepoMenuGithub) then
    Notify('无法打开 GitHub 仓库：' + FRepoMenuGithub, 2);
end;

procedure TZStudioMainForm.MiRepoGiteeClick(Sender: TObject);
begin
  if FRepoMenuGitee = '' then
    Exit;
  if not OpenExternalUrl(FRepoMenuGitee) then
    Notify('无法打开 Gitee 仓库：' + FRepoMenuGitee, 2);
end;

procedure TZStudioMainForm.BtnPrimaryClick(Sender: TObject);
begin
  DoPrimary;
end;

procedure TZStudioMainForm.BtnSecondaryClick(Sender: TObject);
begin
  DoSecondary;
end;

procedure TZStudioMainForm.BtnOpenFolderClick(Sender: TObject);
begin
  DoOpenFolder;
end;

procedure TZStudioMainForm.BtnOpenUrlClick(Sender: TObject);
begin
  DoOpenUrl;
end;

procedure TZStudioMainForm.BtnCancelTaskClick(Sender: TObject);
begin
  if FWorker <> nil then
  begin
    FWorker.RequestCancel;
    FTaskCancelPending := True;
    BtnCancelTask.Enabled := False;
    BtnCancelTask.Caption := '正在取消…';
    SetActivity('正在取消后台任务…');
  end;
end;

procedure TZStudioMainForm.MiRefreshClick(Sender: TObject);
begin
  RebuildCategories(KindCodeForIndex(FKindIndex));
  RefreshStats;
  ApplySearch;
  Notify('列表已刷新。', 1);
end;

procedure TZStudioMainForm.MiExitClick(Sender: TObject);
begin
  Close;
end;

procedure TZStudioMainForm.MiAiClick(Sender: TObject);
begin
  if FAiForm = nil then
    FAiForm := TZStudioAiForm.Create(Self);
  FAiForm.RefreshTheme;
  FAiForm.Show;
  FAiForm.BringToFront;
end;

procedure TZStudioMainForm.MiDepsClick(Sender: TObject);
begin
  OpenDeps(0);
end;

procedure TZStudioMainForm.MiWizardClick(Sender: TObject);
begin
  OpenWizard;
end;

procedure TZStudioMainForm.MiSyncClick(Sender: TObject);
begin
  DoSync;
end;

procedure TZStudioMainForm.MiPrepareEnvClick(Sender: TObject);
begin
  StartEnvWorker;
end;

procedure TZStudioMainForm.MiToggleThemeClick(Sender: TObject);
begin
  ToggleTheme;
end;

procedure TZStudioMainForm.MiAboutClick(Sender: TObject);
begin
  MessageDlg('Z-Studio ' + ZSTUDIO_UI_VERSION + sLineBreak +
    '标准 LCL 控件 + .lfm/.pas 双文件界面' + sLineBreak +
    '窗口、按钮、列表、设置、接入向导、依赖库中心均为可编辑窗体文件。',
    mtInformation, [mbOK], 0);
end;

{ Window capture / smoke }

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
  FSmokeStep := 0;
  TimerSmoke.Enabled := True;
end;

procedure TZStudioMainForm.SettleUI(AMs: Integer);
var
  EndTick: UInt64;
begin
  EndTick := GetTickCount64 + Cardinal(AMs);
  repeat
    Application.ProcessMessages;
    Sleep(15);
  until GetTickCount64 >= EndTick;
end;

function TZStudioMainForm.Shot(const FileName: string): Boolean;
var
  Path: string;
begin
  Result := False;
  if Trim(FSmokeShotDir) = '' then
    Exit;
  Path := IncludeTrailingPathDelimiter(FSmokeShotDir) + FileName;
  SettleUI(140);
  Result := CaptureWindowToFile(Handle, Path);
  if not Result then
    SmokeFail('screenshot failed: ' + FileName);
end;

function TZStudioMainForm.ShotWindow(AHandle: HWND; const FileName: string): Boolean;
var
  Path: string;
begin
  Result := False;
  if Trim(FSmokeShotDir) = '' then
    Exit;
  Path := IncludeTrailingPathDelimiter(FSmokeShotDir) + FileName;
  SettleUI(180);
  Result := CaptureWindowToFile(AHandle, Path);
  if not Result then
    SmokeFail('screenshot failed: ' + FileName);
end;

function TZStudioMainForm.ShotForm(AForm: TCustomForm; const FileName: string): Boolean;
var
  Path: string;
  Bmp: Graphics.TBitmap;
  Png: TPortableNetworkGraphic;
begin
  Result := False;
  if Trim(FSmokeShotDir) = '' then
    Exit;
  if AForm = nil then
  begin
    SmokeFail('screenshot failed: ' + FileName);
    Exit;
  end;
  Path := IncludeTrailingPathDelimiter(FSmokeShotDir) + FileName;
  SettleUI(200);
  Bmp := nil;
  try
    Bmp := AForm.GetFormImage;
    if (Bmp = nil) or (Bmp.Width < 8) or (Bmp.Height < 8) then
      Result := ShotWindow(AForm.Handle, FileName)
    else
    begin
      Png := TPortableNetworkGraphic.Create;
      try
        Png.Assign(Bmp);
        Png.SaveToFile(Path);
      finally
        Png.Free;
      end;
      Result := FileExists(Path);
    end;
  except
    Result := False;
  end;
  Bmp.Free;
  if (not Result) and (not FileExists(Path)) then
    SmokeFail('screenshot failed: ' + FileName);
end;

procedure TZStudioMainForm.SmokeFail(const Msg: string);
begin
  if FSmokeErrors <> nil then
    FSmokeErrors.Add(Msg);
end;

procedure TZStudioMainForm.SmokeGo(Step: Integer);
begin
  FSmokeStep := Step;
end;

procedure TZStudioMainForm.TimerSmokeTimer(Sender: TObject);
var
  FIdx: Integer;
  ItTmp: TSearchItem;
  SmokeBase, PmmakeFile: string;
  SmokeSaved: TZUserProject;
  FilesOk, DbOk: Boolean;
  ImgsTmp: TList;
  BestIdx, BestCount, ImgCnt: Integer;
  AiBmp: Graphics.TBitmap;
  AiPng: TPortableNetworkGraphic;
  AiShotPath: string;
  WaitStart: QWord;
begin
  if FSmokeInTick then
    Exit;
  FSmokeInTick := True;
  try
    case FSmokeStep of
      0:
        if FStartupSyncing then
        begin
          if (not FSmokeStartupShotTaken) and (Trim(FSmokeShotDir) <> '') then
          begin
            FSmokeStartupShotTaken := True;
            CaptureWindowToFile(Handle,
              IncludeTrailingPathDelimiter(FSmokeShotDir) + 'zstudio_startup_sync.png');
          end;
        end
        else
        begin
          SettleUI(250);
          if FStore = nil then
            SmokeFail('database not initialized');
          if (FStore <> nil) and (FResults = nil) then
            SmokeFail('search results missing');
          FSmokeDefaultVisible := 0;
          if FResults <> nil then
            FSmokeDefaultVisible := FResults.Count;
          if FSmokeDefaultVisible <= 0 then
            SmokeFail('default list is empty');
          if (BtnMainMenu = nil) or (PopupMainMenu = nil) or (PopupMainMenu.Items.Count < 7) then
            SmokeFail('header popup menu is incomplete');
          if (BtnRefresh = nil) or (BtnRefresh.Caption <> '刷新') then
            SmokeFail('toolbar refresh button missing');
          Shot('zstudio_main.png');
          SmokeGo(1);
        end;
      1:
        begin
          FSearchQuery := '语音';
          ApplySearch;
          FSmokeSearchTotal := FTotal;
          FSmokeSearchVisible := 0;
          if FResults <> nil then
            FSmokeSearchVisible := FResults.Count;
          if FSmokeSearchVisible <= 0 then
            SmokeFail('search returned no results');
          Shot('zstudio_search.png');
          FSearchQuery := '';
          SmokeGo(2);
        end;
      2:
        begin
          FUpdatingFilters := True;
          FKindIndex := 1;
          RebuildCategories(KindCodeForIndex(1));
          FUpdatingFilters := False;
          ApplySearch;
          BestIdx := -1;
          BestCount := 0;
          if FResults <> nil then
          begin
            for FIdx := 0 to FResults.Count - 1 do
            begin
              ItTmp := TSearchItem(FResults[FIdx]);
              if ItTmp.Kind <> 'demo' then
                Continue;
              if ItTmp.Id = 'chart-overview' then
              begin
                BestIdx := FIdx;
                Break;
              end;
              ImgsTmp := FStore.GetDemoImages(ItTmp.Id);
              ImgCnt := 0;
              if ImgsTmp <> nil then
              begin
                ImgCnt := ImgsTmp.Count;
                while ImgsTmp.Count > 0 do
                begin
                  TObject(ImgsTmp[0]).Free;
                  ImgsTmp.Delete(0);
                end;
                ImgsTmp.Free;
              end;
              if (ImgCnt >= 4) and (ImgCnt <= 6) and (BestIdx < 0) then
              begin
                BestIdx := FIdx;
                BestCount := ImgCnt;
                Break;
              end;
              if BestIdx < 0 then
              begin
                BestIdx := FIdx;
                BestCount := ImgCnt;
              end;
            end;
          end;
          FSmokeDetailOpened := (FResults <> nil) and (FResults.Count > 0);
          if BestIdx >= 0 then
          begin
            FSelectedIndex := BestIdx;
            GridResults.Row := BestIdx + 1;
            ShowSelected;
          end;
          FSmokeGalleryOk := PanelGallery.Visible and (FImages <> nil) and (FImages.Count >= 2) and
            (GalleryImage0.Picture.Graphic <> nil) and (GalleryImage1.Picture.Graphic <> nil);
          if not FSmokeGalleryOk then
            SmokeFail('demo preview gallery not displayed (online images)');
          Shot('zstudio_demos.png');
          if FSmokeGalleryOk then
          begin
            OpenViewer(0, False);
            SettleUI(320);
            FSmokeViewerOk := (FViewer <> nil) and FViewer.Visible and FViewer.HasPicture;
            if FSmokeViewerOk then
              ShotForm(FViewer, 'zstudio_image_viewer.png')
            else
              SmokeFail('demo image viewer not displayed (online image)');
            if FViewer <> nil then
            begin
              FViewer.Close;
              FreeAndNil(FViewer);
            end;
          end;
          { Also verify repository list and the "project + model" bundle state }
          FUpdatingFilters := True;
          FKindIndex := 2;
          RebuildCategories(KindCodeForIndex(2));
          FUpdatingFilters := False;
          ApplySearch;
          if (FResults <> nil) and (FResults.Count > 0) then
          begin
            for FIdx := 0 to FResults.Count - 1 do
            begin
              ItTmp := TSearchItem(FResults[FIdx]);
              if (not FSmokeRepoMenuOk) and FillRepoLinkMenu(ItTmp) then
                FSmokeRepoMenuOk := MiRepoGithub.Enabled or MiRepoGitee.Enabled;
              if (not FSmokeNameDescOk) and (DisplayItemPurpose(ItTmp) <> '') and
                 (UTF8Length(DisplayItemPurpose(ItTmp)) <= 32) and
                 (Pos('（', DisplayItemName(ItTmp)) = 0) and
                 (Pos('演示', SearchItemTypeRepoText(ItTmp)) = 0) and
                 (Pos('开源仓库', SearchItemTypeRepoText(ItTmp)) = 0) then
                FSmokeNameDescOk := True;
              if not FSmokeUpdatedAtOk then
                FSmokeUpdatedAtOk := Length(DisplayUpdatedAt(ItTmp.UpdatedAt)) >= 16;
              if FStore.RecommendedModelForRepo(ItTmp.RepoId) <> '' then
              begin
                FSelectedIndex := FIdx;
                GridResults.Row := FIdx + 1;
                ShowSelected;
                Break;
              end;
            end;
            if FSelectedModelId <> '' then
              FSmokeBundleHintOk := Pos('模型', LblRunNotice.Caption) > 0;
            Shot('zstudio_repos.png');
          end;
          if not FSmokeRepoMenuOk then
            SmokeFail('repository link popup menu has no link');
          if not FSmokeNameDescOk then
            SmokeFail('list text is not compact or purpose line missing');
          if not FSmokeUpdatedAtOk then
            SmokeFail('updated time does not include date and time');
          SmokeGo(3);
        end;
      3:
        begin
          FUpdatingFilters := True;
          FKindIndex := 3;
          RebuildCategories(KindCodeForIndex(3));
          FUpdatingFilters := False;
          ApplySearch;
          FSmokeModelOpened := (FResults <> nil) and (FResults.Count > 0);
          if not FSmokeModelOpened then
            SmokeFail('no model items');
          Shot('zstudio_models.png');
          SmokeGo(4);
        end;
      4:
        begin
          FUpdatingFilters := True;
          FKindIndex := 4;
          RebuildCategories(KindCodeForIndex(4));
          FUpdatingFilters := False;
          ApplySearch;
          FSmokeKnowledgeOpened := (FResults <> nil) and (FResults.Count > 0);
          if not FSmokeKnowledgeOpened then
            SmokeFail('no knowledge items');
          Shot('zstudio_knowledge.png');
          SmokeGo(5);
        end;
      5:
        begin
          FUpdatingFilters := True;
          FKindIndex := 5;
          RebuildCategories(KindCodeForIndex(5));
          FUpdatingFilters := False;
          ApplySearch;
          FSmokeProjectOpened := (FResults <> nil) and (FResults.Count > 0);
          if not FSmokeProjectOpened then
            SmokeFail('no site project items');
          Shot('zstudio_projects.png');
          SmokeGo(6);
        end;
      6:
        begin
          FUpdatingFilters := True;
          FKindIndex := 6;
          RebuildCategories(KindCodeForIndex(6));
          FUpdatingFilters := False;
          ApplySearch;
          FSmokeUpdateOpened := (FResults <> nil) and (FResults.Count > 0);
          if not FSmokeUpdateOpened then
            SmokeFail('no update items');
          Shot('zstudio_updates.png');
          SmokeGo(7);
        end;
      7:
        begin
          FUpdatingFilters := True;
          FKindIndex := 0;
          RebuildCategories('');
          FUpdatingFilters := False;
          ApplySearch;
          OpenSettings;
          FSmokeSettingsOpened := FSettingsForm <> nil;
          if FSmokeSettingsOpened then
            ShotForm(FSettingsForm, 'zstudio_settings.png');
          if FSettingsForm <> nil then
            FSettingsForm.Hide;
          try
            MiAiClick(nil);
          except
            on E: Exception do
              SmokeFail('AI assistant form failed: ' + E.Message);
          end;
          if FAiForm = nil then
            SmokeFail('AI assistant form missing')
          else
          begin
            if not FAiForm.Visible then
              SmokeFail('AI assistant form is not visible');
            FAiForm.BringToFront;
            Windows.SetForegroundWindow(FAiForm.Handle);
            SettleUI(300);
            if Trim(FSmokeShotDir) <> '' then
            begin
              AiShotPath := IncludeTrailingPathDelimiter(FSmokeShotDir) + 'zstudio_ai_mcp.png';
              AiBmp := FAiForm.GetFormImage;
              try
                AiPng := TPortableNetworkGraphic.Create;
                try
                  AiPng.Assign(AiBmp);
                  AiPng.SaveToFile(AiShotPath);
                finally
                  AiPng.Free;
                end;
              finally
                AiBmp.Free;
              end;
            end;
            FAiForm.Hide;
          end;
          SmokeGo(8);
        end;
      8:
        begin
          ToggleTheme;
          FSmokeThemeToggled := FThemeLight = False;
          Shot('zstudio_dark.png');
          ToggleTheme;
          SmokeGo(9);
        end;
      9:
        begin
          try
            OpenWizard;
          except
            on E: Exception do
              SmokeFail('OpenWizard failed: ' + E.Message);
          end;
          FSmokeWizardOpened := FWizardForm <> nil;
          try
            if FSmokeWizardOpened then
              ShotForm(FWizardForm, 'zstudio_wizard.png');
          except
            on E: Exception do
              SmokeFail('wizard shot failed: ' + E.Message);
          end;
          if FWizardForm <> nil then
            FWizardForm.Hide;
          SmokeGo(10);
        end;
      10:
        begin
          OpenDeps(0);
          FSmokeDepsOk := FDepsForm <> nil;
          if FSmokeDepsOk then
            ShotForm(FDepsForm, 'zstudio_deps_lingo.png');
          if FDepsForm <> nil then
            FDepsForm.SelectTab(1);
          SettleUI(150);
          if FDepsForm <> nil then
            ShotForm(FDepsForm, 'zstudio_deps_python.png');
          if FDepsForm <> nil then
            FDepsForm.SelectTab(2);
          SettleUI(150);
          if FDepsForm <> nil then
            ShotForm(FDepsForm, 'zstudio_deps_url.png');
          if FDepsForm <> nil then
            FDepsForm.Hide;
          SmokeGo(11);
        end;
      11:
        begin
          ToggleDownloadSource;
          FSmokeSourceToggled := Pos('Gitee', MiMenuSource.Caption) > 0;
          ToggleDownloadSource;
          if not FSmokeSourceToggled then
            SmokeFail('download source toggle failed');
          { One-click share in quiet mode: should always produce screenshot + text }
          DoShare(False, True);
          FSmokeShareChecked := FLastShareMessage;
          if not FLastShareOk then
            SmokeFail('one-click share failed');
          { Contact centre workspace: login card, public announcements/feed, contact form }
          OpenCommunityCenter(0);
          WaitStart := GetTickCount64;
          while ((GetTickCount64 - WaitStart) < 15000) and (FCommunity <> nil) and FCommunity.Busy do
            SettleUI(120);
          SettleUI(300);
          Shot('zstudio_community_login.png');
          if (FCommunity <> nil) and FCommunity.LoggedIn then
          begin
            if Length(FCommunity.Threads) > 0 then
            begin
              ShellAction('comm.thread', FCommunity.Threads[0].PeerId, FCommunity.Threads[0].Name);
              WaitStart := GetTickCount64;
              while ((GetTickCount64 - WaitStart) < 15000) and FCommunity.Busy do
                SettleUI(120);
              SettleUI(250);
            end;
            Shot('zstudio_community_messages.png');
            ShellAction('comm.tab', 1, '');
            if Length(FCommunity.IncomingRequests) > 0 then
              ShellAction('comm.selectuser', FCommunity.IncomingRequests[0].Id, '')
            else if Length(FCommunity.Friends) > 0 then
              ShellAction('comm.selectuser', FCommunity.Friends[0].Id, '');
            SettleUI(280);
            Shot('zstudio_community_friends.png');
            EditCommSearch.Text := 'zcoo';
            ShellAction('comm.search', 0, '');
            WaitStart := GetTickCount64;
            while ((GetTickCount64 - WaitStart) < 15000) and FCommunity.Busy do
              SettleUI(120);
            SettleUI(250);
            Shot('zstudio_community_search.png');
            ShellAction('comm.clearsearch', 0, '');
            SettleUI(120);
            ShellAction('comm.tab', 2, '');
            WaitStart := GetTickCount64;
            while ((GetTickCount64 - WaitStart) < 15000) and FCommunity.Busy do
              SettleUI(120);
            SettleUI(280);
            Shot('zstudio_community_online.png');
          end;
          ShellAction('comm.tab', 3, '');
          WaitStart := GetTickCount64;
          while ((GetTickCount64 - WaitStart) < 40000) and (FCommunity <> nil) and FCommunity.Busy do
            SettleUI(120);
          SettleUI(220);
          Shot('zstudio_community_feed.png');
          FSmokeCommunityOk := (FCommunity <> nil) and FCommunity.FeedLoaded and
            (Length(FCommunity.Feed) > 0);
          if not FSmokeCommunityOk then
            SmokeFail('community public feed not loaded from zpascal.net');
          ShellAction('comm.tab', 4, '');
          SettleUI(250);
          Shot('zstudio_community_contact.png');
          CloseCommunityCenter;
          SettleUI(150);
          SmokeGo(12);
        end;
      12:
        begin
          if not FSmokeRunHintOk then
            SmokeFail('run hint was not observed');
          { Prepare a real local repo + project and run the integration wizard }
          SmokeBase := IncludeTrailingPathDelimiter(GetTempDir) + 'zstudio29_smoke_' +
            FormatDateTime('yyyymmdd_hhnnss', Now);
          FSmokeRepoDir := IncludeTrailingPathDelimiter(SmokeBase) + 'SmokeRepo';
          FSmokeProjDir := IncludeTrailingPathDelimiter(SmokeBase) + 'SmokeApp';
          ForceDirectories(IncludeTrailingPathDelimiter(FSmokeRepoDir) + 'src');
          WriteRawTextFile(IncludeTrailingPathDelimiter(FSmokeRepoDir) + 'src' + PathDelim + 'SmokeMath.pas',
            'unit SmokeMath;' + #13#10 + '{$mode objfpc}{$H+}' + #13#10 + 'interface' + #13#10 +
            'function SmokeAdd(A, B: Integer): Integer;' + #13#10 + 'implementation' + #13#10 +
            'function SmokeAdd(A, B: Integer): Integer;' + #13#10 + 'begin' + #13#10 +
            '  Result := A + B;' + #13#10 + 'end;' + #13#10 + 'end.' + #13#10);
          WriteRawTextFile(IncludeTrailingPathDelimiter(FSmokeRepoDir) + 'src' + PathDelim + 'SmokeText.pas',
            'unit SmokeText;' + #13#10 + '{$mode objfpc}{$H+}' + #13#10 + 'interface' + #13#10 +
            'function SmokeHello: string;' + #13#10 + 'implementation' + #13#10 +
            'function SmokeHello: string;' + #13#10 + 'begin' + #13#10 +
            '  Result := ''Hello from SmokeRepo'';' + #13#10 + 'end;' + #13#10 + 'end.' + #13#10);
          OpenWizard;
          if FWizardForm <> nil then
          begin
            FWizardForm.ResetForm('SmokeApp29', ExcludeTrailingPathDelimiter(FSmokeProjDir),
              ExcludeTrailingPathDelimiter(FSmokeRepoDir));
            FWizardForm.Show;
            FWizardForm.BringToFront;
            ShotForm(FWizardForm, 'zstudio_integrate_wizard.png');
          end;
          FSmokeWizardOpened := FWizardForm <> nil;
          if ResolvePmmakeExe(FPaths) = '' then
          begin
            SmokeFail('pmmake not found for integration smoke');
            TimerSmoke.Enabled := False;
            WriteSmokeResult;
            Close;
          end
          else
          begin
            WizardIntegrateRequested('SmokeApp29', ExcludeTrailingPathDelimiter(FSmokeProjDir),
              ExcludeTrailingPathDelimiter(FSmokeRepoDir));
            FSmokeTaskShotTaken := False;
            SmokeGo(13);
          end;
        end;
      13:
        begin
          if FBusy then
          begin
            UpdateTaskUI;
            if (not FSmokeTaskShotTaken) and PanelTask.Visible then
            begin
              FSmokeTaskShotTaken := True;
              Shot('zstudio_task.png');
            end;
          end
          else
          begin
            PmmakeFile := IncludeTrailingPathDelimiter(FLastIntegration.ProjectDir) + 'pmmake.pms';
            FilesOk := FLastIntegrationOk and FileExists(PmmakeFile) and
              (Pos('.lpi', FLastIntegration.GeneratedFiles) > 0);
            DbOk := GetUserProjectByDir(FStore.Db, FLastIntegration.ProjectDir, SmokeSaved) and
              (Trim(SmokeSaved.RepoName) <> '');
            FSmokeIntegrateOk := FilesOk and DbOk;
            if not FSmokeIntegrateOk then
              SmokeFail('project integration failed: files=' + BoolToStr(FilesOk, True) +
                ' db=' + BoolToStr(DbOk, True) + ' msg=' + FLastIntegration.Message);
            if (FWizardForm <> nil) and FWizardForm.Visible then
              ShotForm(FWizardForm, 'zstudio_integrate_result.png');
            if FWizardForm <> nil then
              FWizardForm.Hide;
            SmokeGo(14);
          end;
        end;
      14:
        begin
          TimerSmoke.Enabled := False;
          WriteSmokeResult;
          Close;
        end;
    else
      begin
        TimerSmoke.Enabled := False;
        WriteSmokeResult;
        Close;
      end;
    end;
  except
    on E: Exception do
    begin
      SmokeFail('exception at step ' + IntToStr(FSmokeStep) + ': ' + E.Message);
      TimerSmoke.Enabled := False;
      WriteSmokeResult;
      Close;
    end;
  end;
  FSmokeInTick := False;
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
    Obj.Add('version', ZSTUDIO_UI_VERSION);
    Obj.Add('ui_toolkit', 'LCL .lfm host + GDI+ rendered shell');
    Obj.Add('repo_count', FSmokeRepos);
    Obj.Add('demo_count', FSmokeDemos);
    Obj.Add('model_count', FSmokeModels);
    Obj.Add('knowledge_count', FSmokeKnowledge);
    Obj.Add('project_count', FSmokeProjects);
    Obj.Add('update_count', FSmokeUpdates);
    Obj.Add('data_source', 'website-bootstrap');
    Obj.Add('runtime_sync_ok', FSmokeSyncOk);
    Obj.Add('runtime_source', StrToU8(FSmokeRuntimeSource));
    Obj.Add('dataset_version', StrToU8(FSmokeDatasetVersion));
    Obj.Add('download_packages', RuntimePackagesCount);
    Obj.Add('dependency_assets', RuntimeDependencyAssetsCount);
    if FStore <> nil then
      Obj.Add('remote_image_count', StrToU8(FStore.GetMeta('image_count')))
    else
      Obj.Add('remote_image_count', '');
    Obj.Add('default_visible', FSmokeDefaultVisible);
    Obj.Add('search_voice_total', FSmokeSearchTotal);
    Obj.Add('search_voice_visible', FSmokeSearchVisible);
    Obj.Add('detail_opened', FSmokeDetailOpened);
    Obj.Add('demo_gallery_ok', FSmokeGalleryOk);
    Obj.Add('demo_gallery_count', FImages.Count);
    Obj.Add('image_viewer_ok', FSmokeViewerOk);
    Obj.Add('model_opened', FSmokeModelOpened);
    Obj.Add('knowledge_opened', FSmokeKnowledgeOpened);
    Obj.Add('site_project_opened', FSmokeProjectOpened);
    Obj.Add('site_update_opened', FSmokeUpdateOpened);
    Obj.Add('settings_opened', FSmokeSettingsOpened);
    Obj.Add('theme_toggled', FSmokeThemeToggled);
    Obj.Add('run_hint_ok', FSmokeRunHintOk);
    Obj.Add('bundle_model_hint', FSmokeBundleHintOk);
    Obj.Add('name_description_ok', FSmokeNameDescOk);
    Obj.Add('repo_link_menu_ok', FSmokeRepoMenuOk);
    Obj.Add('updated_at_with_time', FSmokeUpdatedAtOk);
    Obj.Add('source_toggled', FSmokeSourceToggled);
    Obj.Add('share_ok', FLastShareOk);
    Obj.Add('share_remote', FLastShareRemote);
    Obj.Add('integrate_wizard_opened', FSmokeWizardOpened);
    Obj.Add('integrate_ok', FSmokeIntegrateOk);
    Obj.Add('deps_center_opened', FSmokeDepsOk);
    Obj.Add('community_center_ok', FSmokeCommunityOk);
    if FLastShareError <> '' then
      Obj.Add('share_error', StrToU8(FLastShareError));
    ErrArr := TJSONArray.Create;
    for I := 0 to FSmokeErrors.Count - 1 do
      ErrArr.Add(StrToU8(FSmokeErrors[I]));
    Obj.Add('errors', ErrArr);
    if Trim(FSmokeOutFile) <> '' then
    begin
      ForceDirectories(ExtractFileDir(FSmokeOutFile));
      WriteRawTextFile(FSmokeOutFile, U8ToStr(Obj.AsJSON));
    end;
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
