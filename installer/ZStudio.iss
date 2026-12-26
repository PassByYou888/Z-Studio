; Z-Studio 安装器脚本（Inno Setup 6）
; 用法：ISCC.exe /DStageDir=<staging目录> /DOutputDir=<输出目录> installer\ZStudio.iss
#ifndef StageDir
  #define StageDir "..\dist\stage"
#endif
#ifndef OutputDir
  #define OutputDir "..\dist"
#endif

#define MyAppName "Z-Studio"
#define MyAppVersion "2.12.0"
#define MyAppPublisher "PassByYou888"
#define MyAppURL "https://zpascal.net/zstudio.html"
#define MyAppExeName "ZStudio.exe"

[Setup]
AppId={{6D1B7A0E-3E3D-4C4F-9A9B-2F6A7C8D9E01}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppVerName={#MyAppName} {#MyAppVersion}
AppPublisher={#MyAppPublisher}
AppPublisherURL={#MyAppURL}
AppSupportURL=https://github.com/PassByYou888/Z-Studio
AppUpdatesURL={#MyAppURL}
VersionInfoVersion={#MyAppVersion}.0
VersionInfoDescription={#MyAppName} {#MyAppVersion} 安装程序
DefaultDirName={autopf}\Z-Studio
DefaultGroupName=Z-Studio
DisableProgramGroupPage=yes
DisableDirPage=no
PrivilegesRequired=lowest
OutputDir={#OutputDir}
OutputBaseFilename=ZStudio-Setup-{#MyAppVersion}
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
SetupIconFile=..\assets\icons\zstudio.ico
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
UninstallDisplayName=Z-Studio
UninstallDisplayIcon={app}\{#MyAppExeName}
CloseApplications=yes
SetupLogging=yes
UsePreviousAppDir=yes
UsePreviousGroup=yes
UsePreviousTasks=yes

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "创建 Z-Studio 桌面快捷方式"; GroupDescription: "附加任务："; Flags: checkedonce
Name: "aiicon"; Description: "创建 Z-Studio AI 助手（Z-AgentHub）桌面快捷方式"; GroupDescription: "附加任务："; Flags: checkedonce

[Files]
; 2.11: 不再安装 data\zstudio.db（运行数据由网站 /api/zstudio/bootstrap.json 启动时下发）
Source: "{#StageDir}\ZStudio.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#StageDir}\zstudio-cli.exe"; DestDir: "{app}"; Flags: ignoreversion
; 2.12: MCP + 随包安装 Z-AgentHub（Python 运行时、桌面控制台、Z-Studio MCP 预置配置模板与工作区规则）
Source: "{#StageDir}\agenthub\*"; DestDir: "{app}\agenthub"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#StageDir}\assets\*"; DestDir: "{app}\assets"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#StageDir}\tools\*"; DestDir: "{app}\tools"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#StageDir}\LICENSE"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#StageDir}\README.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#StageDir}\README_en.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#StageDir}\llms.txt"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{group}\Z-Studio"; Filename: "{app}\{#MyAppExeName}"; WorkingDir: "{app}"; IconFilename: "{app}\assets\icons\zstudio.ico"
Name: "{group}\Z-Studio AI 助手（Z-AgentHub）"; Filename: "{app}\agenthub\bin\ZAgentHub.Desktop.exe"; WorkingDir: "{app}\agenthub"; IconFilename: "{app}\assets\icons\zstudio.ico"
Name: "{group}\卸载 Z-Studio"; Filename: "{uninstallexe}"
Name: "{autodesktop}\Z-Studio"; Filename: "{app}\{#MyAppExeName}"; WorkingDir: "{app}"; IconFilename: "{app}\assets\icons\zstudio.ico"; Tasks: desktopicon
Name: "{autodesktop}\Z-Studio AI 助手"; Filename: "{app}\agenthub\bin\ZAgentHub.Desktop.exe"; WorkingDir: "{app}\agenthub"; IconFilename: "{app}\assets\icons\zstudio.ico"; Tasks: aiicon

[Run]
Filename: "{app}\{#MyAppExeName}"; Description: "立即启动 Z-Studio"; Flags: nowait postinstall skipifsilent
Filename: "{app}\agenthub\bin\ZAgentHub.Desktop.exe"; WorkingDir: "{app}\agenthub"; Description: "立即打开 Z-Studio AI 助手（首次使用请在 Z-AgentHub 设置中配置模型后端）"; Flags: nowait postinstall skipifsilent unchecked

[UninstallDelete]
Type: dirifempty; Name: "{app}\data"

[Code]
procedure CurStepChanged(CurStep: TSetupStep);
var
  ConfigPath, TemplatePath, CliPath, Content, Escaped: string;
  Raw: AnsiString;
begin
  if CurStep <> ssPostInstall then
    Exit;
  // Generate z_agenthub.json on first install / upgrade where it does not yet
  // exist, pointing the zstudio MCP stdio server at this installation's CLI.
  // Existing user configs (model provider, API keys, extra MCP servers) are kept.
  ConfigPath := ExpandConstant('{app}\agenthub\z_agenthub.json');
  if FileExists(ConfigPath) then
    Exit;
  TemplatePath := ExpandConstant('{app}\agenthub\z_agenthub.template.json');
  if not FileExists(TemplatePath) then
    Exit;
  CliPath := ExpandConstant('{app}\zstudio-cli.exe');
  Escaped := CliPath;
  StringChangeEx(Escaped, '\', '\\', False);
  StringChangeEx(Escaped, '"', '\"', False);
  if LoadStringFromFile(TemplatePath, Raw) then
  begin
    Content := Raw;
    StringChangeEx(Content, '__ZSTUDIO_CLI__', Escaped, False);
    Raw := Content;
    SaveStringToFile(ConfigPath, Raw, False);
  end;
end;
