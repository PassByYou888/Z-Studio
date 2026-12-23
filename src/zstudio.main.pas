unit ZStudio.Main;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, ExtCtrls, StdCtrls, ComCtrls,
  Dialogs, Clipbrd, Windows, fpjson,
  ZStudio.Config, ZStudio.Util, ZStudio.Store, ZStudio.Engine, ZStudio.Settings, ZStudio.Online;

type
  TZStudioMainForm = class(TForm)
    pnlHeader: TPanel;
    lblBrand: TLabel;
    lblTagline: TLabel;
    lblStats: TLabel;
    lblHeaderNote: TLabel;
    pnlSearch: TPanel;
    lblSearch: TLabel;
    edtSearch: TEdit;
    cbKind: TComboBox;
    cbCategory: TComboBox;
    btnSearch: TButton;
    btnReset: TButton;
    btnSync: TButton;
    btnSettings: TButton;
    pnlStatus: TPanel;
    lblStatus: TLabel;
    lblHint: TLabel;
    pnlBody: TPanel;
    pnlList: TPanel;
    lblListCaption: TLabel;
    lvResults: TListView;
    pnlDetail: TPanel;
    pnlDetailHead: TPanel;
    lblDetailKind: TLabel;
    imgPreview: TImage;
    lblDetailTitle: TLabel;
    lblDetailSubtitle: TLabel;
    pnlActions: TPanel;
    btnPrimary: TButton;
    btnSecondary: TButton;
    btnOpenFolder: TButton;
    btnOpenUrl: TButton;
    lblActivity: TLabel;
    memoDetail: TMemo;
    tmrPoll: TTimer;
    tmrAuto: TTimer;
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure edtSearchChange(Sender: TObject);
    procedure cbKindChange(Sender: TObject);
    procedure cbCategoryChange(Sender: TObject);
    procedure btnSearchClick(Sender: TObject);
    procedure btnResetClick(Sender: TObject);
    procedure btnSyncClick(Sender: TObject);
    procedure btnSettingsClick(Sender: TObject);
    procedure lvResultsSelectItem(Sender: TObject; Item: TListItem; Selected: Boolean);
    procedure btnPrimaryClick(Sender: TObject);
    procedure btnSecondaryClick(Sender: TObject);
    procedure btnOpenFolderClick(Sender: TObject);
    procedure btnOpenUrlClick(Sender: TObject);
    procedure tmrPollTimer(Sender: TObject);
    procedure tmrAutoTimer(Sender: TObject);
  private
    FStore: TZStudioStore;
    FDbFile: string;
    FPaths: TZStudioPaths;
    FResults: TList;
    FSelected: TSearchItem;
    FTotal: Integer;
    FLoading: Boolean;
    FBusy: Boolean;
    FWorker: TZStudioWorker;
    FWorkerJobId: Int64;
    FWorkerLogFile: string;
    FWorkerJobKind: string;
    FWorkerEntityId: string;
    FWorkerRelatedRepo: string;
    FSelExePath: string;
    FSelRepoPath: string;
    FSelModelPath: string;
    // Smoke automation state.
    FSmokeMode: Boolean;
    FSmokeFinished: Boolean;
    FSmokeExitCode: Integer;
    FSmokeShotDir: string;
    FSmokeOutFile: string;
    FSmokeStep: Integer;
    FSmokeInTick: Boolean;
    FSmokeErrors: TStringList;
    FSmokeRepos: Integer;
    FSmokeDemos: Integer;
    FSmokeModels: Integer;
    FSmokeKnowledge: Integer;
    FSmokeProjects: Integer;
    FSmokeUpdates: Integer;
    FSmokeDefaultVisible: Integer;
    FSmokeSearchTotal: Integer;
    FSmokeSearchVisible: Integer;
    FSmokeDetailOpened: Boolean;
    FSmokeModelOpened: Boolean;
    FSmokeKnowledgeOpened: Boolean;
    FSmokeProjectOpened: Boolean;
    FSmokeUpdateOpened: Boolean;
    procedure RebuildCategories(const Kind: string);
    procedure RefreshStats;
    procedure ApplySearch;
    procedure ShowEmptyDetail;
    procedure ShowSelected;
    procedure UpdateDetail;
    procedure UpdateButtons;
    function BuildDetailText(Item: TSearchItem): string;
    function KindCode(const Kind: string): string;
    function CurrentCategory: string;
    function LocalHintFor(Item: TSearchItem): string;
    function RepoPathFor(const RepoId: string): string;
    function ModelPathFor(const ModelId: string): string;
    procedure LaunchOrQueueDemo(Item: TSearchItem);
    procedure StartRepoWorker(const RepoId, RepoUrl, GiteeUrl: string; Force: Boolean);
    procedure StartModelWorker(const ModelId, IncludePattern: string);
    procedure StartWorker(Worker: TZStudioWorker; const JobKind, EntityId, RelatedRepo: string);
    procedure WorkerFinished;
    procedure SetActivity(const Msg: string);
    procedure CopyText(const BodyText, Confirm: string);
    procedure SelectByKindId(const Kind, Id: string; out Found: Boolean);
    function CaptureWindowToFile(AHandle: HWND; const FileName: string): Boolean;
    procedure StartSmoke;
    procedure WriteSmokeResult;
    procedure SettleUI;
  public
    property SmokeFinished: Boolean read FSmokeFinished;
    property SmokeExitCode: Integer read FSmokeExitCode;
  end;

var
  frmMain: TZStudioMainForm;

implementation

{$R *.lfm}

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
        if Length(L) > 120 then
          L := Copy(L, 1, 120) + '...';
        Exit(L);
      end;
    end;
  finally
    Lines.Free;
  end;
end;

procedure TZStudioMainForm.FormCreate(Sender: TObject);
var
  Imported, Skipped: Integer;
  Err: string;
begin
  FLoading := True;
  FSmokeMode := GOptions.Mode = zmSmoke;
  FSmokeErrors := TStringList.Create;
  FSmokeStep := 0;
  FSmokeFinished := False;
  FSmokeExitCode := 0;
  FSmokeProjectOpened := False;
  FSmokeUpdateOpened := False;
  FStore := nil;
  FResults := nil;
  FSelected := nil;
  FWorker := nil;
  FBusy := False;
  try
    FDbFile := EnsureDatabase(GOptions);
    FStore := TZStudioStore.Create(FDbFile);
    FPaths := ResolvePaths(GOptions);
    if Trim(FPaths.KnowledgeRoot) <> '' then
      FStore.ImportKnowledgeDir(FPaths.KnowledgeRoot, Imported, Skipped, Err);
    cbKind.Items.Clear;
    cbKind.Items.Add('全部类型');
    cbKind.Items.Add('演示 Demo');
    cbKind.Items.Add('开源仓库');
    cbKind.Items.Add('ModelScope 模型');
    cbKind.Items.Add('知识');
    cbKind.Items.Add('站点项目');
    cbKind.Items.Add('更新动态');
    cbKind.ItemIndex := 0;
    cbCategory.Items.Clear;
    cbCategory.Items.Add('全部分类');
    cbCategory.ItemIndex := 0;
    RebuildCategories('');
    RefreshStats;
    FLoading := False;
    ApplySearch;
  except
    on E: Exception do
    begin
      FLoading := False;
      lblStatus.Caption := '数据库初始化失败：' + E.Message;
      lblActivity.Caption := E.Message;
      if FSmokeMode then
        FSmokeErrors.Add('init: ' + E.Message)
      else
        MessageDlg('Z-Studio 数据库初始化失败：' + LineEnding + E.Message, mtError, [mbOK], 0);
    end;
  end;
end;

procedure TZStudioMainForm.FormShow(Sender: TObject);
begin
  if (FResults <> nil) and (FResults.Count > 0) and (lvResults.Items.Count > 0) then
  begin
    lvResults.ItemIndex := 0;
    lvResults.Selected := lvResults.Items[0];
    ShowSelected;
  end;
  if FSmokeMode then
    StartSmoke;
end;

procedure TZStudioMainForm.FormDestroy(Sender: TObject);
begin
  tmrPoll.Enabled := False;
  tmrAuto.Enabled := False;
  if FWorker <> nil then
  begin
    if not FWorker.Done then
      FWorker.Terminate;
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
  FStore.Free;
  FSmokeErrors.Free;
end;

procedure TZStudioMainForm.FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key = VK_RETURN then
  begin
    if (ActiveControl = edtSearch) or (ActiveControl = lvResults) then
    begin
      if FSelected <> nil then
        btnPrimaryClick(nil);
      Key := 0;
    end;
  end;
end;

function TZStudioMainForm.KindCode(const Kind: string): string;
begin
  Result := LowerCase(Trim(Kind));
end;

procedure TZStudioMainForm.RebuildCategories(const Kind: string);
var
  Cats: TStringList;
  PrevLoading: Boolean;
begin
  if FStore = nil then
    Exit;
  PrevLoading := FLoading;
  FLoading := True;
  try
    Cats := FStore.GetCategories(KindCode(Kind));
    try
      cbCategory.Items.Clear;
      cbCategory.Items.Add('全部分类');
      cbCategory.Items.AddStrings(Cats);
      cbCategory.ItemIndex := 0;
    finally
      Cats.Free;
    end;
  finally
    FLoading := PrevLoading;
  end;
end;

procedure TZStudioMainForm.RefreshStats;
var
  C: TZStudioCounts;
begin
  if FStore = nil then
    Exit;
  FStore.LoadCounts(C);
  lblStats.Caption := Format('仓库 %d · Demo %d · 模型 %d · 知识 %d · 项目 %d · 动态 %d',
    [C.Repos, C.Demos, C.Models, C.Knowledge, C.Projects, C.Updates]);
  FSmokeRepos := C.Repos;
  FSmokeDemos := C.Demos;
  FSmokeModels := C.Models;
  FSmokeKnowledge := C.Knowledge;
  FSmokeProjects := C.Projects;
  FSmokeUpdates := C.Updates;
end;

function TZStudioMainForm.CurrentCategory: string;
begin
  Result := '';
  if (cbCategory.ItemIndex > 0) and (cbCategory.ItemIndex < cbCategory.Items.Count) then
    Result := cbCategory.Items[cbCategory.ItemIndex];
end;

procedure TZStudioMainForm.ApplySearch;
var
  K, Cat: string;
  I: Integer;
  It: TSearchItem;
  LI: TListItem;
begin
  if FLoading or (FStore = nil) then
    Exit;
  K := '';
  case cbKind.ItemIndex of
    1: K := 'demo';
    2: K := 'repo';
    3: K := 'model';
    4: K := 'knowledge';
    5: K := 'project';
    6: K := 'update';
  end;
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
    FResults := FStore.Search(edtSearch.Text, K, Cat, 300, FTotal);
  finally
    FLoading := False;
  end;
  lvResults.Items.BeginUpdate;
  try
    lvResults.Items.Clear;
    for I := 0 to FResults.Count - 1 do
    begin
      It := TSearchItem(FResults[I]);
      LI := lvResults.Items.Add;
      LI.Caption := It.Title;
      LI.SubItems.Add(KindLabel(It.Kind));
      LI.SubItems.Add(It.Category);
      LI.SubItems.Add(LocalHintFor(It));
    end;
  finally
    lvResults.Items.EndUpdate;
  end;
  lblListCaption.Caption := Format('结果 %d 条（列表显示 %d 条）', [FTotal, FResults.Count]);
  if K = '' then
    lblStatus.Caption := Format('数据库已连接 · %d 条匹配 · 类型：全部类型', [FTotal])
  else
    lblStatus.Caption := Format('数据库已连接 · %d 条匹配 · 类型：%s', [FTotal, KindLabel(K)]);
  if FResults.Count > 0 then
  begin
    lvResults.ItemIndex := 0;
    ShowSelected;
  end
  else
    ShowEmptyDetail;
end;

procedure TZStudioMainForm.ShowEmptyDetail;
begin
  FreeAndNil(FSelected);
  lblDetailKind.Caption := '条目详情';
  lblDetailTitle.Caption := '没有匹配的条目';
  lblDetailSubtitle.Caption := '调整关键词、类型或分类后重试。';
  memoDetail.Lines.Clear;
  imgPreview.Visible := False;
  lblDetailTitle.Left := 16;
  lblDetailTitle.Width := 548;
  lblDetailSubtitle.Left := 16;
  lblDetailSubtitle.Width := 548;
  btnPrimary.Enabled := False;
  btnSecondary.Enabled := False;
  btnOpenFolder.Enabled := False;
  btnOpenUrl.Enabled := False;
  lblActivity.Caption := '就绪';
end;

procedure TZStudioMainForm.lvResultsSelectItem(Sender: TObject; Item: TListItem; Selected: Boolean);
begin
  if Selected and (not FLoading) then
    ShowSelected;
end;

procedure TZStudioMainForm.ShowSelected;
var
  Base: TSearchItem;
  Full: TSearchItem;
begin
  if (FStore = nil) or (FResults = nil) or (lvResults.ItemIndex < 0) or (lvResults.ItemIndex >= FResults.Count) then
    Exit;
  Base := TSearchItem(FResults[lvResults.ItemIndex]);
  Full := FStore.GetItem(Base.Kind, Base.Id);
  if Full = nil then
    Exit;
  FreeAndNil(FSelected);
  FSelected := Full;
  UpdateDetail;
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

function TZStudioMainForm.LocalHintFor(Item: TSearchItem): string;
begin
  Result := '';
  if Item.Kind = 'demo' then
  begin
    if Trim(Item.LocalStatus) <> '' then
      Result := Item.LocalStatus
    else if Trim(FPaths.DemoRoot) <> '' then
      Result := '本机 Demo'
    else
      Result := '可下载';
  end
  else if Item.Kind = 'repo' then
  begin
    if DirectoryExists(RepoPathFor(Item.Id)) then
      Result := '已下载'
    else if Trim(Item.LocalStatus) <> '' then
      Result := Item.LocalStatus
    else
      Result := '未下载';
  end
  else if Item.Kind = 'model' then
  begin
    if DirectoryExists(ModelPathFor(Item.Id)) then
      Result := '已下载'
    else if Trim(Item.LocalStatus) <> '' then
      Result := Item.LocalStatus
    else
      Result := '未下载';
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
  Slash: Integer;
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
        L.Add('本机可执行文件：未找到，一键运行会尝试下载仓库并定位或构建。');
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
    Result := L.Text;
  finally
    L.Free;
  end;
end;

procedure TZStudioMainForm.UpdateDetail;
var
  ImgPath, TmpTitle: string;
  Slash, LblH, TW, LineCount, I, CutPos: Integer;
begin
  if FSelected = nil then
    Exit;
  FSelExePath := '';
  FSelRepoPath := RepoPathFor(FSelected.RepoId);
  FSelModelPath := ModelPathFor(FSelected.Id);
  if FSelected.Kind = 'demo' then
  begin
    FSelExePath := ResolveDemoExe(FSelected.ExeRel, FSelected.ExeName, FSelected.RepoId, FPaths);
    lblDetailKind.Caption := '演示 Demo · ' + FSelected.Category + ' · ' + FSelected.RepoId;
    lblDetailTitle.Caption := FSelected.Title;
    lblDetailSubtitle.Caption := FSelected.RepoId + ' · ' + FSelected.ExeName;
  end
  else if FSelected.Kind = 'repo' then
  begin
    lblDetailKind.Caption := '开源仓库 · ' + FSelected.Category + ' · ' + FSelected.Language;
    lblDetailTitle.Caption := FSelected.Title;
    lblDetailSubtitle.Caption := FSelected.Subtitle;
  end
  else if FSelected.Kind = 'model' then
  begin
    lblDetailKind.Caption := 'ModelScope 模型 · ' + FSelected.Task + ' · ' + FSelected.Visibility;
    Slash := Pos('/', FSelected.Id);
    if Slash > 0 then
      TmpTitle := Copy(FSelected.Id, Slash + 1, MaxInt)
    else
      TmpTitle := FSelected.Id;
    if Length(TmpTitle) > 22 then
    begin
      CutPos := 22;
      while (CutPos > 2) and (TmpTitle[CutPos] <> '-') do
        Dec(CutPos);
      if CutPos <= 2 then
        CutPos := 22;
      TmpTitle := Copy(TmpTitle, 1, CutPos) + #13#10 + Copy(TmpTitle, CutPos + 1, MaxInt);
    end;
    lblDetailTitle.Caption := TmpTitle;
    lblDetailSubtitle.Caption := FSelected.Id + ' · ' + FSelected.Subtitle;
  end
  else if FSelected.Kind = 'project' then
  begin
    lblDetailKind.Caption := '站点项目 · ' + FSelected.Category + ' · ' + FSelected.Status;
    lblDetailTitle.Caption := FSelected.Title;
    if FSelected.Stars > 0 then
      lblDetailSubtitle.Caption := FSelected.Subtitle + ' · ★ ' + IntToStr(FSelected.Stars)
    else
      lblDetailSubtitle.Caption := FSelected.Subtitle;
  end
  else if FSelected.Kind = 'update' then
  begin
    lblDetailKind.Caption := '更新动态 · ' + FSelected.EventTag;
    lblDetailTitle.Caption := FSelected.Title;
    lblDetailSubtitle.Caption := FSelected.EventDate + ' · ' + FSelected.Source;
  end
  else
  begin
    lblDetailKind.Caption := '知识 · ' + FSelected.Category;
    lblDetailTitle.Caption := FSelected.Title;
    lblDetailSubtitle.Caption := FSelected.Summary;
  end;
  ImgPath := '';
  if Trim(FSelected.Image) <> '' then
    ImgPath := AssetPathFor(FDbFile, FSelected.Image);
  if (ImgPath <> '') and FileExists(ImgPath) then
  begin
    try
      imgPreview.Picture.LoadFromFile(ImgPath);
      imgPreview.Visible := True;
      lblDetailTitle.Left := 248;
      lblDetailTitle.Width := 316;
      lblDetailSubtitle.Left := 248;
      lblDetailSubtitle.Width := 316;
    except
      imgPreview.Visible := False;
    end;
  end
  else
  begin
    imgPreview.Visible := False;
    lblDetailTitle.Left := 16;
    lblDetailTitle.Width := 548;
    lblDetailSubtitle.Left := 16;
    lblDetailSubtitle.Width := 548;
  end;
  LblH := lblDetailTitle.Canvas.TextHeight('中');
  if Pos(#10, lblDetailTitle.Caption) > 0 then
  begin
    LineCount := 1;
    for I := 1 to Length(lblDetailTitle.Caption) do
      if lblDetailTitle.Caption[I] = #10 then
        Inc(LineCount);
  end
  else
  begin
    TW := lblDetailTitle.Canvas.TextWidth(lblDetailTitle.Caption);
    if lblDetailTitle.Width <= 0 then
      LineCount := 2
    else
      LineCount := (TW + lblDetailTitle.Width - 1) div lblDetailTitle.Width;
  end;
  if LineCount < 1 then
    LineCount := 1;
  if LineCount > 4 then
    LineCount := 4;
  lblDetailTitle.Height := LineCount * (LblH + 4) + 4;
  lblDetailSubtitle.Top := lblDetailTitle.Top + lblDetailTitle.Height + 6;
  if lblDetailSubtitle.Top > 150 then
    lblDetailSubtitle.Top := 150;
  lblDetailSubtitle.Height := 196 - lblDetailSubtitle.Top;
  memoDetail.Lines.Text := BuildDetailText(FSelected);
  memoDetail.SelStart := 0;
  memoDetail.SelLength := 0;
  UpdateButtons;
  if FSelected.Kind = 'demo' then
  begin
    if FSelExePath <> '' then
      lblActivity.Caption := '本机已就绪：' + FSelected.ExeRel
    else
      lblActivity.Caption := '本机未找到可执行文件；点“一键运行”将下载仓库并尝试定位或构建。';
  end
  else if FSelected.Kind = 'repo' then
  begin
    if DirectoryExists(FSelRepoPath) then
      lblActivity.Caption := '本机仓库已下载：' + FSelected.Id
    else
      lblActivity.Caption := '点“一键下载仓库”拉取到本机安装目录。';
  end
  else if FSelected.Kind = 'model' then
    lblActivity.Caption := '目标目录：<模型目录>' + PathDelim + FSelected.Id
  else if FSelected.Kind = 'project' then
    lblActivity.Caption := '点“打开项目页”查看能力详情；点“打开仓库”打开源码。'
  else if FSelected.Kind = 'update' then
    lblActivity.Caption := '点“打开原文”在浏览器查看这条更新。'
  else
    lblActivity.Caption := '按 Enter 或“复制正文”可带走当前知识。';
end;

procedure TZStudioMainForm.UpdateButtons;
var
  Installed: Boolean;
begin
  if FSelected = nil then
  begin
    btnPrimary.Enabled := False;
    btnSecondary.Enabled := False;
    btnOpenFolder.Enabled := False;
    btnOpenUrl.Enabled := False;
    Exit;
  end;
  btnPrimary.Enabled := not FBusy;
  btnSecondary.Enabled := not FBusy;
  btnOpenUrl.Enabled := not FBusy;
  btnOpenFolder.Enabled := False;
  if FSelected.Kind = 'demo' then
  begin
    btnPrimary.Caption := '一键运行';
    btnSecondary.Caption := '仅下载仓库';
    btnSecondary.Enabled := (not FBusy) and (Trim(FSelected.RepoId) <> '');
    btnOpenUrl.Caption := '打开仓库';
    btnOpenUrl.Enabled := (not FBusy) and (Trim(FSelected.Url) <> '');
    if FSelExePath <> '' then
      btnOpenFolder.Enabled := not FBusy
    else
      btnOpenFolder.Enabled := (not FBusy) and DirectoryExists(FSelRepoPath);
  end
  else if FSelected.Kind = 'repo' then
  begin
    Installed := DirectoryExists(FSelRepoPath);
    if Installed then
      btnPrimary.Caption := '更新仓库'
    else
      btnPrimary.Caption := '一键下载仓库';
    btnSecondary.Caption := '运行代表 Demo';
    btnSecondary.Enabled := (not FBusy) and (Trim(FSelected.PrimaryDemoId) <> '');
    btnOpenUrl.Caption := '打开仓库';
    btnOpenUrl.Enabled := (not FBusy) and (Trim(FSelected.Url) <> '');
    btnOpenFolder.Enabled := (not FBusy) and Installed;
  end
  else if FSelected.Kind = 'model' then
  begin
    btnPrimary.Caption := '一键下载模型';
    btnSecondary.Caption := '复制命令';
    btnOpenUrl.Caption := '打开模型页';
    btnOpenUrl.Enabled := (not FBusy) and (Trim(FSelected.Url) <> '');
    btnOpenFolder.Enabled := (not FBusy) and DirectoryExists(FSelModelPath);
  end
  else if FSelected.Kind = 'knowledge' then
  begin
    btnPrimary.Caption := '复制正文';
    btnSecondary.Caption := '打开来源';
    btnSecondary.Enabled := (not FBusy) and (Copy(Trim(FSelected.Url), 1, 4) = 'http');
    btnOpenUrl.Caption := '打开来源';
    btnOpenUrl.Enabled := (not FBusy) and (Copy(Trim(FSelected.Url), 1, 4) = 'http');
    btnOpenFolder.Enabled := False;
  end
  else if FSelected.Kind = 'project' then
  begin
    btnPrimary.Caption := '打开项目页';
    btnPrimary.Enabled := (not FBusy) and (Copy(Trim(FSelected.Url), 1, 4) = 'http');
    btnSecondary.Caption := '打开仓库';
    btnSecondary.Enabled := (not FBusy) and (Copy(Trim(FSelected.RepoUrl), 1, 4) = 'http');
    btnOpenUrl.Caption := '打开项目页';
    btnOpenUrl.Enabled := (not FBusy) and (Copy(Trim(FSelected.Url), 1, 4) = 'http');
    btnOpenFolder.Enabled := False;
  end
  else if FSelected.Kind = 'update' then
  begin
    btnPrimary.Caption := '打开原文';
    btnPrimary.Enabled := (not FBusy) and (Copy(Trim(FSelected.Url), 1, 4) = 'http');
    btnSecondary.Caption := '复制摘要';
    btnSecondary.Enabled := (not FBusy) and (Trim(FSelected.Summary) <> '');
    btnOpenUrl.Caption := '打开原文';
    btnOpenUrl.Enabled := (not FBusy) and (Copy(Trim(FSelected.Url), 1, 4) = 'http');
    btnOpenFolder.Enabled := False;
  end;
end;

procedure TZStudioMainForm.SetActivity(const Msg: string);
begin
  lblActivity.Caption := Msg;
  lblStatus.Caption := Msg;
end;

procedure TZStudioMainForm.CopyText(const BodyText, Confirm: string);
begin
  try
    Clipboard.AsText := BodyText;
    SetActivity(Confirm);
  except
    on E: Exception do
      SetActivity('复制失败：' + E.Message);
  end;
end;

procedure TZStudioMainForm.StartWorker(Worker: TZStudioWorker; const JobKind, EntityId, RelatedRepo: string);
begin
  if FBusy or (Worker = nil) then
    Exit;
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
  tmrPoll.Enabled := True;
  UpdateButtons;
  btnPrimary.Enabled := False;
  btnSecondary.Enabled := False;
  btnOpenFolder.Enabled := False;
  btnOpenUrl.Enabled := False;
  SetActivity('后台任务进行中：' + EntityId + '（可继续浏览或搜索）');
  FWorker.Start;
end;

procedure TZStudioMainForm.StartRepoWorker(const RepoId, RepoUrl, GiteeUrl: string; Force: Boolean);
begin
  if FBusy then
    Exit;
  StartWorker(TZStudioWorker.CreateRepo(RepoId, RepoUrl, GiteeUrl, FPaths, Force),
    'repo-download', RepoId, RepoId);
end;

procedure TZStudioMainForm.StartModelWorker(const ModelId, IncludePattern: string);
begin
  if FBusy then
    Exit;
  StartWorker(TZStudioWorker.CreateModel(ModelId, IncludePattern, FPaths),
    'model-download', ModelId, '');
end;

procedure TZStudioMainForm.LaunchOrQueueDemo(Item: TSearchItem);
var
  ExePath, ErrMsg: string;
  PID: Integer;
begin
  if (Item = nil) or FBusy then
    Exit;
  ExePath := ResolveDemoExe(Item.ExeRel, Item.ExeName, Item.RepoId, FPaths);
  if ExePath <> '' then
  begin
    if LaunchDetached(ExePath, ExtractFileDir(ExePath), PID, ErrMsg) then
    begin
      try
        FStore.SetLocalState('demo', Item.Id, 'launched', ExePath, 'PID ' + IntToStr(PID));
      except
      end;
      SetActivity('已启动 ' + ExtractFileName(ExePath) + '（PID ' + IntToStr(PID) + '）');
    end
    else
      SetActivity('启动失败：' + ErrMsg);
    if FSelected <> nil then
      UpdateButtons;
    Exit;
  end;
  StartWorker(TZStudioWorker.CreateDemo(Item.Id, Item.RepoId, Item.Url, Item.GiteeUrl,
    Item.ExeRel, Item.ExeName, FPaths, True), 'demo-run', Item.Id, Item.RepoId);
end;

procedure TZStudioMainForm.btnPrimaryClick(Sender: TObject);
var
  D: TSearchItem;
begin
  if (FSelected = nil) or FBusy then
    Exit;
  if FSelected.Kind = 'demo' then
    LaunchOrQueueDemo(FSelected)
  else if FSelected.Kind = 'repo' then
    StartRepoWorker(FSelected.Id, FSelected.Url, FSelected.GiteeUrl, DirectoryExists(FSelRepoPath))
  else if FSelected.Kind = 'model' then
    StartModelWorker(FSelected.Id, GOptions.IncludePattern)
  else if FSelected.Kind = 'knowledge' then
    CopyText(FSelected.Body, '已复制知识正文到剪贴板')
  else if FSelected.Kind = 'project' then
  begin
    if not OpenExternalUrl(FSelected.Url) then
      SetActivity('无法打开项目页：' + FSelected.Url);
  end
  else if FSelected.Kind = 'update' then
  begin
    if not OpenExternalUrl(FSelected.Url) then
      SetActivity('无法打开更新链接：' + FSelected.Url);
  end;
end;

procedure TZStudioMainForm.btnSecondaryClick(Sender: TObject);
var
  D: TSearchItem;
  Cmd: string;
begin
  if (FSelected = nil) or FBusy then
    Exit;
  if FSelected.Kind = 'demo' then
  begin
    if Trim(FSelected.RepoId) <> '' then
      StartRepoWorker(FSelected.RepoId, FSelected.Url, FSelected.GiteeUrl, False);
  end
  else if FSelected.Kind = 'repo' then
  begin
    if Trim(FSelected.PrimaryDemoId) <> '' then
    begin
      D := FStore.GetItem('demo', FSelected.PrimaryDemoId);
      try
        if D <> nil then
          LaunchOrQueueDemo(D)
        else
          SetActivity('代表 Demo 未在数据库中找到：' + FSelected.PrimaryDemoId);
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
      OpenExternalUrl(FSelected.Url);
  end
  else if FSelected.Kind = 'project' then
  begin
    if Trim(FSelected.RepoUrl) <> '' then
    begin
      if not OpenExternalUrl(FSelected.RepoUrl) then
        SetActivity('无法打开仓库：' + FSelected.RepoUrl);
    end
    else
      SetActivity('该项目没有登记 GitHub 仓库链接');
  end
  else if FSelected.Kind = 'update' then
    CopyText(FSelected.Summary, '已复制更新摘要到剪贴板');
end;

procedure TZStudioMainForm.btnOpenFolderClick(Sender: TObject);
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
    OpenFolder(Dir)
  else
    SetActivity('目录尚不存在：' + Dir);
end;

procedure TZStudioMainForm.btnOpenUrlClick(Sender: TObject);
begin
  if (FSelected = nil) or (Trim(FSelected.Url) = '') then
    Exit;
  if not OpenExternalUrl(FSelected.Url) then
    SetActivity('无法打开链接：' + FSelected.Url);
end;

procedure TZStudioMainForm.edtSearchChange(Sender: TObject);
begin
  if not FLoading then
    ApplySearch;
end;

procedure TZStudioMainForm.cbKindChange(Sender: TObject);
var
  K: string;
begin
  if FLoading then
    Exit;
  K := '';
  case cbKind.ItemIndex of
    1: K := 'demo';
    2: K := 'repo';
    3: K := 'model';
    4: K := 'knowledge';
    5: K := 'project';
    6: K := 'update';
  end;
  RebuildCategories(K);
  ApplySearch;
end;

procedure TZStudioMainForm.cbCategoryChange(Sender: TObject);
begin
  if not FLoading then
    ApplySearch;
end;

procedure TZStudioMainForm.btnSearchClick(Sender: TObject);
begin
  ApplySearch;
end;

procedure TZStudioMainForm.btnResetClick(Sender: TObject);
begin
  FLoading := True;
  try
    edtSearch.Text := '';
    cbKind.ItemIndex := 0;
    cbCategory.Items.Clear;
    cbCategory.Items.Add('全部分类');
    cbCategory.ItemIndex := 0;
  finally
    FLoading := False;
  end;
  RebuildCategories('');
  ApplySearch;
end;

procedure TZStudioMainForm.btnSyncClick(Sender: TObject);
var
  ProjectsJson, UpdatesJson, Err, Base: string;
  PC, UC: Integer;
  Ok: Boolean;
  KeepKind, KeepId: string;
  Found: Boolean;
begin
  if FBusy then
    Exit;
  Base := Trim(GOptions.SiteBase);
  if Base = '' then
    Base := DefaultSiteBase;
  btnSync.Enabled := False;
  Screen.Cursor := crHourGlass;
  try
    SetActivity('正在从 ' + Base + ' 同步站点项目与更新动态...');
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
      SetActivity(Format('站点数据同步完成：项目 %d 条，动态 %d 条（来源 %s）', [PC, UC, Base]));
    end
    else
      SetActivity('站点同步失败：' + Err);
  finally
    Screen.Cursor := crDefault;
    btnSync.Enabled := True;
  end;
end;

procedure TZStudioMainForm.btnSettingsClick(Sender: TObject);
var
  Dlg: TZStudioSettingsForm;
  NewPaths: TZStudioPaths;
  Imported, Skipped: Integer;
  Err: string;
begin
  Dlg := TZStudioSettingsForm.Create(Self);
  try
    Dlg.SetPaths(FPaths);
    if Dlg.ShowModal <> mrOk then
      Exit;
    NewPaths := Dlg.GetPaths;
    FPaths := NewPaths;
    SaveSettings(FPaths);
    if Trim(FPaths.KnowledgeRoot) <> '' then
      if FStore.ImportKnowledgeDir(FPaths.KnowledgeRoot, Imported, Skipped, Err) then
        SetActivity(Format('已导入本机知识 %d 篇（跳过 %d）', [Imported, Skipped]));
    RefreshStats;
    ApplySearch;
  finally
    Dlg.Free;
  end;
end;

procedure TZStudioMainForm.tmrPollTimer(Sender: TObject);
var
  Tail, Last: string;
begin
  if FWorker = nil then
  begin
    tmrPoll.Enabled := False;
    Exit;
  end;
  Tail := ReadTailFile(FWorkerLogFile, 2048);
  Last := LastNonEmptyLine(Tail);
  if Last <> '' then
    lblActivity.Caption := '任务日志：' + Last;
  if FWorker.Done then
    WorkerFinished;
end;

procedure TZStudioMainForm.WorkerFinished;
var
  Outcome: TJobOutcome;
  StatusText: string;
  KeepKind, KeepId: string;
  Found: Boolean;
begin
  if FWorker = nil then
    Exit;
  FWorker.WaitFor;
  Outcome := FWorker.Outcome;
  FreeAndNil(FWorker);
  tmrPoll.Enabled := False;
  FBusy := False;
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
      else if FWorkerJobKind = 'demo-run' then
      begin
        FStore.SetLocalState('demo', FWorkerEntityId, 'launched', Outcome.Path, Outcome.Message);
        if Trim(FWorkerRelatedRepo) <> '' then
          FStore.SetLocalState('repo', FWorkerRelatedRepo, 'installed',
            RepoPathFor(FWorkerRelatedRepo), '由 Demo 运行任务准备');
      end;
    except
    end;
    SetActivity(Outcome.Message);
  end
  else
  begin
    if Trim(FWorkerLogFile) <> '' then
      SetActivity(Outcome.Message + ' · 日志：' + FWorkerLogFile)
    else
      SetActivity(Outcome.Message);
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
      lvResults.ItemIndex := I;
      lvResults.Selected := lvResults.Items[I];
      Found := True;
      Exit;
    end;
  end;
end;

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
  { 冒烟截图时把窗口临时置顶并激活，避免其他窗口遮挡客户区。 }
  Windows.SetWindowPos(AHandle, HWND_TOPMOST, 0, 0, 0, 0,
    SWP_NOMOVE or SWP_NOSIZE or SWP_SHOWWINDOW);
  Windows.SetForegroundWindow(AHandle);
  Sleep(120);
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
    { LCL 窗口下 PrintWindow 返回全黑，改为桌面 DC 直接抓客户区。 }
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
  lvResults.Repaint;
  memoDetail.Repaint;
  lblDetailTitle.Repaint;
  lblDetailSubtitle.Repaint;
  lblActivity.Repaint;
  lblStats.Repaint;
  lblListCaption.Repaint;
  lblStatus.Repaint;
  Self.Repaint;
  Update;
  Application.ProcessMessages;
  Sleep(180);
  Application.ProcessMessages;
  Update;
end;

procedure TZStudioMainForm.tmrAutoTimer(Sender: TObject);
var
  Found: Boolean;
  ShotDir: string;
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
    SettleUI;
    if (FSmokeShotDir <> '') and not CaptureWindowToFile(Handle, ShotDir + 'zstudio_main.png') then
      FSmokeErrors.Add('main screenshot failed');
    FSmokeStep := 1;
  end
  else if FSmokeStep = 1 then
  begin
    FLoading := True;
    try
      cbKind.ItemIndex := 1;
      RebuildCategories('demo');
      edtSearch.Text := '语音';
    finally
      FLoading := False;
    end;
    ApplySearch;
    FSmokeSearchTotal := FTotal;
    FSmokeSearchVisible := FResults.Count;
    if FTotal <= 0 then
      FSmokeErrors.Add('voice search returned zero');
    SettleUI;
    if (FSmokeShotDir <> '') and not CaptureWindowToFile(Handle, ShotDir + 'zstudio_filtered.png') then
      FSmokeErrors.Add('filtered screenshot failed');
    FSmokeStep := 2;
  end
  else if FSmokeStep = 2 then
  begin
    FLoading := True;
    try
      edtSearch.Text := '';
      cbKind.ItemIndex := 0;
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
      FSmokeDetailOpened := (FSelected <> nil) and (FSelected.Kind = 'demo') and (memoDetail.Lines.Count > 0);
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
      edtSearch.Text := '';
      cbKind.ItemIndex := 3;
      RebuildCategories('model');
    finally
      FLoading := False;
    end;
    ApplySearch;
    if FResults.Count > 0 then
      lvResults.ItemIndex := 0;
    ShowSelected;
    FSmokeModelOpened := (FSelected <> nil) and (FSelected.Kind = 'model') and (memoDetail.Lines.Count > 0);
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
      edtSearch.Text := '';
      cbKind.ItemIndex := 4;
      RebuildCategories('knowledge');
    finally
      FLoading := False;
    end;
    ApplySearch;
    FSmokeKnowledgeOpened := False;
    SelectByKindId('knowledge', 'database-runtime', Found);
    if not Found then
      Found := False;
    if Found then
    begin
      ShowSelected;
      FSmokeKnowledgeOpened := (FSelected <> nil) and (FSelected.Kind = 'knowledge') and (Length(FSelected.Body) > 50);
    end
    else if FResults.Count > 0 then
    begin
      lvResults.ItemIndex := 0;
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
      edtSearch.Text := '';
      cbKind.ItemIndex := 5;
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
        lvResults.ItemIndex := 0;
    end;
    if Found then
    begin
      ShowSelected;
      FSmokeProjectOpened := (FSelected <> nil) and (FSelected.Kind = 'project') and
        (memoDetail.Lines.Count > 0) and (Pos('Stars', memoDetail.Text) > 0) and
        (Pos('站点项目页', memoDetail.Text) > 0);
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
      edtSearch.Text := '';
      cbKind.ItemIndex := 6;
      RebuildCategories('update');
    finally
      FLoading := False;
    end;
    ApplySearch;
    FSmokeUpdateOpened := False;
    if FResults.Count > 0 then
    begin
      lvResults.ItemIndex := 0;
      ShowSelected;
      FSmokeUpdateOpened := (FSelected <> nil) and (FSelected.Kind = 'update') and
        (memoDetail.Lines.Count > 0) and (Pos('日期：', memoDetail.Text) > 0) and
        (Pos('链接：', memoDetail.Text) > 0);
    end;
    if not FSmokeUpdateOpened then
      FSmokeErrors.Add('site update detail not opened');
    FSmokeStep := 7;
  end
  else if FSmokeStep = 7 then
  begin
    tmrAuto.Enabled := False;
    WriteSmokeResult;
    Application.Terminate;
  end;
  finally
    FSmokeInTick := False;
  end;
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