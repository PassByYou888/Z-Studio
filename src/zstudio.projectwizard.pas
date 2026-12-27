unit ZStudio.ProjectWizard;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, ExtCtrls, LCLType,
  Clipbrd, ZStudio.Config, ZStudio.Projects, ZStudio.Theme, ZStudio.UiKit;

type
  TZIntegrateRequestEvent = procedure(const AName, AProjectDir, ARepoDir: string) of object;

  TZProjectWizardForm = class(TForm)
    PanelHeader: TZDialogHeader;
    PanelBody: TPanel;
    LblName: TLabel;
    CardName: TZCardPanel;
    EditName: TEdit;
    LblProjDir: TLabel;
    CardProjDir: TZCardPanel;
    EditProjDir: TEdit;
    BtnBrowseProject: TZFlatButton;
    LblRepoDir: TLabel;
    CardRepoDir: TZCardPanel;
    EditRepoDir: TEdit;
    BtnBrowseRepo: TZFlatButton;
    LblRepos: TLabel;
    CardList: TZCardPanel;
    ListBoxRepos: TListBox;
    LblStatus: TLabel;
    CardResult: TZCardPanel;
    MemoResult: TMemo;
    PanelBottom: TPanel;
    BtnIntegrate: TZFlatButton;
    BtnOpenProject: TZFlatButton;
    BtnCopyUses: TZFlatButton;
    BtnClose: TZFlatButton;
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure BtnBrowseProjectClick(Sender: TObject);
    procedure BtnBrowseRepoClick(Sender: TObject);
    procedure EditRepoDirChange(Sender: TObject);
    procedure ListBoxReposClick(Sender: TObject);
    procedure BtnIntegrateClick(Sender: TObject);
    procedure BtnOpenProjectClick(Sender: TObject);
    procedure BtnCopyUsesClick(Sender: TObject);
    procedure BtnCloseClick(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
  private
    FRepoDirs: TStringList;
    FLastResult: TZProjectIntegrationResult;
    FHasResult: Boolean;
    FBusy: Boolean;
    procedure ApplyTheme;
    procedure UpdateHint;
  public
    OnIntegrateRequested: TZIntegrateRequestEvent;
    procedure RefreshTheme;
    procedure SetRepoChoices(const ADirs, ADisplayNames: TStrings);
    procedure ResetForm(const ADefaultName, ADefaultProjectDir, ADefaultRepoDir: string);
    procedure SetBusy(ABusy: Boolean);
    procedure SetStatusText(const S: string);
    procedure ShowIntegrationResult(const R: TZProjectIntegrationResult);
    procedure ShowErrorResult(const Msg: string);
    procedure FocusName;
  end;

var
  ZProjectWizardForm: TZProjectWizardForm;

implementation

{$R *.lfm}

procedure TZProjectWizardForm.ApplyTheme;
begin
  Color := GZPalette.Bg;
  PanelHeader.Color := GZPalette.Header;
  PanelHeader.Invalidate;
  PanelBody.Color := GZPalette.Bg;
  PanelBottom.Color := GZPalette.Bg;
  LblName.Font.Color := GZPalette.Text;
  LblProjDir.Font.Color := GZPalette.Text;
  LblRepoDir.Font.Color := GZPalette.Text;
  LblRepos.Font.Color := GZPalette.Muted;
  LblStatus.Font.Color := GZPalette.Muted;
  CardName.Color := GZPalette.Bg; CardName.FillColor := GZPalette.InputBg; CardName.BorderColor := GZPalette.Border; CardName.Invalidate;
  CardProjDir.Color := GZPalette.Bg; CardProjDir.FillColor := GZPalette.InputBg; CardProjDir.BorderColor := GZPalette.Border; CardProjDir.Invalidate;
  CardRepoDir.Color := GZPalette.Bg; CardRepoDir.FillColor := GZPalette.InputBg; CardRepoDir.BorderColor := GZPalette.Border; CardRepoDir.Invalidate;
  CardList.Color := GZPalette.Bg; CardList.FillColor := GZPalette.Surface; CardList.BorderColor := GZPalette.Border; CardList.Invalidate;
  CardResult.Color := GZPalette.Bg; CardResult.FillColor := GZPalette.SurfaceAlt; CardResult.BorderColor := GZPalette.Border; CardResult.Invalidate;
  StyleEdit(EditName); EditName.BorderStyle := bsNone; EditName.Font.Size := ZFontSizeCaption;
  StyleEdit(EditProjDir); EditProjDir.BorderStyle := bsNone; EditProjDir.Font.Size := ZFontSizeCaption;
  StyleEdit(EditRepoDir); EditRepoDir.BorderStyle := bsNone; EditRepoDir.Font.Size := ZFontSizeCaption;
  StyleMemo(MemoResult, GZPalette.SurfaceAlt);
  MemoResult.Font.Size := ZFontSizeCaption;
  ListBoxRepos.Color := GZPalette.Surface;
  ListBoxRepos.Font.Color := GZPalette.Text;
  ListBoxRepos.Font.Name := 'Microsoft YaHei UI';
  ListBoxRepos.Font.Size := ZFontSizeCaption;
  ZInvalidateTree(Self);
end;

procedure TZProjectWizardForm.FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key = VK_ESCAPE then
  begin
    BtnCloseClick(nil);
    Key := 0;
  end;
end;

procedure TZProjectWizardForm.FormCreate(Sender: TObject);
begin
  KeyPreview := True;
  FRepoDirs := TStringList.Create;
  ApplyTheme;
end;

procedure TZProjectWizardForm.FormShow(Sender: TObject);
begin
  ApplyTheme;
  UpdateHint;
end;

procedure TZProjectWizardForm.UpdateHint;
var
  Dir: string;
begin
  Dir := Trim(EditProjDir.Text);
  LblStatus.Font.Color := GZPalette.Muted;
  if FBusy then
  begin
    LblStatus.Caption := '正在调用 pmmake 分析目录、写入相对引用并生成工程配置，请稍候…';
    Exit;
  end;
  if Dir = '' then
    LblStatus.Caption := '选择已有工程目录，或输入一个新目录自动新建工程。'
  else if DirectoryExists(Dir) then
  begin
    if FileExists(IncludeTrailingPathDelimiter(Dir) + 'pmmake.pms') then
      LblStatus.Caption := '检测到已有 pmmake.pms：保留原配置并追加相对 unitpath 引用。'
    else
      LblStatus.Caption := '检测到已有工程目录：自动识别现有 Pascal 工程并生成引用。';
  end
  else
    LblStatus.Caption := '新工程：将自动创建 .lpr 与 pmmake.pms，并生成工程文件。';
end;

procedure TZProjectWizardForm.SetRepoChoices(const ADirs, ADisplayNames: TStrings);
var
  I: Integer;
  DispName: string;
begin
  FRepoDirs.Clear;
  ListBoxRepos.Items.Clear;
  if ADirs <> nil then
    for I := 0 to ADirs.Count - 1 do
    begin
      FRepoDirs.Add(ADirs[I]);
      if (ADisplayNames <> nil) and (I < ADisplayNames.Count) then
        DispName := ADisplayNames[I]
      else
        DispName := ExtractFileName(ExcludeTrailingPathDelimiter(ADirs[I]));
      ListBoxRepos.Items.Add(DispName + '  ·  ' + ADirs[I]);
    end;
end;

procedure TZProjectWizardForm.RefreshTheme;
begin
  ApplyTheme;
  Invalidate;
end;

procedure TZProjectWizardForm.ResetForm(const ADefaultName, ADefaultProjectDir, ADefaultRepoDir: string);
begin
  FHasResult := False;
  FBusy := False;
  EditName.Text := ADefaultName;
  EditProjDir.Text := ADefaultProjectDir;
  EditRepoDir.Text := ADefaultRepoDir;
  MemoResult.Text := '';
  BtnIntegrate.Enabled := True;
  BtnOpenProject.Enabled := True;
  BtnCopyUses.Enabled := True;
  UpdateHint;
  ApplyTheme;
end;

procedure TZProjectWizardForm.FocusName;
begin
  if CanFocus then
    try
      EditName.SetFocus;
      EditName.SelStart := Length(EditName.Text);
    except
    end;
end;

procedure TZProjectWizardForm.SetBusy(ABusy: Boolean);
begin
  FBusy := ABusy;
  BtnIntegrate.Enabled := not ABusy;
  BtnBrowseProject.Enabled := not ABusy;
  BtnBrowseRepo.Enabled := not ABusy;
  ListBoxRepos.Enabled := not ABusy;
  UpdateHint;
end;

procedure TZProjectWizardForm.SetStatusText(const S: string);
begin
  LblStatus.Caption := S;
end;

procedure TZProjectWizardForm.ShowIntegrationResult(const R: TZProjectIntegrationResult);
var
  L: TStringList;
begin
  FLastResult := R;
  FHasResult := True;
  BtnIntegrate.Enabled := True;
  BtnOpenProject.Enabled := True;
  BtnCopyUses.Enabled := Trim(R.SampleUses) <> '';
  LblStatus.Caption := '已接入，现在可以用仓库代码了。';
  LblStatus.Font.Color := GZPalette.Success;
  L := TStringList.Create;
  try
    L.Add('接入成功');
    L.Add('工程：' + R.ProjectName + '（' + R.ProjectKind + '）');
    L.Add('工程目录：' + R.ProjectDir);
    L.Add('引用仓库：' + R.RepoName + '  →  ' + R.RepoDir);
    L.Add('pmmake 配置：' + R.PmmakeFile);
    L.Add('相对引用目录：' + IntToStr(R.UnitDirCount) + ' 个');
    if Trim(R.UnitPaths) <> '' then
    begin
      L.Add('');
      L.Add('unitpath：');
      L.Add(R.UnitPaths);
    end;
    if Trim(R.SampleUses) <> '' then
    begin
      L.Add('');
      L.Add('在工程单元中加入：');
      L.Add(R.SampleUses);
    end;
    if Trim(R.GeneratedFiles) <> '' then
    begin
      L.Add('');
      L.Add('已生成 / 更新：');
      L.Add(R.GeneratedFiles);
    end;
    if Trim(R.Message) <> '' then
    begin
      L.Add('');
      L.Add(R.Message);
    end;
    MemoResult.Text := L.Text;
  finally
    L.Free;
  end;
end;

procedure TZProjectWizardForm.ShowErrorResult(const Msg: string);
begin
  BtnIntegrate.Enabled := True;
  LblStatus.Caption := '接入失败：' + Msg;
  LblStatus.Font.Color := GZPalette.Danger;
  if Trim(MemoResult.Text) = '' then
    MemoResult.Text := '接入失败：' + Msg;
end;

procedure TZProjectWizardForm.BtnBrowseProjectClick(Sender: TObject);
var
  Dlg: TSelectDirectoryDialog;
begin
  Dlg := TSelectDirectoryDialog.Create(Self);
  try
    Dlg.Title := '选择你的 Pascal 工程目录（也可选一个空目录新建工程）';
    if DirectoryExists(Trim(EditProjDir.Text)) then
      Dlg.InitialDir := Trim(EditProjDir.Text)
    else
      Dlg.InitialDir := IncludeTrailingPathDelimiter(LocalAppDir);
    if Dlg.Execute then
    begin
      EditProjDir.Text := ExcludeTrailingPathDelimiter(Dlg.FileName);
      UpdateHint;
    end;
  finally
    Dlg.Free;
  end;
end;

procedure TZProjectWizardForm.BtnBrowseRepoClick(Sender: TObject);
var
  Dlg: TSelectDirectoryDialog;
begin
  Dlg := TSelectDirectoryDialog.Create(Self);
  try
    Dlg.Title := '选择已下载或已克隆的 Pascal 开源仓库目录';
    if DirectoryExists(Trim(EditRepoDir.Text)) then
      Dlg.InitialDir := Trim(EditRepoDir.Text)
    else
      Dlg.InitialDir := IncludeTrailingPathDelimiter(LocalAppDir);
    if Dlg.Execute then
      EditRepoDir.Text := ExcludeTrailingPathDelimiter(Dlg.FileName);
  finally
    Dlg.Free;
  end;
end;

procedure TZProjectWizardForm.EditRepoDirChange(Sender: TObject);
begin
  if not FBusy then
    UpdateHint;
end;

procedure TZProjectWizardForm.ListBoxReposClick(Sender: TObject);
begin
  if (ListBoxRepos.ItemIndex >= 0) and (ListBoxRepos.ItemIndex < FRepoDirs.Count) then
    EditRepoDir.Text := FRepoDirs[ListBoxRepos.ItemIndex];
end;

procedure TZProjectWizardForm.BtnIntegrateClick(Sender: TObject);
var
  AppName, ProjDir, RepoDir: string;
begin
  if FBusy then
    Exit;
  AppName := Trim(EditName.Text);
  ProjDir := Trim(EditProjDir.Text);
  RepoDir := Trim(EditRepoDir.Text);
  if AppName = '' then
  begin
    LblStatus.Caption := '请先填写工程名，例如 MyPascalApp。';
    LblStatus.Font.Color := GZPalette.Danger;
    if CanFocus then
      EditName.SetFocus;
    Exit;
  end;
  if ProjDir = '' then
  begin
    LblStatus.Caption := '请选择或填写你的工程目录。';
    LblStatus.Font.Color := GZPalette.Danger;
    if CanFocus then
      EditProjDir.SetFocus;
    Exit;
  end;
  if RepoDir = '' then
  begin
    LblStatus.Caption := '请从列表中选择已下载仓库，或点“浏览仓库”指定目录。';
    LblStatus.Font.Color := GZPalette.Danger;
    if CanFocus then
      EditRepoDir.SetFocus;
    Exit;
  end;
  if not DirectoryExists(RepoDir) then
  begin
    LblStatus.Caption := '仓库目录不存在：' + RepoDir;
    LblStatus.Font.Color := GZPalette.Danger;
    Exit;
  end;
  MemoResult.Text := '';
  FHasResult := False;
  if Assigned(OnIntegrateRequested) then
    OnIntegrateRequested(AppName, ProjDir, RepoDir);
end;

procedure TZProjectWizardForm.BtnOpenProjectClick(Sender: TObject);
var
  Dir: string;
begin
  if FHasResult then
    Dir := FLastResult.ProjectDir
  else
    Dir := Trim(EditProjDir.Text);
  if (Dir <> '') and DirectoryExists(Dir) then
  begin
    if not OpenFolder(Dir) then
      ShowErrorResult('无法打开目录：' + Dir);
  end
  else
    LblStatus.Caption := '目录尚不存在：' + Dir;
end;

procedure TZProjectWizardForm.BtnCopyUsesClick(Sender: TObject);
begin
  if FHasResult and (Trim(FLastResult.SampleUses) <> '') then
  begin
    Clipboard.AsText := FLastResult.SampleUses;
    LblStatus.Caption := '已复制 uses 示例，粘贴到你的工程单元即可使用仓库代码。';
    LblStatus.Font.Color := GZPalette.Success;
  end
  else
    LblStatus.Caption := '尚无 uses 示例；接入成功后可在此复制。';
end;

procedure TZProjectWizardForm.BtnCloseClick(Sender: TObject);
begin
  Hide;
end;

end.