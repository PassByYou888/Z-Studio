unit ZStudio.DepsForm;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, ExtCtrls,
  ComCtrls, Grids, ZStudio.Config, ZStudio.Online, ZStudio.Theme;

type
  TZDepsAssetEvent = procedure(AssetIndex: Integer; ToProject: Boolean; const ProjectDir: string) of object;
  TZDepsEnvEvent = procedure(const ProjectDir, PyVersion, TorchVariant: string; WithTorch: Boolean) of object;
  TZDepsUrlEvent = procedure(const Url: string; ToProject: Boolean; const ProjectDir: string) of object;

  TZDepsForm = class(TForm)
    PanelHeader: TPanel;
    LblTitle: TLabel;
    LblSubtitle: TLabel;
    PanelBottom: TPanel;
    LblDepsStatus: TLabel;
    ProgressDeps: TProgressBar;
    BtnCancelDeps: TButton;
    BtnCloseDeps: TButton;
    PageDeps: TPageControl;
    TabAssets: TTabSheet;
    GridDeps: TStringGrid;
    PanelAssetRight: TPanel;
    LblAssetDetail: TLabel;
    MemoAssetDetail: TMemo;
    LblChannels: TLabel;
    LblAssetProject: TLabel;
    ComboAssetProject: TComboBox;
    BtnAssetBrowseProject: TButton;
    ChkAssetToProject: TCheckBox;
    BtnDownloadAsset: TButton;
    MemoAssetResult: TMemo;
    TabPython: TTabSheet;
    LblPyProject: TLabel;
    ComboPyProject: TComboBox;
    BtnPyBrowse: TButton;
    LblPyHint: TLabel;
    LblPyVersion: TLabel;
    ComboPyVersion: TComboBox;
    LblTorch: TLabel;
    ComboTorch: TComboBox;
    ChkWithTorch: TCheckBox;
    LblPyNotes: TLabel;
    BtnCreateEnv: TButton;
    MemoPyResult: TMemo;
    TabUrl: TTabSheet;
    LblUrlTitle: TLabel;
    MemoUrl: TMemo;
    LblUrlDestNote: TLabel;
    ChkUrlToProject: TCheckBox;
    ComboUrlProject: TComboBox;
    BtnUrlBrowseProject: TButton;
    BtnDownloadUrl: TButton;
    MemoUrlResult: TMemo;
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure BtnCloseClick(Sender: TObject);
    procedure GridDepsClick(Sender: TObject);
    procedure BtnAssetBrowseProjectClick(Sender: TObject);
    procedure BtnDownloadAssetClick(Sender: TObject);
    procedure BtnPyBrowseClick(Sender: TObject);
    procedure BtnCreateEnvClick(Sender: TObject);
    procedure BtnUrlBrowseProjectClick(Sender: TObject);
    procedure BtnDownloadUrlClick(Sender: TObject);
    procedure BtnCancelDepsClick(Sender: TObject);
  private
    FBusy: Boolean;
    FSelectedAsset: Integer;
    FLastResultTab: Integer;
    procedure ApplyTheme;
    procedure SelectGridRow(Row: Integer);
    function ProjectDirFromCombo(ACombo: TComboBox): string;
    procedure BrowseIntoCombo(ACombo: TComboBox; const Title: string);
  public
    OnDownloadAsset: TZDepsAssetEvent;
    OnCreateEnv: TZDepsEnvEvent;
    OnDownloadUrl: TZDepsUrlEvent;
    OnCancelTask: TNotifyEvent;
    procedure RefreshTheme;
    procedure SetProjects(const Paths: TStrings);
    procedure SetCurrentProject(const Path: string);
    procedure SelectTab(Index: Integer);
    procedure RefreshAssetDetail;
    procedure SetBusy(ABusy: Boolean);
    procedure UpdateTaskProgress(APercent: Integer; const StageText: string);
    procedure ShowTabResult(TabIndex: Integer; Ok: Boolean; const Msg: string);
    procedure ShowErrorInActiveTab(const Msg: string);
    function AssetProjectDir: string;
    function PyProjectDir: string;
    function PyVersion: string;
    function TorchVariant: string;
    function WithTorch: Boolean;
    function UrlText: string;
    function UrlProjectDir: string;
  end;

var
  ZDepsForm: TZDepsForm;

implementation

{$R *.lfm}

procedure TZDepsForm.ApplyTheme;
var
  I: Integer;
begin
  Color := GZPalette.Bg;
  PanelHeader.Color := GZPalette.Header;
  PanelBottom.Color := GZPalette.Bg;
  LblTitle.Font.Color := GZPalette.Text;
  LblSubtitle.Font.Color := GZPalette.Muted;
  LblDepsStatus.Font.Color := GZPalette.Text;
  StyleMemo(MemoAssetDetail, GZPalette.SurfaceAlt);
  StyleMemo(MemoAssetResult, GZPalette.SurfaceAlt);
  StyleMemo(MemoPyResult, GZPalette.SurfaceAlt);
  StyleMemo(MemoUrlResult, GZPalette.SurfaceAlt);
  StyleMemo(MemoUrl, GZPalette.InputBg);
  MemoUrl.BorderStyle := bsSingle;
  StyleGrid(GridDeps, 1);
  ComboAssetProject.Color := GZPalette.InputBg;
  ComboAssetProject.Font.Color := GZPalette.Text;
  ComboPyProject.Color := GZPalette.InputBg;
  ComboPyProject.Font.Color := GZPalette.Text;
  ComboUrlProject.Color := GZPalette.InputBg;
  ComboUrlProject.Font.Color := GZPalette.Text;
  ComboPyVersion.Color := GZPalette.InputBg;
  ComboPyVersion.Font.Color := GZPalette.Text;
  ComboTorch.Color := GZPalette.InputBg;
  ComboTorch.Font.Color := GZPalette.Text;
  for I := 0 to ControlCount - 1 do
    if Controls[I] is TLabel then
      TLabel(Controls[I]).Font.Color := GZPalette.Text;
  // Secondary hints intentionally use muted tone.
  LblSubtitle.Font.Color := GZPalette.Muted;
  LblPyHint.Font.Color := GZPalette.Muted;
  LblPyNotes.Font.Color := GZPalette.Muted;
  LblChannels.Font.Color := GZPalette.Muted;
  LblAssetDetail.Font.Color := GZPalette.Muted;
  LblAssetProject.Font.Color := GZPalette.Text;
  LblUrlDestNote.Font.Color := GZPalette.Muted;
  PanelAssetRight.Color := GZPalette.Bg;
  TabAssets.Color := GZPalette.Bg;
  TabPython.Color := GZPalette.Bg;
  TabUrl.Color := GZPalette.Bg;
  ProgressDeps.Color := GZPalette.Surface;
  GridDeps.Invalidate;
end;

procedure TZDepsForm.FormCreate(Sender: TObject);
begin
  FSelectedAsset := -1;
  FLastResultTab := 0;
  FBusy := False;
  GridDeps.ColCount := 2;
  GridDeps.RowCount := 1;
  GridDeps.Cells[0, 0] := '资产';
  GridDeps.Cells[1, 0] := '平台';
  GridDeps.ColWidths[0] := 300;
  GridDeps.ColWidths[1] := 190;
  ComboPyVersion.ItemIndex := 0;
  ComboTorch.ItemIndex := 0;
  ApplyTheme;
end;

procedure TZDepsForm.FormShow(Sender: TObject);
var
  I: Integer;
begin
  ApplyTheme;
  if GridDeps.RowCount <= 1 then
  begin
    GridDeps.RowCount := DependencyAssetCount + 1;
    GridDeps.Cells[0, 0] := '资产';
    GridDeps.Cells[1, 0] := '平台';
    GridDeps.ColWidths[0] := 300;
    GridDeps.ColWidths[1] := 190;
    for I := 0 to DependencyAssetCount - 1 do
    begin
      GridDeps.Cells[0, I + 1] := DependencyAssetAt(I).Title;
      GridDeps.Cells[1, I + 1] := DependencyAssetAt(I).Platform;
    end;
  end;
  if (FSelectedAsset < 0) and (DependencyAssetCount > 0) then
  begin
    FSelectedAsset := 0;
    GridDeps.Row := 1;
  end;
  RefreshAssetDetail;
end;

procedure TZDepsForm.BtnCloseClick(Sender: TObject);
begin
  Hide;
end;

procedure TZDepsForm.SelectGridRow(Row: Integer);
begin
  if (Row >= 1) and (Row < GridDeps.RowCount) then
  begin
    FSelectedAsset := Row - 1;
    RefreshAssetDetail;
  end;
end;

procedure TZDepsForm.GridDepsClick(Sender: TObject);
begin
  SelectGridRow(GridDeps.Row);
end;

procedure TZDepsForm.RefreshAssetDetail;
var
  Spec: TZDependencyAsset;
  Channels: TZDownloadChannels;
  SiteBase, DestText: string;
  L: TStringList;
  I: Integer;
begin
  if (FSelectedAsset < 0) or (FSelectedAsset >= DependencyAssetCount) then
  begin
    MemoAssetDetail.Text := '请选择左侧依赖资产。';
    Exit;
  end;
  Spec := DependencyAssetAt(FSelectedAsset);
  SiteBase := Trim(GOptions.SiteBase);
  if SiteBase = '' then
    SiteBase := 'https://zpascal.net';
  Channels := ResolveDependencyChannels(Spec, SiteBase);
  if ChkAssetToProject.Checked and (Trim(ComboAssetProject.Text) <> '') then
    DestText := IncludeTrailingPathDelimiter(Trim(ComboAssetProject.Text)) + '.zstudio\deps'
  else
    DestText := IncludeTrailingPathDelimiter(LocalAppDir) + 'deps\' + Spec.Category + '\' + Spec.Platform;
  L := TStringList.Create;
  try
    L.Add(Spec.Title);
    L.Add('类别：' + Spec.Category);
    L.Add('平台：' + Spec.Platform);
    L.Add('说明：' + Spec.Detail);
    L.Add('仓库：' + Spec.RepoSlug + '  ·  Tag：' + Spec.Tag);
    L.Add('资产文件：' + Spec.Asset);
    L.Add('');
    L.Add('保存位置：' + DestText);
    L.Add('下载通道（自动回退）：');
    for I := 0 to High(Channels) do
      L.Add('  ' + IntToStr(I + 1) + '. ' + Channels[I].Caption + '  ' + Channels[I].Url);
    MemoAssetDetail.Text := L.Text;
  finally
    L.Free;
  end;
end;

procedure TZDepsForm.BrowseIntoCombo(ACombo: TComboBox; const Title: string);
var
  Dlg: TSelectDirectoryDialog;
begin
  Dlg := TSelectDirectoryDialog.Create(Self);
  try
    Dlg.Title := Title;
    if DirectoryExists(Trim(ACombo.Text)) then
      Dlg.InitialDir := Trim(ACombo.Text)
    else
      Dlg.InitialDir := IncludeTrailingPathDelimiter(LocalAppDir);
    if Dlg.Execute then
      ACombo.Text := ExcludeTrailingPathDelimiter(Dlg.FileName);
  finally
    Dlg.Free;
  end;
end;

procedure TZDepsForm.BtnAssetBrowseProjectClick(Sender: TObject);
begin
  BrowseIntoCombo(ComboAssetProject, '选择项目目录（依赖将保存到 .zstudio\deps）');
  RefreshAssetDetail;
end;

procedure TZDepsForm.BtnPyBrowseClick(Sender: TObject);
begin
  BrowseIntoCombo(ComboPyProject, '选择已下载到本机的项目目录');
end;

procedure TZDepsForm.BtnUrlBrowseProjectClick(Sender: TObject);
begin
  BrowseIntoCombo(ComboUrlProject, '选择项目目录（下载文件将保存到 .zstudio\deps）');
end;

function TZDepsForm.ProjectDirFromCombo(ACombo: TComboBox): string;
begin
  Result := Trim(ACombo.Text);
end;

function TZDepsForm.AssetProjectDir: string;
begin
  Result := ProjectDirFromCombo(ComboAssetProject);
end;

function TZDepsForm.PyProjectDir: string;
begin
  Result := ProjectDirFromCombo(ComboPyProject);
end;

function TZDepsForm.PyVersion: string;
begin
  Result := Trim(ComboPyVersion.Text);
end;

function TZDepsForm.TorchVariant: string;
begin
  Result := Trim(ComboTorch.Text);
  if Result = '' then
    Result := 'auto';
end;

function TZDepsForm.WithTorch: Boolean;
begin
  Result := ChkWithTorch.Checked;
end;

function TZDepsForm.UrlText: string;
begin
  Result := Trim(MemoUrl.Lines.Text);
end;

function TZDepsForm.UrlProjectDir: string;
begin
  Result := ProjectDirFromCombo(ComboUrlProject);
end;

procedure TZDepsForm.BtnDownloadAssetClick(Sender: TObject);
var
  Idx: Integer;
begin
  if FBusy then
    Exit;
  Idx := FSelectedAsset;
  if GridDeps.Row >= 1 then
    Idx := GridDeps.Row - 1;
  if (Idx < 0) or (Idx >= DependencyAssetCount) then
  begin
    ShowErrorInActiveTab('请先在左侧选择一个依赖库资产。');
    Exit;
  end;
  if ChkAssetToProject.Checked and (AssetProjectDir = '') then
  begin
    ShowErrorInActiveTab('已勾选保存到项目：请先填写或选择项目目录。');
    Exit;
  end;
  FLastResultTab := 0;
  MemoAssetResult.Text := '正在准备下载…';
  if Assigned(OnDownloadAsset) then
    OnDownloadAsset(Idx, ChkAssetToProject.Checked, AssetProjectDir);
end;

procedure TZDepsForm.BtnCreateEnvClick(Sender: TObject);
begin
  if FBusy then
    Exit;
  if (PyProjectDir = '') or (not DirectoryExists(PyProjectDir)) then
  begin
    ShowErrorInActiveTab('请先选择或粘贴一个已下载到本机的项目目录。');
    Exit;
  end;
  FLastResultTab := 1;
  MemoPyResult.Text := '正在准备项目独立环境…';
  if Assigned(OnCreateEnv) then
    OnCreateEnv(PyProjectDir, PyVersion, TorchVariant, WithTorch);
end;

procedure TZDepsForm.BtnDownloadUrlClick(Sender: TObject);
begin
  if FBusy then
    Exit;
  if UrlText = '' then
  begin
    ShowErrorInActiveTab('请先粘贴要下载的 URL（多个备用直链用 | 分隔）。');
    Exit;
  end;
  if ChkUrlToProject.Checked and (UrlProjectDir = '') then
  begin
    ShowErrorInActiveTab('已勾选保存到项目：请先选择项目目录。');
    Exit;
  end;
  FLastResultTab := 2;
  MemoUrlResult.Text := '正在准备下载…';
  if Assigned(OnDownloadUrl) then
    OnDownloadUrl(UrlText, ChkUrlToProject.Checked, UrlProjectDir);
end;

procedure TZDepsForm.BtnCancelDepsClick(Sender: TObject);
begin
  if Assigned(OnCancelTask) then
    OnCancelTask(Self);
end;

procedure TZDepsForm.RefreshTheme;
begin
  ApplyTheme;
  Invalidate;
end;

procedure TZDepsForm.SetProjects(const Paths: TStrings);
var
  I: Integer;
begin
  if Paths = nil then
    Exit;
  ComboAssetProject.Items.BeginUpdate;
  ComboPyProject.Items.BeginUpdate;
  ComboUrlProject.Items.BeginUpdate;
  try
    ComboAssetProject.Items.Clear;
    ComboPyProject.Items.Clear;
    ComboUrlProject.Items.Clear;
    for I := 0 to Paths.Count - 1 do
      if Trim(Paths.Strings[I]) <> '' then
      begin
        ComboAssetProject.Items.Add(Trim(Paths.Strings[I]));
        ComboPyProject.Items.Add(Trim(Paths.Strings[I]));
        ComboUrlProject.Items.Add(Trim(Paths.Strings[I]));
      end;
  finally
    ComboAssetProject.Items.EndUpdate;
    ComboPyProject.Items.EndUpdate;
    ComboUrlProject.Items.EndUpdate;
  end;
end;

procedure TZDepsForm.SetCurrentProject(const Path: string);
begin
  if Trim(Path) <> '' then
  begin
    ComboAssetProject.Text := Trim(Path);
    ComboPyProject.Text := Trim(Path);
    ComboUrlProject.Text := Trim(Path);
    RefreshAssetDetail;
  end
  else
  begin
    if (ComboAssetProject.Text = '') and (ComboAssetProject.Items.Count > 0) then
      ComboAssetProject.ItemIndex := 0;
    if (ComboPyProject.Text = '') and (ComboPyProject.Items.Count > 0) then
      ComboPyProject.ItemIndex := 0;
    if (ComboUrlProject.Text = '') and (ComboUrlProject.Items.Count > 0) then
      ComboUrlProject.ItemIndex := 0;
  end;
end;

procedure TZDepsForm.SelectTab(Index: Integer);
begin
  if (Index >= 0) and (Index < PageDeps.PageCount) then
    PageDeps.ActivePageIndex := Index;
end;

procedure TZDepsForm.SetBusy(ABusy: Boolean);
begin
  FBusy := ABusy;
  BtnDownloadAsset.Enabled := not ABusy;
  BtnCreateEnv.Enabled := not ABusy;
  BtnDownloadUrl.Enabled := not ABusy;
  BtnAssetBrowseProject.Enabled := not ABusy;
  BtnPyBrowse.Enabled := not ABusy;
  BtnUrlBrowseProject.Enabled := not ABusy;
  BtnCancelDeps.Enabled := ABusy;
  if not ABusy then
    ProgressDeps.Position := 0;
end;

procedure TZDepsForm.UpdateTaskProgress(APercent: Integer; const StageText: string);
begin
  if APercent < 0 then
    APercent := 0;
  if APercent > 100 then
    APercent := 100;
  ProgressDeps.Position := APercent;
  if Trim(StageText) <> '' then
    LblDepsStatus.Caption := StageText;
end;

procedure TZDepsForm.ShowTabResult(TabIndex: Integer; Ok: Boolean; const Msg: string);
begin
  FLastResultTab := TabIndex;
  case TabIndex of
    0: MemoAssetResult.Text := Msg;
    1: MemoPyResult.Text := Msg;
    2: MemoUrlResult.Text := Msg;
  end;
  LblDepsStatus.Caption := Msg;
  if Ok then
    LblDepsStatus.Font.Color := GZPalette.Success
  else
    LblDepsStatus.Font.Color := GZPalette.Danger;
end;

procedure TZDepsForm.ShowErrorInActiveTab(const Msg: string);
var
  TabIdx: Integer;
begin
  TabIdx := PageDeps.ActivePageIndex;
  ShowTabResult(TabIdx, False, Msg);
end;

end.