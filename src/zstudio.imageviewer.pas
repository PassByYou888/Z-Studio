unit ZStudio.ImageViewer;

{ Z-Studio 2.11 demo preview image viewer.
  Preview images are no longer embedded in the client: each TZDemoImage
  carries an online URL (served by zpascal.net), which is fetched on demand
  and cached on disk by ZStudio.Config.RuntimeImageBytes. All visible
  controls are defined in zstudio.imageviewer.lfm; this unit only binds the
  TImage/Picture data and navigation. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ExtCtrls, StdCtrls,
  LCLType, ZStudio.Store, ZStudio.Theme, ZStudio.Config, ZStudio.UiKit;

type
  TZImageViewerForm = class(TForm)
    PanelHeader: TZDialogHeader;
    LblViewerCounter: TLabel;
    PanelStage: TPanel;
    ImagePreview: TImage;
    PanelBottom: TPanel;
    LblViewerCaption: TLabel;
    LblViewerHint: TLabel;
    BtnPrev: TZFlatButton;
    BtnNext: TZFlatButton;
    BtnSave: TZFlatButton;
    BtnClose: TZFlatButton;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormResize(Sender: TObject);
    procedure BtnPrevClick(Sender: TObject);
    procedure BtnNextClick(Sender: TObject);
    procedure BtnSaveClick(Sender: TObject);
    procedure BtnCloseClick(Sender: TObject);
  private
    FImages: TList;
    FIndex: Integer;
    FTitle: string;
    procedure RefreshTheme;
    procedure LayoutStage;
    procedure ShowIndex(AIndex: Integer);
    procedure UpdateControls;
  public
    procedure ShowFor(const ATitle: string; AImages: TList; AIndex: Integer; AModal: Boolean = True);
    function HasPicture: Boolean;
  end;

implementation

{$R *.lfm}

procedure TZImageViewerForm.FormCreate(Sender: TObject);
begin
  FImages := nil;
  FIndex := 0;
  FTitle := '';
  RefreshTheme;
end;

procedure TZImageViewerForm.FormDestroy(Sender: TObject);
begin
  FImages := nil;
end;

procedure TZImageViewerForm.RefreshTheme;
begin
  Color := GZPalette.Bg;
  PanelHeader.Color := GZPalette.Header;
  PanelHeader.Invalidate;
  PanelStage.Color := GZPalette.Bg;
  PanelBottom.Color := GZPalette.Surface;
  LblViewerCounter.Font.Color := GZPalette.Muted;
  LblViewerCaption.Font.Color := GZPalette.Text;
  LblViewerHint.Font.Color := GZPalette.Muted;
  ZInvalidateTree(Self);
end;

procedure TZImageViewerForm.LayoutStage;
begin
  if (PanelStage = nil) or (ImagePreview = nil) then
    Exit;
  ImagePreview.SetBounds(14, 10, PanelStage.ClientWidth - 28, PanelStage.ClientHeight - 20);
end;

procedure TZImageViewerForm.UpdateControls;
var
  N: Integer;
begin
  N := 0;
  if FImages <> nil then
    N := FImages.Count;
  if N <= 0 then
  begin
    LblViewerCounter.Caption := '0 / 0';
    LblViewerCaption.Caption := '当前项目暂无可用的在线预览图。';
    BtnPrev.Enabled := False;
    BtnNext.Enabled := False;
    BtnSave.Enabled := False;
    Exit;
  end;
  if FIndex < 0 then FIndex := 0;
  if FIndex >= N then FIndex := N - 1;
  LblViewerCounter.Caption := IntToStr(FIndex + 1) + ' / ' + IntToStr(N);
  BtnPrev.Enabled := N > 1;
  BtnNext.Enabled := N > 1;
  BtnSave.Enabled := True;
end;

procedure TZImageViewerForm.ShowIndex(AIndex: Integer);
var
  Img: TZDemoImage;
  MS: TMemoryStream;
begin
  if (FImages = nil) or (FImages.Count = 0) then
  begin
    ImagePreview.Picture.Graphic := nil;
    UpdateControls;
    Exit;
  end;
  if AIndex < 0 then AIndex := 0;
  if AIndex >= FImages.Count then AIndex := FImages.Count - 1;
  FIndex := AIndex;
  Img := TZDemoImage(FImages[FIndex]);
  ImagePreview.Picture.Graphic := nil;
  if (Img <> nil) and (Length(Img.Data) = 0) and (Trim(Img.Url) <> '') then
    Img.Data := RuntimeImageBytes(Img.Url);
  if (Img <> nil) and (Length(Img.Data) > 0) then
  begin
    MS := TMemoryStream.Create;
    try
      MS.WriteBuffer(Img.Data[1], Length(Img.Data));
      MS.Position := 0;
      try
        ImagePreview.Picture.LoadFromStream(MS);
      except
        ImagePreview.Picture.Graphic := nil;
      end;
    finally
      MS.Free;
    end;
  end;
  if (Img <> nil) and (Trim(Img.Caption) <> '') then
    LblViewerCaption.Caption := Img.Caption
  else
    LblViewerCaption.Caption := FTitle;
  UpdateControls;
end;

function TZImageViewerForm.HasPicture: Boolean;
begin
  Result := (ImagePreview <> nil) and (ImagePreview.Picture.Graphic <> nil) and
    (not ImagePreview.Picture.Graphic.Empty);
end;

procedure TZImageViewerForm.ShowFor(const ATitle: string; AImages: TList; AIndex: Integer; AModal: Boolean);
begin
  FTitle := ATitle;
  FImages := AImages;
  FIndex := AIndex;
  PanelHeader.Title := ATitle + ' · 预览图';
  Caption := ATitle + ' · 预览图 - Z-Studio';
  RefreshTheme;
  ShowIndex(FIndex);
  LayoutStage;
  if AModal then
    ShowModal
  else
  begin
    Show;
    BringToFront;
  end;
end;

procedure TZImageViewerForm.FormResize(Sender: TObject);
begin
  LayoutStage;
end;

procedure TZImageViewerForm.FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key = VK_LEFT then
  begin
    ShowIndex(FIndex - 1);
    Key := 0;
  end
  else if Key = VK_RIGHT then
  begin
    ShowIndex(FIndex + 1);
    Key := 0;
  end
  else if Key = VK_ESCAPE then
  begin
    Close;
    Key := 0;
  end;
end;

procedure TZImageViewerForm.BtnPrevClick(Sender: TObject);
begin
  if (FImages <> nil) and (FImages.Count > 0) then
    ShowIndex((FIndex - 1 + FImages.Count) mod FImages.Count);
end;

procedure TZImageViewerForm.BtnNextClick(Sender: TObject);
begin
  if (FImages <> nil) and (FImages.Count > 0) then
    ShowIndex((FIndex + 1) mod FImages.Count);
end;

procedure TZImageViewerForm.BtnSaveClick(Sender: TObject);
var
  Dlg: TSaveDialog;
  Img: TZDemoImage;
  FS: TFileStream;
begin
  if (FImages = nil) or (FIndex < 0) or (FIndex >= FImages.Count) then
    Exit;
  Img := TZDemoImage(FImages[FIndex]);
  if (Img <> nil) and (Length(Img.Data) = 0) and (Trim(Img.Url) <> '') then
    Img.Data := RuntimeImageBytes(Img.Url);
  if (Img = nil) or (Length(Img.Data) = 0) then
  begin
    MessageDlg('预览图尚未从网站加载成功，请检查网络后重试。', mtInformation, [mbOK], 0);
    Exit;
  end;
  Dlg := TSaveDialog.Create(Self);
  try
    Dlg.Title := '保存预览图';
    Dlg.Filter := 'JPEG 图片|*.jpg|所有文件|*.*';
    Dlg.DefaultExt := 'jpg';
    Dlg.FileName := 'zstudio-preview-' + IntToStr(FIndex + 1) + '.jpg';
    if Dlg.Execute then
    begin
      FS := TFileStream.Create(Dlg.FileName, fmCreate);
      try
        FS.WriteBuffer(Img.Data[1], Length(Img.Data));
      finally
        FS.Free;
      end;
      MessageDlg('已保存：' + Dlg.FileName, mtInformation, [mbOK], 0);
    end;
  finally
    Dlg.Free;
  end;
end;

procedure TZImageViewerForm.BtnCloseClick(Sender: TObject);
begin
  Close;
end;

end.
