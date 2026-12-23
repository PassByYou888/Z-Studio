unit ZStudio.Detail;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, Clipbrd, StdCtrls, ExtCtrls,
  ZStudio.Catalog, ZStudio.Config, ZStudio.Util;

type
  TZStudioDetailForm = class(TForm)
    pnlDetailHeader: TPanel;
    lblDetailHeader: TLabel;
    lblDetailSub: TLabel;
    pnlShot: TPanel;
    imgDetail: TImage;
    lblDetailProduct: TLabel;
    lblDetailMeta: TLabel;
    lblProblemCap: TLabel;
    lblDetailProblem: TLabel;
    lblScenarioCap: TLabel;
    lblDetailScenarios: TLabel;
    lblDetailIO: TLabel;
    lblDepsCap: TLabel;
    lblDetailDeps: TLabel;
    lblClickCap: TLabel;
    lblDetailClick: TLabel;
    lblRepoCap: TLabel;
    lblDetailRepo: TLabel;
    lblDetailStatus: TLabel;
    btnDetailLaunch: TButton;
    btnDetailRepo: TButton;
    btnDetailCopy: TButton;
    btnDetailClose: TButton;
    procedure FormCreate(Sender: TObject);
    procedure btnDetailLaunchClick(Sender: TObject);
    procedure btnDetailRepoClick(Sender: TObject);
    procedure btnDetailCopyClick(Sender: TObject);
    procedure btnDetailCloseClick(Sender: TObject);
  private
    FItem: TZStudioItem;
    FAssetPath: string;
    FExePath: string;
    FDemoRoot: string;
    FReady: Boolean;
  public
    procedure BindItem(AItem: TZStudioItem; const AAssetPath, AExePath, ADemoRoot: string;
      AReady: Boolean);
  end;

var
  frmDetail: TZStudioDetailForm;

implementation

{$R *.lfm}

procedure TZStudioDetailForm.FormCreate(Sender: TObject);
begin
  FItem := nil;
  FReady := False;
end;

procedure TZStudioDetailForm.BindItem(AItem: TZStudioItem;
  const AAssetPath, AExePath, ADemoRoot: string; AReady: Boolean);
var
  ReadyText, ServiceText: string;
begin
  FItem := AItem;
  FAssetPath := AAssetPath;
  FExePath := AExePath;
  FDemoRoot := ADemoRoot;
  FReady := AReady;
  if AItem = nil then
    Exit;

  lblDetailHeader.Caption := AItem.Title;
  lblDetailProduct.Caption := AItem.Product + ' · ' + AItem.Subtitle;

  if AReady then
    ReadyText := '本机已就绪'
  else
    ReadyText := '本机未就绪';
  if AItem.RequiresLocalService then
    ServiceText := '需要先启动本地服务'
  else
    ServiceText := '可直接启动';
  lblDetailMeta.Caption := AItem.Status + ' · ' + AItem.DomainName + ' · ' +
    ReadyText + ' · ' + ServiceText;

  lblDetailProblem.Caption := AItem.Problem;
  lblDetailScenarios.Caption := AItem.ScenariosText;
  lblDetailIO.Caption := '输入输出：' + AItem.InputOutput;
  lblDetailDeps.Caption := AItem.Dependencies + #13#10 + AItem.StatusNote;
  lblDetailClick.Caption := AItem.ClickPath;
  lblDetailRepo.Caption := AItem.Repo;

  if AReady then
  begin
    btnDetailLaunch.Enabled := True;
    btnDetailLaunch.Caption := '启动 Demo';
    lblDetailStatus.Caption := '本机状态：已找到 Demo 程序。Z-Studio 只负责唤起，不自动拉起模型服务。';
  end
  else
  begin
    btnDetailLaunch.Enabled := False;
    btnDetailLaunch.Caption := '本机未就绪';
    lblDetailStatus.Caption := '本机状态：未找到 Demo 程序，请先返回主界面设置 Demo 目录。';
  end;

  if FileExists(AAssetPath) then
  begin
    try
      imgDetail.Picture.LoadFromFile(AAssetPath);
    except
      imgDetail.Picture.Clear;
    end;
  end
  else
    imgDetail.Picture.Clear;
end;

procedure TZStudioDetailForm.btnDetailLaunchClick(Sender: TObject);
var
  PID: Integer;
  ErrMsg: string;
begin
  if FItem = nil then
    Exit;
  if (not FReady) or (not FileExists(FExePath)) then
  begin
    ShowMessage('本机尚未就绪：请先返回主界面设置 Demo 目录。');
    Exit;
  end;
  if FItem.RequiresLocalService then
  begin
    if MessageDlg(
      FItem.Product + ' 需要先启动对应的本地服务。'#13#10 +
      'Z-Studio 只负责唤起 Demo，不会自动拉起模型服务。仍然打开吗？',
      mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
    begin
      lblDetailStatus.Caption := '已取消启动：请先启动本地服务，再点击启动。';
      Exit;
    end;
  end;
  if LaunchProcess(FExePath, PID, ErrMsg) then
    lblDetailStatus.Caption := '已启动：' + FItem.Product + '（PID ' + IntToStr(PID) + '）'
  else
  begin
    lblDetailStatus.Caption := '启动失败：' + ErrMsg;
    MessageDlg('启动失败：' + ErrMsg, mtError, [mbOK], 0);
  end;
end;

procedure TZStudioDetailForm.btnDetailRepoClick(Sender: TObject);
begin
  if FItem = nil then
    Exit;
  if OpenExternalUrl(FItem.Repo) then
    lblDetailStatus.Caption := '已请求打开系统浏览器：' + FItem.Repo
  else
    MessageDlg('无法打开系统浏览器，请手动访问：' + FItem.Repo, mtError, [mbOK], 0);
end;

procedure TZStudioDetailForm.btnDetailCopyClick(Sender: TObject);
begin
  if FItem = nil then
    Exit;
  Clipboard.AsText := FItem.Repo;
  lblDetailStatus.Caption := '已复制仓库链接（只复制链接，不采集任何信息）。';
end;

procedure TZStudioDetailForm.btnDetailCloseClick(Sender: TObject);
begin
  ModalResult := mrCancel;
  Close;
end;

end.