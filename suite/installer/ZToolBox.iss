; ZToolBox 工具大集合安装器（Inno Setup 6/7 兼容）
; 用法：ISCC.exe /DStageDir=<stage> /DOutputDir=<out> /DEdition=cpu installer\ZToolBox.iss

#ifndef StageDir
  #define StageDir "..\dist\stage-cpu"
#endif
#ifndef OutputDir
  #define OutputDir "..\release\package"
#endif
#ifndef Edition
  #define Edition "cpu"
#endif
#ifndef AppGuid
  #define AppGuid "{{A7E4C2D1-6B5F-4E3A-9C8D-1F2A3B4C5D6E}"
#endif

#define MyAppName "ZToolBox 工具大集合"
#define MyAppVersion "2.0.0"
#define MyAppPublisher "PassByYou888"
#define MyAppURL "https://zpascal.net"
#define MyAppExeName "ztoolbox.exe"

[Setup]
AppId={#AppGuid}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppVerName={#MyAppName} {#MyAppVersion} ({#Edition})
AppPublisher={#MyAppPublisher}
AppPublisherURL={#MyAppURL}
AppSupportURL=https://github.com/PassByYou888/Z-Studio
AppUpdatesURL={#MyAppURL}
VersionInfoVersion={#MyAppVersion}.0
VersionInfoDescription={#MyAppName} {#MyAppVersion} {#Edition} 安装程序
DefaultDirName={autopf}\ZToolBox-{#Edition}
DefaultGroupName=ZToolBox-{#Edition}
DisableProgramGroupPage=yes
DisableDirPage=no
PrivilegesRequired=lowest
OutputDir={#OutputDir}
OutputBaseFilename=ZToolBox-Suite-2.0.0-{#Edition}
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
SetupIconFile=..\assets\icons\zstudio.ico
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
UninstallDisplayName={#MyAppName} {#Edition}
UninstallDisplayIcon={app}\{#MyAppExeName}
CloseApplications=yes
SetupLogging=yes
UsePreviousAppDir=no
UsePreviousGroup=no

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "创建 ZToolBox 桌面快捷方式"; GroupDescription: "附加任务："; Flags: checkedonce

[Files]
Source: "{#StageDir}\ztoolbox.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#StageDir}\edition.txt"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#StageDir}\manifest\*"; DestDir: "{app}\manifest"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#StageDir}\tools\*"; DestDir: "{app}\tools"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#StageDir}\apps\*"; DestDir: "{app}\apps"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#StageDir}\assets\*"; DestDir: "{app}\assets"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#StageDir}\docs\*"; DestDir: "{app}\docs"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#StageDir}\README.md"; DestDir: "{app}"; Flags: ignoreversion isreadme
Source: "{#StageDir}\LICENSE"; DestDir: "{app}"; Flags: ignoreversion skipifsourcedoesntexist

[Icons]
Name: "{group}\ZToolBox 工具大集合"; Filename: "{app}\{#MyAppExeName}"; WorkingDir: "{app}"; IconFilename: "{app}\assets\icons\zstudio.ico"
Name: "{group}\卸载 ZToolBox ({#Edition})"; Filename: "{uninstallexe}"
Name: "{autodesktop}\ZToolBox 工具大集合"; Filename: "{app}\{#MyAppExeName}"; WorkingDir: "{app}"; IconFilename: "{app}\assets\icons\zstudio.ico"; Tasks: desktopicon

[Run]
Filename: "{app}\{#MyAppExeName}"; WorkingDir: "{app}"; Description: "立即启动 ZToolBox 工具大集合"; Flags: nowait postinstall skipifsilent

[UninstallDelete]
Type: dirifempty; Name: "{app}\apps"
