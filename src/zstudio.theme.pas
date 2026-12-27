unit ZStudio.Theme;

{ Z-Studio 2.15 theme tokens shared by the rendered shell and all LCL dialogs.
  The 2.15 "Flux Workbench" language uses an indigo / teal accent pair,
  milky layered surfaces in light mode and midnight-blue layers in dark mode. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Windows, Graphics, Controls, Forms, StdCtrls, Grids, ComCtrls,
  ExtCtrls, Buttons, Dialogs;

type
  TZPalette = record
    Light: Boolean;
    Bg, Surface, SurfaceAlt, Header, Border, BorderSoft: TColor;
    Text, Muted, Accent, AccentHover, AccentSoft: TColor;
    Success, Warning, Danger, DangerSoft: TColor;
    RowReadyBg, RowReadyText, RowDimBg, RowDimText, SelectionBg: TColor;
    InputBg, GridLine, StatusBg, StatusText: TColor;
  end;

var
  GZPalette: TZPalette;

const
  { 字号令牌：96 DPI 下 9pt = 12px，正文 10pt = 13.3px。 }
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
    GZPalette.Bg := RGB(243, 245, 251);
    GZPalette.Surface := RGB(255, 255, 255);
    GZPalette.SurfaceAlt := RGB(241, 244, 250);
    GZPalette.Header := RGB(255, 255, 255);
    GZPalette.Border := RGB(220, 227, 239);
    GZPalette.BorderSoft := RGB(234, 239, 247);
    GZPalette.Text := RGB(15, 23, 42);
    GZPalette.Muted := RGB(92, 107, 130);
    GZPalette.Accent := RGB(67, 56, 202);
    GZPalette.AccentHover := RGB(55, 48, 163);
    GZPalette.AccentSoft := RGB(238, 242, 255);
    GZPalette.Success := RGB(21, 128, 61);
    GZPalette.Warning := RGB(180, 83, 9);
    GZPalette.Danger := RGB(190, 18, 60);
    GZPalette.DangerSoft := RGB(255, 228, 233);
    GZPalette.RowReadyBg := RGB(238, 242, 255);
    GZPalette.RowReadyText := RGB(55, 48, 163);
    GZPalette.RowDimBg := RGB(244, 246, 251);
    GZPalette.RowDimText := RGB(100, 116, 139);
    GZPalette.SelectionBg := RGB(224, 231, 255);
    GZPalette.InputBg := RGB(255, 255, 255);
    GZPalette.GridLine := RGB(226, 232, 240);
    GZPalette.StatusBg := RGB(255, 255, 255);
    GZPalette.StatusText := RGB(51, 65, 85);
  end
  else
  begin
    GZPalette.Bg := RGB(11, 17, 32);
    GZPalette.Surface := RGB(17, 26, 46);
    GZPalette.SurfaceAlt := RGB(23, 35, 60);
    GZPalette.Header := RGB(14, 23, 42);
    GZPalette.Border := RGB(42, 58, 85);
    GZPalette.BorderSoft := RGB(31, 44, 69);
    GZPalette.Text := RGB(230, 238, 249);
    GZPalette.Muted := RGB(148, 163, 184);
    GZPalette.Accent := RGB(129, 140, 248);
    GZPalette.AccentHover := RGB(165, 180, 252);
    GZPalette.AccentSoft := RGB(30, 42, 79);
    GZPalette.Success := RGB(52, 211, 153);
    GZPalette.Warning := RGB(251, 191, 36);
    GZPalette.Danger := RGB(251, 113, 133);
    GZPalette.DangerSoft := RGB(62, 26, 39);
    GZPalette.RowReadyBg := RGB(23, 37, 84);
    GZPalette.RowReadyText := RGB(199, 210, 254);
    GZPalette.RowDimBg := RGB(21, 30, 51);
    GZPalette.RowDimText := RGB(124, 141, 165);
    GZPalette.SelectionBg := RGB(30, 44, 86);
    GZPalette.InputBg := RGB(14, 23, 42);
    GZPalette.GridLine := RGB(31, 44, 69);
    GZPalette.StatusBg := RGB(14, 23, 42);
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
    ALabel.Font.Color := AColor;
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