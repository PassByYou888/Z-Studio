unit ZStudio.Settings;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Dialogs, StdCtrls, ZStudio.Config;

type
  TZStudioSettingsForm = class(TForm)
    lblSettingsTitle: TLabel;
    lblSettingsHelp: TLabel;
    lblDemoCap: TLabel;
    edtDemoRoot: TEdit;
    btnBrowse0: TButton;
    lblInstallCap: TLabel;
    edtInstallRoot: TEdit;
    btnBrowse1: TButton;
    lblModelsCap: TLabel;
    edtModelsRoot: TEdit;
    btnBrowse2: TButton;
    lblKnowledgeCap: TLabel;
    edtKnowledgeRoot: TEdit;
    btnBrowse3: TButton;
    lblPmmakeCap: TLabel;
    edtPmmake: TEdit;
    btnBrowse4: TButton;
    lblModelscopeCap: TLabel;
    edtModelscope: TEdit;
    btnBrowse5: TButton;
    btnSave: TButton;
    btnCancel: TButton;
    dlgSelectDir: TSelectDirectoryDialog;
    dlgSelectFile: TOpenDialog;
    procedure btnBrowseClick(Sender: TObject);
    procedure btnSaveClick(Sender: TObject);
    procedure btnCancelClick(Sender: TObject);
  private
    FPaths: TZStudioPaths;
  public
    procedure SetPaths(const Paths: TZStudioPaths);
    function GetPaths: TZStudioPaths;
  end;

implementation

{$R *.lfm}

procedure TZStudioSettingsForm.SetPaths(const Paths: TZStudioPaths);
begin
  FPaths := Paths;
  edtDemoRoot.Text := Paths.DemoRoot;
  edtInstallRoot.Text := Paths.InstallRoot;
  edtModelsRoot.Text := Paths.ModelsRoot;
  edtKnowledgeRoot.Text := Paths.KnowledgeRoot;
  edtPmmake.Text := Paths.PmmakeExe;
  edtModelscope.Text := Paths.ModelscopeExe;
end;

function TZStudioSettingsForm.GetPaths: TZStudioPaths;
begin
  FPaths.DemoRoot := Trim(edtDemoRoot.Text);
  FPaths.InstallRoot := Trim(edtInstallRoot.Text);
  FPaths.ModelsRoot := Trim(edtModelsRoot.Text);
  FPaths.KnowledgeRoot := Trim(edtKnowledgeRoot.Text);
  FPaths.PmmakeExe := Trim(edtPmmake.Text);
  FPaths.ModelscopeExe := Trim(edtModelscope.Text);
  Result := FPaths;
end;

procedure TZStudioSettingsForm.btnBrowseClick(Sender: TObject);
var
  BtnTag: Integer;
  Edit: TEdit;
begin
  BtnTag := (Sender as TButton).Tag;
  case BtnTag of
    0: Edit := edtDemoRoot;
    1: Edit := edtInstallRoot;
    2: Edit := edtModelsRoot;
    3: Edit := edtKnowledgeRoot;
    4: Edit := edtPmmake;
    5: Edit := edtModelscope;
  else
    Edit := nil;
  end;
  if Edit = nil then
    Exit;
  if BtnTag <= 3 then
  begin
    if DirectoryExists(Edit.Text) then
      dlgSelectDir.InitialDir := Edit.Text;
    if dlgSelectDir.Execute then
      Edit.Text := dlgSelectDir.FileName;
  end
  else
  begin
    if FileExists(Edit.Text) then
      dlgSelectFile.InitialDir := ExtractFileDir(Edit.Text);
    if dlgSelectFile.Execute then
      Edit.Text := dlgSelectFile.FileName;
  end;
end;

procedure TZStudioSettingsForm.btnSaveClick(Sender: TObject);
begin
  FPaths := GetPaths;
  ModalResult := mrOk;
end;

procedure TZStudioSettingsForm.btnCancelClick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

end.