unit ZStudio.SettingsForm;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, ExtCtrls, LCLType,
  ZStudio.Config, ZStudio.Env, ZStudio.Theme, ZStudio.UiKit;

type
  TZSettingsForm = class(TForm)
    PanelHeader: TZDialogHeader;
    PanelBody: TPanel;
    Lbl0: TLabel;
    CardEdit0: TZCardPanel;
    Edit0: TEdit;
    BtnBrowse0: TZFlatButton;
    Lbl1: TLabel;
    CardEdit1: TZCardPanel;
    Edit1: TEdit;
    BtnBrowse1: TZFlatButton;
    Lbl2: TLabel;
    CardEdit2: TZCardPanel;
    Edit2: TEdit;
    BtnBrowse2: TZFlatButton;
    Lbl3: TLabel;
    CardEdit3: TZCardPanel;
    Edit3: TEdit;
    BtnBrowse3: TZFlatButton;
    Lbl4: TLabel;
    CardEdit4: TZCardPanel;
    Edit4: TEdit;
    BtnBrowse4: TZFlatButton;
    Lbl5: TLabel;
    CardEdit5: TZCardPanel;
    Edit5: TEdit;
    BtnBrowse5: TZFlatButton;
    Lbl6: TLabel;
    CardEdit6: TZCardPanel;
    Edit6: TEdit;
    BtnBrowse6: TZFlatButton;
    LblPip: TLabel;
    CardPip: TZCardPanel;
    ComboPipMirror: TComboBox;
    BtnProbeEnv: TZFlatButton;
    PanelEnv: TPanel;
    LblEnvInfo: TLabel;
    CardEnv: TZCardPanel;
    MemoEnvInfo: TMemo;
    PanelBottom: TPanel;
    BtnPrepareEnv: TZFlatButton;
    BtnSave: TZFlatButton;
    BtnCancel: TZFlatButton;
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure BtnBrowseClick(Sender: TObject);
    procedure BtnProbeEnvClick(Sender: TObject);
    procedure BtnPrepareEnvClick(Sender: TObject);
    procedure BtnSaveClick(Sender: TObject);
    procedure BtnCancelClick(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
  private
    FCurrentPaths: TZStudioPaths;
    function EditAt(Idx: Integer): TEdit;
    procedure ApplyTheme;
    procedure FillPipMirror(const Choice: string);
  public
    OnSaveRequested: TNotifyEvent;
    OnPrepareEnvRequested: TNotifyEvent;
    procedure RefreshTheme;
    procedure LoadFromPaths(const Paths: TZStudioPaths);
    procedure ApplyToPaths(var Paths: TZStudioPaths);
    procedure RefreshEnvInfo(const Paths: TZStudioPaths);
    function SelectedPipMirrorKey: string;
  end;

var
  ZSettingsForm: TZSettingsForm;

implementation

{$R *.lfm}

function TZSettingsForm.EditAt(Idx: Integer): TEdit;
begin
  case Idx of
    0: Result := Edit0;
    1: Result := Edit1;
    2: Result := Edit2;
    3: Result := Edit3;
    4: Result := Edit4;
    5: Result := Edit5;
    6: Result := Edit6;
  else
    Result := nil;
  end;
end;

procedure TZSettingsForm.ApplyTheme;
var
  I: Integer;
  E: TEdit;
  Lbl: TLabel;
  Card: TZCardPanel;
begin
  Color := GZPalette.Bg;
  PanelHeader.Color := GZPalette.Header;
  PanelHeader.Invalidate;
  PanelBody.Color := GZPalette.Bg;
  PanelEnv.Color := GZPalette.Bg;
  PanelBottom.Color := GZPalette.Bg;
  for I := 0 to 6 do
  begin
    E := EditAt(I);
    StyleEdit(E);
    E.BorderStyle := bsNone;
    E.Font.Size := ZFontSizeCaption;
    Lbl := TLabel(FindComponent('Lbl' + IntToStr(I)));
    if Lbl <> nil then
      Lbl.Font.Color := GZPalette.Text;
    Card := TZCardPanel(FindComponent('CardEdit' + IntToStr(I)));
    if Card <> nil then
    begin
      Card.Color := GZPalette.Bg;
      Card.FillColor := GZPalette.InputBg;
      Card.BorderColor := GZPalette.Border;
      Card.Invalidate;
    end;
  end;
  CardPip.Color := GZPalette.Bg;
  CardPip.FillColor := GZPalette.InputBg;
  CardPip.BorderColor := GZPalette.Border;
  ComboPipMirror.Color := GZPalette.InputBg;
  ComboPipMirror.Font.Color := GZPalette.Text;
  ComboPipMirror.Font.Name := 'Microsoft YaHei UI';
  ComboPipMirror.Font.Size := ZFontSizeCaption;
  LblPip.Font.Color := GZPalette.Text;
  LblEnvInfo.Font.Color := GZPalette.Text;
  CardEnv.Color := GZPalette.Bg;
  CardEnv.FillColor := GZPalette.SurfaceAlt;
  CardEnv.BorderColor := GZPalette.Border;
  StyleMemo(MemoEnvInfo, GZPalette.SurfaceAlt);
  MemoEnvInfo.Font.Size := ZFontSizeCaption;
  ZInvalidateTree(Self);
end;

procedure TZSettingsForm.FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key = VK_ESCAPE then
  begin
    BtnCancelClick(nil);
    Key := 0;
  end
  else if (Key = VK_RETURN) and (ActiveControl <> MemoEnvInfo) and not (ActiveControl is TComboBox) then
  begin
    BtnSaveClick(nil);
    Key := 0;
  end;
end;

procedure TZSettingsForm.FormCreate(Sender: TObject);
begin
  KeyPreview := True;
  ApplyTheme;
end;

procedure TZSettingsForm.FormShow(Sender: TObject);
begin
  ApplyTheme;
  RefreshEnvInfo(FCurrentPaths);
end;

procedure TZSettingsForm.FillPipMirror(const Choice: string);
var
  I: Integer;
  Key: string;
begin
  Key := NormalizePipMirrorChoice(Choice);
  for I := 0 to High(PIP_MIRROR_CHOICE_KEYS) do
    if PIP_MIRROR_CHOICE_KEYS[I] = Key then
    begin
      ComboPipMirror.ItemIndex := I;
      Exit;
    end;
  ComboPipMirror.ItemIndex := 0;
end;

procedure TZSettingsForm.RefreshTheme;
begin
  ApplyTheme;
  Invalidate;
end;

procedure TZSettingsForm.LoadFromPaths(const Paths: TZStudioPaths);
begin
  FCurrentPaths := Paths;
  Edit0.Text := Paths.DemoRoot;
  Edit1.Text := Paths.InstallRoot;
  Edit2.Text := Paths.ModelsRoot;
  Edit3.Text := Paths.KnowledgeRoot;
  Edit4.Text := Paths.PmmakeExe;
  Edit5.Text := Paths.ModelscopeExe;
  Edit6.Text := Paths.PythonExe;
  FillPipMirror(GPipMirrorChoice);
  ApplyTheme;
  RefreshEnvInfo(Paths);
end;

procedure TZSettingsForm.ApplyToPaths(var Paths: TZStudioPaths);
begin
  Paths.DemoRoot := Trim(Edit0.Text);
  Paths.InstallRoot := Trim(Edit1.Text);
  Paths.ModelsRoot := Trim(Edit2.Text);
  Paths.KnowledgeRoot := Trim(Edit3.Text);
  Paths.PmmakeExe := Trim(Edit4.Text);
  Paths.ModelscopeExe := Trim(Edit5.Text);
  Paths.PythonExe := Trim(Edit6.Text);
end;

function PickText(const A, B: string): string;
begin
  if Trim(A) <> '' then
    Result := A
  else
    Result := B;
end;

procedure TZSettingsForm.RefreshEnvInfo(const Paths: TZStudioPaths);
var
  Info: TZStudioEnvInfo;
  L: TStringList;
begin
  FCurrentPaths := Paths;
  Info := DetectEnv(Paths);
  L := TStringList.Create;
  try
    L.Add('Python：' + PickText(Info.PythonExe, '未检测到（可在上方手动指定）'));
    L.Add('Git：' + PickText(Info.GitExe, '未检测到'));
    L.Add('pmmake：' + PickText(Info.PmmakeExe, '未检测到'));
    L.Add('ModelScope：' + PickText(Info.ModelscopeExe, '未检测到（首次准备环境时自动安装）'));
    if Trim(Info.ClExe) <> '' then
      L.Add('C/C++：MSVC ' + Info.ClExe)
    else if Trim(Info.GppExe) <> '' then
      L.Add('C/C++：g++ ' + Info.GppExe)
    else
      L.Add('C/C++：未检测到编译器');
    MemoEnvInfo.Text := L.Text;
  finally
    L.Free;
  end;
end;

function TZSettingsForm.SelectedPipMirrorKey: string;
begin
  if (ComboPipMirror.ItemIndex < 0) or (ComboPipMirror.ItemIndex > High(PIP_MIRROR_CHOICE_KEYS)) then
    Result := 'auto'
  else
    Result := PIP_MIRROR_CHOICE_KEYS[ComboPipMirror.ItemIndex];
end;

procedure TZSettingsForm.BtnBrowseClick(Sender: TObject);
var
  Idx: Integer;
  E: TEdit;
  DirDlg: TSelectDirectoryDialog;
  OpenDlg: TOpenDialog;
  StartDir: string;
begin
  Idx := TControl(Sender).Tag;
  E := EditAt(Idx);
  if E = nil then
    Exit;
  StartDir := Trim(E.Text);
  if Idx <= 3 then
  begin
    DirDlg := TSelectDirectoryDialog.Create(Self);
    try
      DirDlg.Title := '选择目录';
      if (StartDir <> '') and DirectoryExists(StartDir) then
        DirDlg.InitialDir := StartDir;
      if DirDlg.Execute then
        E.Text := DirDlg.FileName;
    finally
      DirDlg.Free;
    end;
  end
  else
  begin
    OpenDlg := TOpenDialog.Create(Self);
    try
      OpenDlg.Title := '选择可执行文件';
      OpenDlg.Filter := '可执行文件 (*.exe;*.cmd;*.bat)|*.exe;*.cmd;*.bat|所有文件 (*.*)|*.*';
      OpenDlg.Options := [ofFileMustExist];
      if (StartDir <> '') and DirectoryExists(ExtractFileDir(StartDir)) then
        OpenDlg.InitialDir := ExtractFileDir(StartDir);
      if OpenDlg.Execute then
        E.Text := OpenDlg.FileName;
    finally
      OpenDlg.Free;
    end;
  end;
end;

procedure TZSettingsForm.BtnProbeEnvClick(Sender: TObject);
var
  P: TZStudioPaths;
begin
  P := FCurrentPaths;
  ApplyToPaths(P);
  RefreshEnvInfo(P);
end;

procedure TZSettingsForm.BtnPrepareEnvClick(Sender: TObject);
begin
  if Assigned(OnPrepareEnvRequested) then
    OnPrepareEnvRequested(Self);
end;

procedure TZSettingsForm.BtnSaveClick(Sender: TObject);
begin
  if Assigned(OnSaveRequested) then
    OnSaveRequested(Self);
end;

procedure TZSettingsForm.BtnCancelClick(Sender: TObject);
begin
  Hide;
end;

end.