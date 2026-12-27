unit ZStudio.AiForm;

{$mode objfpc}{$H+}

// AI assistant / MCP access dialog. All visible controls live in
// zstudio.aiform.lfm; this unit only binds events, builds copyable snippets
// and launches the optional bundled Z-AgentHub desktop console.

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, ExtCtrls, LCLType,
  Clipbrd, ZStudio.Config, ZStudio.Theme, ZStudio.UiKit;

type
  TZStudioAiForm = class(TForm)
    PanelHeader: TZDialogHeader;
    LblIntro: TLabel;
    CardStatus: TZCardPanel;
    LblStatus: TLabel;
    CardConfig: TZCardPanel;
    MemoConfig: TMemo;
    LblHint: TLabel;
    BtnLaunch: TZFlatButton;
    BtnCopyConfig: TZFlatButton;
    BtnCopyCmd: TZFlatButton;
    BtnCopyHttp: TZFlatButton;
    BtnClose: TZFlatButton;
    procedure FormCreate(Sender: TObject);
    procedure BtnLaunchClick(Sender: TObject);
    procedure BtnCopyConfigClick(Sender: TObject);
    procedure BtnCopyCmdClick(Sender: TObject);
    procedure BtnCopyHttpClick(Sender: TObject);
    procedure BtnCloseClick(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
  private
    FCliExe: string;
    FAgentHubExe: string;
    function FindAgentHubExe: string;
    function JsonEscape(const Value: string): string;
    function Quoted(const Value: string): string;
    function McpJsonConfig: string;
    function StdioCommand: string;
    function HttpInfo: string;
    procedure RefreshContent;
  public
    procedure RefreshTheme;
  end;

implementation

{$R *.lfm}

function TZStudioAiForm.JsonEscape(const Value: string): string;
begin
  Result := StringReplace(Value, '\', '\\', [rfReplaceAll]);
  Result := StringReplace(Result, '"', '\"', [rfReplaceAll]);
end;

function TZStudioAiForm.Quoted(const Value: string): string;
begin
  Result := '"' + Value + '"';
end;

function TZStudioAiForm.FindAgentHubExe: string;
var
  EnvValue, ExeDir, ParentDir, Candidate: string;
  Candidates: array[0..3] of string;
  I: Integer;
begin
  Result := '';
  EnvValue := Trim(GetEnvironmentVariable('Z_AGENTHUB_DESKTOP'));
  if (EnvValue <> '') and FileExists(EnvValue) then
    Exit(ExpandFileName(EnvValue));
  ExeDir := ExcludeTrailingPathDelimiter(ExtractFileDir(ParamStr(0)));
  ParentDir := ExcludeTrailingPathDelimiter(ExtractFileDir(ExeDir));
  Candidates[0] := IncludeTrailingPathDelimiter(ExeDir) + 'agenthub\bin\ZAgentHub.Desktop.exe';
  Candidates[1] := IncludeTrailingPathDelimiter(ParentDir) + 'Z-AgentHub\bin\ZAgentHub.Desktop.exe';
  Candidates[2] := IncludeTrailingPathDelimiter(ExeDir) + '..\Z-AgentHub\bin\ZAgentHub.Desktop.exe';
  Candidates[3] := IncludeTrailingPathDelimiter(ParentDir) + 'agenthub\bin\ZAgentHub.Desktop.exe';
  for I := 0 to High(Candidates) do
  begin
    Candidate := ExpandFileName(Candidates[I]);
    if FileExists(Candidate) then
      Exit(Candidate);
  end;
end;

function TZStudioAiForm.StdioCommand: string;
begin
  Result := Quoted(FCliExe) + ' --mcp';
end;

function TZStudioAiForm.HttpInfo: string;
var
  Port: Integer;
begin
  Port := GOptions.McpPort;
  if (Port <= 0) or (Port > 65535) then
    Port := 18765;
  Result := Quoted(FCliExe) + ' --mcp-http --mcp-port=' + IntToStr(Port) + #13#10 +
    'POST http://127.0.0.1:' + IntToStr(Port) + '/mcp' + #13#10 +
    'GET  http://127.0.0.1:' + IntToStr(Port) + '/healthz';
end;

function TZStudioAiForm.McpJsonConfig: string;
var
  Eol: string;
begin
  Eol := #13#10;
  Result :=
    '{' + Eol +
    '  "mcpServers": {' + Eol +
    '    "z-studio": {' + Eol +
    '      "command": "' + JsonEscape(FCliExe) + '",' + Eol +
    '      "args": ["--mcp"]' + Eol +
    '    }' + Eol +
    '  }' + Eol +
    '}';
end;

procedure TZStudioAiForm.RefreshContent;
var
  Eol: string;
begin
  Eol := #13#10;
  if FAgentHubExe <> '' then
  begin
    LblStatus.Caption := 'Z-AgentHub 已就绪：' + FAgentHubExe;
    LblStatus.Font.Color := GZPalette.Success;
    BtnLaunch.Enabled := True;
  end
  else
  begin
    LblStatus.Caption := '未检测到随包 Z-AgentHub；仍可复制 MCP 配置给其他 AI 客户端使用';
    LblStatus.Font.Color := GZPalette.Warning;
    BtnLaunch.Enabled := False;
  end;
  MemoConfig.Lines.Text :=
    '[Z-Studio MCP · stdio]' + Eol +
    StdioCommand + Eol + Eol +
    '[通用 MCP 配置（Claude / Cursor / LM Studio 等）]' + Eol +
    McpJsonConfig + Eol + Eol +
    '[Z-Studio MCP · HTTP（可选，本地回环）]' + Eol +
    HttpInfo + Eol + Eol +
    '[Z-AgentHub]' + Eol +
    '打开 Z-AgentHub 后直接输入自然语言需求；它的 z_agenthub.json 已预置 zstudio MCP 服务。' + Eol +
    'MCP 工具：zstudio_search / zstudio_run_demo / zstudio_run_repo / zstudio_download_repo /' + Eol +
    'zstudio_download_bundle / zstudio_prepare_environment / zstudio_check_environment 等 18 个。';
end;

procedure TZStudioAiForm.RefreshTheme;
begin
  Color := GZPalette.Bg;
  PanelHeader.Color := GZPalette.Header;
  PanelHeader.Invalidate;
  LblIntro.Font.Color := GZPalette.Text;
  LblHint.Font.Color := GZPalette.Muted;
  CardStatus.Color := GZPalette.Bg;
  CardStatus.FillColor := GZPalette.SurfaceAlt;
  CardStatus.BorderColor := GZPalette.Border;
  CardConfig.Color := GZPalette.Bg;
  CardConfig.FillColor := GZPalette.SurfaceAlt;
  CardConfig.BorderColor := GZPalette.Border;
  StyleMemo(MemoConfig, GZPalette.SurfaceAlt);
  if FAgentHubExe <> '' then
    LblStatus.Font.Color := GZPalette.Success
  else
    LblStatus.Font.Color := GZPalette.Warning;
  ZInvalidateTree(Self);
end;

procedure TZStudioAiForm.FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key = VK_ESCAPE then
  begin
    BtnCloseClick(nil);
    Key := 0;
  end;
end;

procedure TZStudioAiForm.FormCreate(Sender: TObject);
begin
  KeyPreview := True;
  FCliExe := IncludeTrailingPathDelimiter(ExtractFileDir(ParamStr(0))) + 'zstudio-cli.exe';
  if not FileExists(FCliExe) then
    FCliExe := ParamStr(0);
  FAgentHubExe := FindAgentHubExe;
  RefreshTheme;
  RefreshContent;
end;

procedure TZStudioAiForm.BtnLaunchClick(Sender: TObject);
var
  PID: Integer;
  ErrMsg: string;
begin
  if (FAgentHubExe = '') or (not FileExists(FAgentHubExe)) then
  begin
    ShowMessage('未找到 Z-AgentHub 桌面端。请运行最新版 Z-Studio 安装包，或把下方 MCP 配置粘贴到其他 AI 客户端。');
    Exit;
  end;
  if not LaunchDetached(FAgentHubExe, ExtractFileDir(ExtractFileDir(FAgentHubExe)), PID, ErrMsg) then
    ShowMessage('启动 Z-AgentHub 失败：' + ErrMsg);
end;

procedure TZStudioAiForm.BtnCopyConfigClick(Sender: TObject);
begin
  Clipboard.AsText := McpJsonConfig;
  LblHint.Caption := '已复制通用 MCP JSON 配置，可粘贴到 Claude / Cursor / LM Studio 等客户端的 MCP 配置中。';
end;

procedure TZStudioAiForm.BtnCopyCmdClick(Sender: TObject);
begin
  Clipboard.AsText := StdioCommand;
  LblHint.Caption := '已复制 MCP stdio 启动命令。';
end;

procedure TZStudioAiForm.BtnCopyHttpClick(Sender: TObject);
begin
  Clipboard.AsText := HttpInfo;
  LblHint.Caption := '已复制 HTTP MCP 端点与启动命令（POST /mcp，GET /healthz）。';
end;

procedure TZStudioAiForm.BtnCloseClick(Sender: TObject);
begin
  Hide;
end;

end.