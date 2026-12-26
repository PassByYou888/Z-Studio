unit ZStudio.Theme;

{ Z-Studio 2.10 theme palette shared by all LCL forms.
  All visible interfaces are standard LCL controls defined in .lfm files;
  this unit only assigns colors and fonts for the light / dark skin. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Windows, Graphics, Controls, Forms, StdCtrls, Grids, ComCtrls,
  ExtCtrls, Buttons, Dialogs;

type
  TZPalette = record
    Light: Boolean;
    Bg, Surface, SurfaceAlt, Header, Border: TColor;
    Text, Muted, Accent, AccentSoft: TColor;
    Success, Warning, Danger: TColor;
    RowReadyBg, RowReadyText, RowDimBg, RowDimText, SelectionBg: TColor;
    InputBg, GridLine, StatusBg, StatusText: TColor;
  end;

var
  GZPalette: TZPalette;

const
  { 字号令牌：96 DPI 下 9pt = 12px，为演示 UI 的最小字号；正文用 10pt。 }
  ZFontSizeMin = 9;
  ZFontSizeCaption = 9;
  ZFontSizeBody = 10;

procedure SetZTheme(ALight: Boolean);
function ThemeIsLight: Boolean;
procedure ApplyZFonts(AControl: TControl);
procedure SetLabelTone(ALabel: TLabel; AColor: TColor);
procedure StyleMemo(AMemo: TMemo; AReadOnlyBg: TColor);
procedure StyleEdit(AEdit: TEdit);
procedure StyleGrid(AGrid: TStringGrid; AFixedRows: Integer);
procedure StyleStatusBar(ABar: TStatusBar);

implementation

procedure SetZTheme(ALight: Boolean);
begin
  GZPalette.Light := ALight;
  if ALight then
  begin
    GZPalette.Bg := RGB(244, 247, 251);
    GZPalette.Surface := RGB(255, 255, 255);
    GZPalette.SurfaceAlt := RGB(239, 243, 249);
    GZPalette.Header := RGB(255, 255, 255);
    GZPalette.Border := RGB(208, 215, 226);
    GZPalette.Text := RGB(31, 41, 55);
    GZPalette.Muted := RGB(86, 101, 122);
    GZPalette.Accent := RGB(15, 108, 189);
    GZPalette.AccentSoft := RGB(230, 242, 251);
    GZPalette.Success := RGB(21, 128, 61);
    GZPalette.Warning := RGB(180, 83, 9);
    GZPalette.Danger := RGB(185, 28, 28);
    GZPalette.RowReadyBg := RGB(234, 246, 255);
    GZPalette.RowReadyText := RGB(11, 79, 108);
    GZPalette.RowDimBg := RGB(241, 245, 249);
    GZPalette.RowDimText := RGB(91, 107, 128); { #5B6B80：对 #F1F5F9 为 4.97:1 }
    GZPalette.SelectionBg := RGB(214, 234, 248);
    GZPalette.InputBg := RGB(255, 255, 255);
    GZPalette.GridLine := RGB(226, 232, 240);
    GZPalette.StatusBg := RGB(255, 255, 255);
    GZPalette.StatusText := RGB(51, 65, 85);
  end
  else
  begin
    GZPalette.Bg := RGB(17, 24, 39);
    GZPalette.Surface := RGB(31, 41, 55);
    GZPalette.SurfaceAlt := RGB(24, 33, 47);
    GZPalette.Header := RGB(24, 33, 47);
    GZPalette.Border := RGB(55, 65, 81);
    GZPalette.Text := RGB(243, 244, 246);
    GZPalette.Muted := RGB(156, 163, 175);
    GZPalette.Accent := RGB(56, 189, 248);
    GZPalette.AccentSoft := RGB(12, 74, 110);
    GZPalette.Success := RGB(74, 222, 128);
    GZPalette.Warning := RGB(251, 191, 36);
    GZPalette.Danger := RGB(248, 113, 113);
    GZPalette.RowReadyBg := RGB(18, 52, 71);
    GZPalette.RowReadyText := RGB(224, 242, 254);
    GZPalette.RowDimBg := RGB(21, 30, 43);
    GZPalette.RowDimText := RGB(124, 139, 161);
    GZPalette.SelectionBg := RGB(30, 58, 95);
    GZPalette.InputBg := RGB(17, 24, 39);
    GZPalette.GridLine := RGB(43, 54, 72);
    GZPalette.StatusBg := RGB(15, 22, 34);
    GZPalette.StatusText := RGB(203, 213, 225);
  end;
end;

function ThemeIsLight: Boolean;
begin
  Result := GZPalette.Light;
end;

procedure ApplyZFonts(AControl: TControl);
begin
  if AControl = nil then
    Exit;
  AControl.Font.Name := 'Microsoft YaHei UI';
  if AControl.Font.Size < 9 then
    AControl.Font.Size := 9;
end;

procedure SetLabelTone(ALabel: TLabel; AColor: TColor);
begin
  if ALabel <> nil then
  begin
    ALabel.Font.Color := AColor;
  end;
end;

procedure StyleMemo(AMemo: TMemo; AReadOnlyBg: TColor);
begin
  if AMemo = nil then
    Exit;
  AMemo.Color := AReadOnlyBg;
  AMemo.Font.Color := GZPalette.Text;
  AMemo.Font.Name := 'Microsoft YaHei UI';
  if AMemo.Font.Size < 9 then
    AMemo.Font.Size := 9;
  AMemo.BorderStyle := bsNone;
end;

procedure StyleEdit(AEdit: TEdit);
begin
  if AEdit = nil then
    Exit;
  AEdit.Color := GZPalette.InputBg;
  AEdit.Font.Color := GZPalette.Text;
  AEdit.Font.Name := 'Microsoft YaHei UI';
  if AEdit.Font.Size < 9 then
    AEdit.Font.Size := 9;
end;

procedure StyleGrid(AGrid: TStringGrid; AFixedRows: Integer);
begin
  if AGrid = nil then
    Exit;
  AGrid.Color := GZPalette.Surface;
  AGrid.FixedColor := GZPalette.SurfaceAlt;
  AGrid.Font.Color := GZPalette.Text;
  AGrid.Font.Name := 'Microsoft YaHei UI';
  if AGrid.Font.Size < 9 then
    AGrid.Font.Size := 9;
  AGrid.FixedRows := AFixedRows;
  AGrid.FixedCols := 0;
end;

procedure StyleStatusBar(ABar: TStatusBar);
begin
  if ABar = nil then
    Exit;
  ABar.Color := GZPalette.StatusBg;
  ABar.Font.Color := GZPalette.StatusText;
  ABar.Font.Name := 'Microsoft YaHei UI';
  if ABar.Font.Size < 9 then
    ABar.Font.Size := 9;
end;

initialization
  SetZTheme(True);

end.