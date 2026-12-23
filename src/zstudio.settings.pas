unit ZStudio.Settings;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Dialogs, StdCtrls;

type
  TZStudioSettingsForm = class(TForm)
    lblSettingsTitle: TLabel;
    lblSettingsHelp: TLabel;
    lblRootCap: TLabel;
    edtRoot: TEdit;
    btnBrowse: TButton;
    lblSettingsHint: TLabel;
    lblSettingsFoot: TLabel;
    btnSave: TButton;
    btnCancel: TButton;
    dlgSelectDir: TSelectDirectoryDialog;
    procedure btnBrowseClick(Sender: TObject);
    procedure btnSaveClick(Sender: TObject);
    procedure btnCancelClick(Sender: TObject);
  public
    procedure BindRoot(const Root: string);
    function SelectedRoot: string;
  end;

var
  frmSettings: TZStudioSettingsForm;

implementation

{$R *.lfm}

procedure TZStudioSettingsForm.BindRoot(const Root: string);
begin
  edtRoot.Text := Root;
end;

function TZStudioSettingsForm.SelectedRoot: string;
begin
  Result := Trim(edtRoot.Text);
end;

procedure TZStudioSettingsForm.btnBrowseClick(Sender: TObject);
begin
  if Trim(edtRoot.Text) <> '' then
    dlgSelectDir.InitialDir := Trim(edtRoot.Text);
  if dlgSelectDir.Execute then
    edtRoot.Text := dlgSelectDir.FileName;
end;

procedure TZStudioSettingsForm.btnSaveClick(Sender: TObject);
begin
  ModalResult := mrOk;
  Close;
end;

procedure TZStudioSettingsForm.btnCancelClick(Sender: TObject);
begin
  ModalResult := mrCancel;
  Close;
end;

end.