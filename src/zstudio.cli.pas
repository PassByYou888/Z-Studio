unit ZStudio.Cli;

{$mode objfpc}{$H+}

// Shared command-line implementation for both:
//   - ZStudio.exe     (LCL GUI + desktop-side CLI switches)
//   - zstudio-cli.exe (pure console executable, no LCL/GUI dependency)
// Keeping one unit prevents command semantics and JSON parsing from drifting.

interface

const
  ZSTUDIO_VERSION = '2.13.0';
  ZSTUDIO_BUILD = '2026-12-26';

var
  ParseErrorText: string;

function ParseCommandLine: Boolean;
procedure InitCliRuntime;
function RunCliMode: Integer;
function RunCliMain: Integer;
procedure PrintUsage;

implementation

uses
  SysUtils, Classes, FileUtil,
  fpjson,
  ZStudio.Config, ZStudio.Util, ZStudio.Db, ZStudio.Store, ZStudio.Engine, ZStudio.Env, ZStudio.Online,
  ZStudio.Projects, ZStudio.Mcp;

var
  CliProductName: string = 'Z-Studio';
  CliProgName: string = 'ZStudio.exe';
  GStoreSynced: Boolean = False;
  GStoreSyncOk: Boolean = False;
  GStoreSource: string = '';
  GStoreVersion: string = '';
  GStoreSyncError: string = '';

procedure PrintUsage;
begin
  WriteLn(CliProductName + ' ' + ZSTUDIO_VERSION + ' - 网站数据驱动的 Z 系本地体验启动器');
  WriteLn('  纯命令行版 zstudio-cli.exe 不加载 LCL/窗体，只输出 JSON；ZStudio.exe 额外提供桌面界面与 --smoke。');
  WriteLn('');
  WriteLn('Usage:');
  WriteLn('  ZStudio.exe                               启动桌面图形界面（仅桌面版提供）');
  WriteLn('  ' + CliProgName + ' --check [--out=FILE]         检查数据库、计数、截图资产与本机工具');
  WriteLn('  ' + CliProgName + ' --check-env [--out=FILE]     检查 Python / C++ / ModelScope 工具链（JSON）');
  WriteLn('  ' + CliProgName + ' --prepare-env [--target=REPO_OR_DIR] [--out=FILE]');
  WriteLn('                                           准备模型下载环境；指定目录或仓库时同时准备 Python 环境并构建');
  WriteLn('  ' + CliProgName + ' --project-env <DIR> [--python-version=3.12] [--torch-variant=auto|cpu|cu121|cu124] [--with-torch] [--out=FILE]');
  WriteLn('                                           为本地项目创建独立 Python .venv、写入 .zstudio/env.json 与 run-project 脚本');
  WriteLn('  ' + CliProgName + ' --deps [--out=FILE]          列出依赖库中心可下载资产（JSON）');
  WriteLn('  ' + CliProgName + ' --download-dep <id> [--dest=DIR] [--source=auto|zpascal|github|gitee] [--out=FILE]');
  WriteLn('                                           下载依赖库中心的依赖资产（三渠道自动回退）');
  WriteLn('  ' + CliProgName + ' --download-url <URL[|URL2...]> [--dest=DIR] [--out=FILE]');
  WriteLn('                                           从任意直链下载文件（自动展开三源回退）');
  WriteLn('  ' + CliProgName + ' --probe-pip [--pip-mirror=auto|KEY|URL] [--out=FILE]');
  WriteLn('                                           实测国内 PyPI 镜像速度并给出 pip 自动安装优先顺序（JSON）');
  WriteLn('  ' + CliProgName + ' --list [--kind=K] [--category=C] [--limit=N] [--out=FILE]');
  WriteLn('                                           列出数据库条目（JSON）');
  WriteLn('  ' + CliProgName + ' --search <query> [--kind=K] [--category=C] [--limit=N] [--out=FILE]');
  WriteLn('                                           全文搜索（多词 AND）');
  WriteLn('  ' + CliProgName + ' --launch <demo-id> [--out=FILE]');
  WriteLn('                                           启动本机已有 Demo');
  WriteLn('  ' + CliProgName + ' --run-demo <demo-id> [--no-build] [--force] [--source=auto|github|gitee] [--out=FILE]');
  WriteLn('                                           一键运行指定 Demo：自动下载仓库、配套模型、准备环境、构建并启动');
  WriteLn('  ' + CliProgName + ' --download-repo <repo-id> [--no-build] [--force] [--out=FILE]');
  WriteLn('                                           下载 / 更新开源仓库（默认构建）');
  WriteLn('  ' + CliProgName + ' --run-repo <repo-id> [--no-build] [--force] [--out=FILE]');
  WriteLn('                                           下载仓库并构建 / 运行代表 Demo');
  WriteLn('  ' + CliProgName + ' --download-model <owner/name> [--include=PATTERN] [--out=FILE]');
  WriteLn('                                           从 ModelScope 下载模型');
  WriteLn('  ' + CliProgName + ' --download-bundle <repo-id> [--force] [--out=FILE]');
  WriteLn('                                           从 GitHub/Gitee 下载项目并同时从 ModelScope 下载配套模型');
  WriteLn('  ' + CliProgName + ' --import-kb[=<dir>] [--out=FILE]');
  WriteLn('                                           把本机 Markdown 知识目录导入本机数据库');
  WriteLn('  ' + CliProgName + ' --sync-site [--site-base=URL] [--out=FILE]');
  WriteLn('                                           从网站重新下载运行数据（目录、在线截图索引、下载规则）并导入本机数据库');
  WriteLn('  ' + CliProgName + ' --integrate-project <repo-dir-or-id> --project-name NAME --project-dir DIR [--repo-name NAME] [--out=FILE]');
  WriteLn('                                           用 PascalMake 一键把本地仓库接入 Pascal 工程并生成 .lpi/.dproj');
  WriteLn('  ' + CliProgName + ' --smoke [--shot-dir=DIR] [--out=FILE]');
  WriteLn('                                           桌面版 GUI 自动冒烟（统计、搜索、详情、模型、知识、截图）');
  WriteLn('');
  WriteLn('MCP / AI integration:');
  WriteLn('  ' + CliProgName + ' --mcp');
  WriteLn('                                           MCP stdio 服务（JSON-RPC 2.0 换行分隔），供 Z-AgentHub / Claude / Cursor / LM Studio 等 AI 客户端调用');
  WriteLn('  ' + CliProgName + ' --mcp-http [--mcp-port=18765] [--mcp-host=127.0.0.1] [--mcp-token=TOKEN]');
  WriteLn('                                           MCP Streamable HTTP 服务：POST /mcp，GET /healthz');
  WriteLn('');
  WriteLn('Common options:');
  WriteLn('  --db=<file>           本机数据库路径（默认 %LOCALAPPDATA%\ZStudio\zstudio.db）');
  WriteLn('  --seed-db=<file>      已废弃（2.11 起不再随客户端分发种子数据库，保留参数仅为兼容旧脚本）');
  WriteLn('  --reset-db            清空本机数据库后重新从网站同步运行数据');
  WriteLn('  --offline             离线模式：不访问网络，只使用上次缓存的运行数据（%LOCALAPPDATA%\ZStudio\runtime-cache.json）');
  WriteLn('  --demo-root=<dir>     本机 Demo 根目录');
  WriteLn('  --install-root=<dir>  仓库下载目录');
  WriteLn('  --models-root=<dir>   模型下载目录');
  WriteLn('  --knowledge-root=<dir> 本地知识 Markdown 目录');
  WriteLn('  --pmmake=<file>       pmmake 可执行文件');
  WriteLn('  --modelscope=<file>   modelscope 可执行文件');
  WriteLn('  --python=<file>       Python 解释器（默认优先使用内嵌 tools\python）');
  WriteLn('  --tools-dir=<dir>     便携工具目录（内含 git/curl/7zip/python/pmmake）');
  WriteLn('  --source=github|gitee 下载源优先级（默认读取本机已保存设置）');
  WriteLn('  --pip-mirror=auto|tsinghua|aliyun|tencent|ustc|huawei|pypi|URL');
  WriteLn('                        Python 依赖镜像（auto=测速自动选择；默认读取本机已保存设置）');
  WriteLn('  --site-base=<url>     站点数据源地址（默认 https://zpascal.net）');
  WriteLn('  --out=<file>          把 JSON 结果写入文件');
  WriteLn('  --help, -h            显示本帮助（不访问数据库）');
  WriteLn('  --version             显示版本');
end;

procedure EmitJson(Obj: TJSONObject; const OutFile: string);
var
  Text: string;
begin
  Text := U8ToStr(Obj.AsJSON);
  if Trim(OutFile) <> '' then
  begin
    ForceDirectories(ExtractFileDir(OutFile));
    WriteRawTextFile(OutFile, Text);
  end;
  try
    WriteLn(Text);
  except
  end;
end;

procedure EmitError(const Command, ErrorCode, ErrorMessage: string; const OutFile: string);
var
  Obj: TJSONObject;
begin
  Obj := TJSONObject.Create;
  try
    Obj.Add('ok', False);
    Obj.Add('command', StrToU8(Command));
    Obj.Add('error', StrToU8(ErrorCode));
    if ErrorMessage <> '' then
      Obj.Add('message', StrToU8(ErrorMessage));
    EmitJson(Obj, OutFile);
  finally
    Obj.Free;
  end;
end;

function LogsDir: string;
begin
  Result := IncludeTrailingPathDelimiter(LocalAppDir) + 'logs';
  ForceDirectories(Result);
end;

function NewLogFile(const Prefix, Target: string): string;
begin
  Result := IncludeTrailingPathDelimiter(LogsDir) +
    Prefix + '_' + SafeFileComponent(Target) + '.log';
end;

function LastNonEmptyLine(const Text: string): string;
var
  Lines: TStringList;
  I: Integer;
  L: string;
begin
  Result := '';
  Lines := TStringList.Create;
  try
    Lines.Text := Text;
    for I := Lines.Count - 1 downto 0 do
    begin
      L := Trim(Lines[I]);
      if L <> '' then
      begin
        if Length(L) > 160 then
          L := Copy(L, 1, 160) + '...';
        Exit(L);
      end;
    end;
  finally
    Lines.Free;
  end;
end;

function LogTail(const Text: string; MaxChars: Integer): string;
begin
  if Length(Text) <= MaxChars then
    Result := Text
  else
    Result := Copy(Text, Length(Text) - MaxChars + 1, MaxChars);
end;

procedure AddItemJson(Arr: TJSONArray; Item: TSearchItem);
var
  O: TJSONObject;
begin
  O := TJSONObject.Create;
  O.Add('kind', StrToU8(Item.Kind));
  O.Add('id', StrToU8(Item.Id));
  O.Add('title', StrToU8(Item.Title));
  O.Add('subtitle', StrToU8(Item.Subtitle));
  O.Add('category', StrToU8(Item.Category));
  O.Add('repo_id', StrToU8(Item.RepoId));
  O.Add('url', StrToU8(Item.Url));
  O.Add('featured', Item.Featured);
  Arr.Add(O);
end;

function ParseCommandLine: Boolean;
var
  I, Modes: Integer;
  Arg, Key, Value: string;
  EqPos: Integer;

  procedure SetMode(M: TZStudioMode);
  begin
    GOptions.Mode := M;
    Inc(Modes);
  end;

  function NextValue: string;
  begin
    Result := '';
    if I < ParamCount then
    begin
      Inc(I);
      Result := ParamStr(I);
    end;
  end;

begin
  Result := False;
  ParseErrorText := '';
  ResetOptions(GOptions);
  GStoreSynced := False;
  GStoreSyncOk := False;
  GStoreSource := '';
  GStoreVersion := '';
  GStoreSyncError := '';
  Modes := 0;
  I := 1;
  while I <= ParamCount do
  begin
    Arg := ParamStr(I);
    if (Arg = '--help') or (Arg = '-h') then
    begin
      PrintUsage;
      Exit(False);
    end
    else if Arg = '--version' then
    begin
      WriteLn(CliProductName + ' ' + ZSTUDIO_VERSION + ' (' + ZSTUDIO_BUILD + ')');
      Exit(False);
    end
    else if Arg = '--gui' then
    begin
      GOptions.Mode := zmGui;
    end
    else if Arg = '--check' then
      SetMode(zmCheck)
    else if Arg = '--check-env' then
      SetMode(zmCheckEnv)
    else if Arg = '--prepare-env' then
      SetMode(zmPrepareEnv)
    else if Arg = '--probe-pip' then
      SetMode(zmProbePip)
    else if Arg = '--deps' then
      SetMode(zmDeps)
    else if Arg = '--download-dep' then
    begin
      SetMode(zmDownloadDep);
      Value := NextValue;
      if (Value = '') or (Copy(Value, 1, 2) = '--') then
      begin
        ParseErrorText := '--download-dep requires a dependency asset id';
        Exit(False);
      end;
      GOptions.Target := Value;
    end
    else if Arg = '--download-url' then
    begin
      SetMode(zmDownloadUrl);
      Value := NextValue;
      if (Value = '') or (Copy(Value, 1, 2) = '--') then
      begin
        ParseErrorText := '--download-url requires one or more URLs separated by |';
        Exit(False);
      end;
      GOptions.Url := Value;
    end
    else if Arg = '--project-env' then
    begin
      SetMode(zmProjectEnv);
      Value := NextValue;
      if (Value = '') or (Copy(Value, 1, 2) = '--') then
      begin
        ParseErrorText := '--project-env requires a project directory';
        Exit(False);
      end;
      GOptions.Target := Value;
    end
    else if Arg = '--dest' then
      GOptions.DestDir := NextValue
    else if Arg = '--python-version' then
      GOptions.PythonVersion := NextValue
    else if Arg = '--torch-variant' then
      GOptions.TorchVariant := NextValue
    else if Arg = '--with-torch' then
      GOptions.WithTorch := True
    else if Arg = '--list' then
      SetMode(zmList)
    else if Arg = '--integrate-project' then
    begin
      SetMode(zmIntegrateProject);
      Value := NextValue;
      if (Value = '') or (Copy(Value, 1, 2) = '--') then
      begin
        ParseErrorText := '--integrate-project requires a repo dir or repo id';
        Exit(False);
      end;
      GOptions.Target := Value;
    end
    else if Arg = '--project-name' then
      GOptions.ProjectName := NextValue
    else if Arg = '--project-dir' then
      GOptions.ProjectDir := NextValue
    else if Arg = '--repo-name' then
      GOptions.RepoName := NextValue
    else if Arg = '--smoke' then
      SetMode(zmSmoke)
    else if Arg = '--mcp' then
      SetMode(zmMcp)
    else if Arg = '--mcp-http' then
      SetMode(zmMcpHttp)
    else if Arg = '--mcp-port' then
      GOptions.McpPort := StrToIntDef(NextValue, 18765)
    else if Arg = '--mcp-host' then
      GOptions.McpHost := NextValue
    else if Arg = '--mcp-token' then
      GOptions.McpToken := NextValue
    else if Arg = '--sync-site' then
      SetMode(zmSyncSite)
    else if Arg = '--site-base' then
      GOptions.SiteBase := NextValue
    else if Arg = '--import-kb' then
    begin
      SetMode(zmImportKb);
      if (I < ParamCount) and (Copy(ParamStr(I + 1), 1, 2) <> '--') then
      begin
        Inc(I);
        GOptions.Target := ParamStr(I);
      end;
    end
    else if Arg = '--search' then
    begin
      SetMode(zmSearch);
      Value := NextValue;
      if (Value = '') or (Copy(Value, 1, 2) = '--') then
      begin
        ParseErrorText := '--search requires a query';
        Exit(False);
      end;
      GOptions.Query := Value;
    end
    else if Arg = '--launch' then
    begin
      SetMode(zmLaunch);
      Value := NextValue;
      if (Value = '') or (Copy(Value, 1, 2) = '--') then
      begin
        ParseErrorText := '--launch requires a demo id';
        Exit(False);
      end;
      GOptions.Target := Value;
    end
    else if Arg = '--run-demo' then
    begin
      SetMode(zmRunDemo);
      Value := NextValue;
      if (Value = '') or (Copy(Value, 1, 2) = '--') then
      begin
        ParseErrorText := '--run-demo requires a demo id';
        Exit(False);
      end;
      GOptions.Target := Value;
    end
    else if Arg = '--download-repo' then
    begin
      SetMode(zmDownloadRepo);
      Value := NextValue;
      if (Value = '') or (Copy(Value, 1, 2) = '--') then
      begin
        ParseErrorText := '--download-repo requires a repo id';
        Exit(False);
      end;
      GOptions.Target := Value;
    end
    else if Arg = '--run-repo' then
    begin
      SetMode(zmRunRepo);
      Value := NextValue;
      if (Value = '') or (Copy(Value, 1, 2) = '--') then
      begin
        ParseErrorText := '--run-repo requires a repo id';
        Exit(False);
      end;
      GOptions.Target := Value;
    end
    else if Arg = '--download-model' then
    begin
      SetMode(zmDownloadModel);
      Value := NextValue;
      if (Value = '') or (Copy(Value, 1, 2) = '--') then
      begin
        ParseErrorText := '--download-model requires owner/name';
        Exit(False);
      end;
      GOptions.Target := Value;
    end
    else if Arg = '--download-bundle' then
    begin
      SetMode(zmDownloadBundle);
      Value := NextValue;
      if (Value = '') or (Copy(Value, 1, 2) = '--') then
      begin
        ParseErrorText := '--download-bundle requires a repo id';
        Exit(False);
      end;
      GOptions.Target := Value;
    end
    else if Arg = '--no-build' then
      GOptions.AllowBuild := False
    else if Arg = '--allow-build' then
      GOptions.AllowBuild := True
    else if Arg = '--force' then
      GOptions.Force := True
    else if Arg = '--reset-db' then
      GOptions.ResetDb := True
    else if Arg = '--offline' then
      GOptions.Offline := True
    else if Arg = '--kind' then
      GOptions.Kind := NextValue
    else if Arg = '--category' then
      GOptions.Category := NextValue
    else if Arg = '--limit' then
      GOptions.Limit := StrToIntDef(NextValue, 50)
    else if Arg = '--include' then
      GOptions.IncludePattern := NextValue
    else if Arg = '--out' then
      GOptions.OutFile := NextValue
    else if Arg = '--shot-dir' then
      GOptions.ShotDir := NextValue
    else if Arg = '--db' then
      GOptions.DbOverride := NextValue
    else if Arg = '--seed-db' then
      GOptions.SeedDbOverride := NextValue
    else if Arg = '--demo-root' then
      GOptions.DemoRootOverride := NextValue
    else if Arg = '--install-root' then
      GOptions.InstallRootOverride := NextValue
    else if Arg = '--models-root' then
      GOptions.ModelsRootOverride := NextValue
    else if Arg = '--knowledge-root' then
      GOptions.KnowledgeRootOverride := NextValue
    else if Arg = '--pmmake' then
      GOptions.PmmakeOverride := NextValue
    else if Arg = '--modelscope' then
      GOptions.ModelscopeOverride := NextValue
    else if Arg = '--python' then
      GOptions.PythonOverride := NextValue
    else if Arg = '--tools-dir' then
      GOptions.ToolsOverride := NextValue
    else if Arg = '--source' then
      GOptions.Source := NextValue
    else if Arg = '--pip-mirror' then
      GOptions.PipMirror := NextValue
    else
    begin
      EqPos := Pos('=', Arg);
      if EqPos > 0 then
      begin
        Key := Copy(Arg, 1, EqPos - 1);
        Value := Copy(Arg, EqPos + 1, MaxInt);
        if Key = '--db' then
          GOptions.DbOverride := Value
        else if Key = '--seed-db' then
          GOptions.SeedDbOverride := Value
        else if Key = '--demo-root' then
          GOptions.DemoRootOverride := Value
        else if Key = '--install-root' then
          GOptions.InstallRootOverride := Value
        else if Key = '--models-root' then
          GOptions.ModelsRootOverride := Value
        else if Key = '--knowledge-root' then
          GOptions.KnowledgeRootOverride := Value
        else if Key = '--pmmake' then
          GOptions.PmmakeOverride := Value
        else if Key = '--modelscope' then
          GOptions.ModelscopeOverride := Value
        else if Key = '--python' then
          GOptions.PythonOverride := Value
        else if Key = '--tools-dir' then
          GOptions.ToolsOverride := Value
        else if Key = '--source' then
          GOptions.Source := Value
        else if Key = '--pip-mirror' then
          GOptions.PipMirror := Value
        else if Key = '--out' then
          GOptions.OutFile := Value
        else if Key = '--site-base' then
          GOptions.SiteBase := Value
        else if Key = '--shot-dir' then
          GOptions.ShotDir := Value
        else if Key = '--query' then
        begin
          SetMode(zmSearch);
          GOptions.Query := Value;
        end
        else if Key = '--kind' then
          GOptions.Kind := Value
        else if Key = '--category' then
          GOptions.Category := Value
        else if Key = '--target' then
          GOptions.Target := Value
        else if Key = '--include' then
          GOptions.IncludePattern := Value
        else if Key = '--limit' then
          GOptions.Limit := StrToIntDef(Value, 50)
        else if Key = '--search' then
        begin
          SetMode(zmSearch);
          GOptions.Query := Value;
        end
        else if Key = '--integrate-project' then
        begin
          SetMode(zmIntegrateProject);
          GOptions.Target := Value;
        end
        else if Key = '--download-dep' then
        begin
          SetMode(zmDownloadDep);
          GOptions.Target := Value;
        end
        else if Key = '--download-url' then
        begin
          SetMode(zmDownloadUrl);
          GOptions.Url := Value;
        end
        else if Key = '--project-env' then
        begin
          SetMode(zmProjectEnv);
          GOptions.Target := Value;
        end
        else if Key = '--dest' then
          GOptions.DestDir := Value
        else if Key = '--python-version' then
          GOptions.PythonVersion := Value
        else if Key = '--torch-variant' then
          GOptions.TorchVariant := Value
        else if Key = '--with-torch' then
          GOptions.WithTorch := True
        else if Key = '--project-name' then
          GOptions.ProjectName := Value
        else if Key = '--project-dir' then
          GOptions.ProjectDir := Value
        else if Key = '--repo-name' then
          GOptions.RepoName := Value
        else if Key = '--launch' then
        begin
          SetMode(zmLaunch);
          GOptions.Target := Value;
        end
        else if Key = '--run-demo' then
        begin
          SetMode(zmRunDemo);
          GOptions.Target := Value;
        end
        else if Key = '--mcp-port' then
          GOptions.McpPort := StrToIntDef(Value, 18765)
        else if Key = '--mcp-host' then
          GOptions.McpHost := Value
        else if Key = '--mcp-token' then
          GOptions.McpToken := Value
        else if Key = '--download-repo' then
        begin
          SetMode(zmDownloadRepo);
          GOptions.Target := Value;
        end
        else if Key = '--run-repo' then
        begin
          SetMode(zmRunRepo);
          GOptions.Target := Value;
        end
        else if Key = '--download-model' then
        begin
          SetMode(zmDownloadModel);
          GOptions.Target := Value;
        end
        else if Key = '--download-bundle' then
        begin
          SetMode(zmDownloadBundle);
          GOptions.Target := Value;
        end
        else if Key = '--import-kb' then
        begin
          SetMode(zmImportKb);
          GOptions.Target := Value;
        end
        else
        begin
          ParseErrorText := 'unknown option: ' + Arg;
          Exit(False);
        end;
      end
      else
      begin
        ParseErrorText := 'unknown option: ' + Arg;
        Exit(False);
      end;
    end;
    Inc(I);
  end;
  if Modes > 1 then
  begin
    ParseErrorText := 'choose only one command mode';
    Exit(False);
  end;
  Result := True;
end;

function OpenStore(out Store: TZStudioStore; const Command: string): Boolean;
var
  DbFile, Base, Err, Src, Ver: string;
  C: TZStudioCounts;
  Ok: Boolean;
begin
  Result := False;
  Store := nil;
  try
    DbFile := EnsureDatabase(GOptions);
    { 2.11: every command that needs the catalog first synchronises the
      website runtime bundle (bootstrap.json -> local SQLite + download rules).
      One sync per process; --offline uses the cached bundle instead. }
    if not GStoreSynced then
    begin
      Base := Trim(GOptions.SiteBase);
      if Base = '' then
        Base := DefaultSiteBase;
      Ok := SyncRuntimeData(Base, DbFile, GOptions.Offline, C, Ver, Src, Err);
      GStoreSynced := True;
      GStoreSyncOk := Ok;
      GStoreSource := Src;
      GStoreVersion := Ver;
      GStoreSyncError := Err;
    end;
    Store := TZStudioStore.Create(DbFile);
    Result := True;
  except
    on E: Exception do
    begin
      EmitError(Command, 'db_open_failed', E.Message, GOptions.OutFile);
      Result := False;
    end;
  end;
end;

procedure EnsureRuntimeRules;
var
  DbFile, Base, Err, Src, Ver: string;
  C: TZStudioCounts;
  Ok: Boolean;
begin
  if GStoreSynced or RuntimeRulesActive then
    Exit;
  try
    DbFile := EnsureDatabase(GOptions);
    Base := Trim(GOptions.SiteBase);
    if Base = '' then
      Base := DefaultSiteBase;
    Ok := SyncRuntimeData(Base, DbFile, GOptions.Offline, C, Ver, Src, Err);
    GStoreSynced := True;
    GStoreSyncOk := Ok;
    GStoreSource := Src;
    GStoreVersion := Ver;
    GStoreSyncError := Err;
  except
    GStoreSynced := True;
    GStoreSyncOk := False;
  end;
end;

function RunCheck: Integer;
var
  Store: TZStudioStore;
  Paths: TZStudioPaths;
  C: TZStudioCounts;
  Obj, DemoObj, DataObj: TJSONObject;
  Q: TZStudioQuery;
  ImageCount, CuratedCount: Integer;
  Ok: Boolean;
  EnvInfo: TZStudioEnvInfo;
  ToolsObj: TJSONObject;
begin
  Result := 1;
  if not OpenStore(Store, 'check') then
    Exit;
  try
    Store.LoadCounts(C);
    Paths := ResolvePaths(GOptions);
    Obj := TJSONObject.Create;
    try
      ImageCount := 0;
      CuratedCount := 0;
      Q := Store.Db.Query('SELECT COUNT(*) FROM remote_images WHERE COALESCE(url,'''')<>''''');
      try
        if Q.Step then
          ImageCount := Q.ColInt(0);
      finally
        Q.Free;
      end;
      Q := Store.Db.Query('SELECT COUNT(*) FROM demos d WHERE d.featured>0 AND EXISTS(' +
        'SELECT 1 FROM remote_demo_images di WHERE di.demo_id=d.id)');
      try
        if Q.Step then
          CuratedCount := Q.ColInt(0);
      finally
        Q.Free;
      end;
      Ok := (C.Repos > 0) and (C.Demos > 0) and (C.Models > 0) and (C.Knowledge > 0) and
        (C.Projects > 0) and (C.Updates > 0) and (ImageCount > 0) and (C.DemoImages > 0) and
        (CuratedCount > 0) and GStoreSyncOk and (RuntimePackagesCount > 0) and
        (RuntimeDependencyAssetsCount > 0);
      Obj.Add('ok', Ok);
      Obj.Add('command', 'check');
      Obj.Add('version', StrToU8(ZSTUDIO_VERSION));
      Obj.Add('data_source', StrToU8(GStoreSource));
      Obj.Add('dataset_version', StrToU8(Store.GetMeta('dataset_version')));
      Obj.Add('data_synced_at', StrToU8(Store.GetMeta('dataset_synced_at')));
      if not GStoreSyncOk then
        Obj.Add('sync_error', StrToU8(GStoreSyncError));
      Obj.Add('schema_version', StrToU8(Store.GetMeta('schema_version')));
      Obj.Add('seed_updated_at', StrToU8(Store.GetMeta('updated_at')));
      Obj.Add('repo_count', C.Repos);
      Obj.Add('demo_count', C.Demos);
      Obj.Add('model_count', C.Models);
      Obj.Add('knowledge_count', C.Knowledge);
      Obj.Add('project_count', C.Projects);
      Obj.Add('update_count', C.Updates);
      Obj.Add('image_count', C.Images);
      Obj.Add('demo_image_rows', C.DemoImages);
      Obj.Add('curated_demo_count', CuratedCount);
      Obj.Add('curated_image_count', ImageCount);
      Obj.Add('runtime_download_packages', RuntimePackagesCount);
      Obj.Add('runtime_dependency_assets', RuntimeDependencyAssetsCount);
      DataObj := TJSONObject.Create;
      DataObj.Add('mode', 'website-bootstrap');
      DataObj.Add('offline', GOptions.Offline);
      DataObj.Add('source', StrToU8(GStoreSource));
      DataObj.Add('site_base', StrToU8(GOptions.SiteBase));
      DataObj.Add('image_base', '/assets/zstudio/demo/');
      Obj.Add('runtime_data', DataObj);
      DemoObj := TJSONObject.Create;
      DemoObj.Add('demo_root_configured', Trim(Paths.DemoRoot) <> '');
      DemoObj.Add('install_root_configured', Trim(Paths.InstallRoot) <> '');
      DemoObj.Add('models_root_configured', Trim(Paths.ModelsRoot) <> '');
      DemoObj.Add('pmmake_found', (Paths.PmmakeExe <> '') and FileExists(Paths.PmmakeExe));
      DemoObj.Add('modelscope_found', (Paths.ModelscopeExe <> '') and FileExists(Paths.ModelscopeExe));
      EnvInfo := DetectEnv(Paths);
      DemoObj.Add('python_found', (EnvInfo.PythonExe <> '') and FileExists(EnvInfo.PythonExe));
      if EnvInfo.PythonExe <> '' then
        DemoObj.Add('python_exe', StrToU8(EnvInfo.PythonExe));
      if EnvInfo.CMakeExe <> '' then
        DemoObj.Add('cmake_exe', StrToU8(EnvInfo.CMakeExe));
      DemoObj.Add('cpp_compiler_found', (EnvInfo.GppExe <> '') or (EnvInfo.ClangPpExe <> '') or
        ((EnvInfo.ClExe <> '') and FileExists(EnvInfo.ClExe)));
      DemoObj.Add('msbuild_found', (EnvInfo.MSBuildExe <> '') and FileExists(EnvInfo.MSBuildExe));
      DemoObj.Add('managed_modelscope_found', FileExists(ManagedModelscopeExe));
      Obj.Add('environment', DemoObj);
      ToolsObj := TJSONObject.Create;
      ToolsObj.Add('tools_dir', StrToU8(Paths.ToolsDir));
      ToolsObj.Add('git_bundled', BundledToolPath('git\cmd\git.exe') <> '');
      ToolsObj.Add('curl_bundled', BundledToolPath('curl\bin\curl.exe') <> '');
      ToolsObj.Add('sevenzip_bundled', BundledToolPath('7zip\7z.exe') <> '');
      ToolsObj.Add('python_bundled', BundledToolPath('python\python.exe') <> '');
      ToolsObj.Add('pmmake_bundled', BundledToolPath('pmmake\pmmake.exe') <> '');
      ToolsObj.Add('download_source', StrToU8(GDownloadSource));
      ToolsObj.Add('bundle_model_example', StrToU8(Store.RecommendedModelForRepo('TTS-LF')));
      Obj.Add('tools', ToolsObj);
      EmitJson(Obj, GOptions.OutFile);
      if Ok then
        Result := 0
      else
        Result := 1;
    finally
      Obj.Free;
    end;
  finally
    Store.Free;
  end;
end;

procedure AddEnvDiagnostics(Obj: TJSONObject; const E: TZStudioEnvInfo);
begin
  Obj.Add('python_found', (E.PythonExe <> '') and FileExists(E.PythonExe));
  Obj.Add('python_exe', StrToU8(E.PythonExe));
  Obj.Add('python_launcher', SameText(ExtractFileName(E.PythonExe), 'py.exe'));
  Obj.Add('git_exe', StrToU8(E.GitExe));
  Obj.Add('cmake_found', (E.CMakeExe <> '') and FileExists(E.CMakeExe));
  Obj.Add('cmake_exe', StrToU8(E.CMakeExe));
  Obj.Add('gpp_exe', StrToU8(E.GppExe));
  Obj.Add('clangxx_exe', StrToU8(E.ClangPpExe));
  Obj.Add('msvc_cl_exe', StrToU8(E.ClExe));
  Obj.Add('msbuild_exe', StrToU8(E.MSBuildExe));
  Obj.Add('make_exe', StrToU8(E.MakeExe));
  Obj.Add('ninja_exe', StrToU8(E.NinjaExe));
  Obj.Add('vs_generator', StrToU8(E.VSGenerator));
  Obj.Add('cpp_compiler_found', (E.GppExe <> '') or (E.ClangPpExe <> '') or
    ((E.ClExe <> '') and FileExists(E.ClExe)));
  Obj.Add('cpp_build_tools_found', ((E.CMakeExe <> '') and FileExists(E.CMakeExe)) and
    ((E.VSGenerator <> '') or (E.GppExe <> '') or (E.ClangPpExe <> '') or
     ((E.MSBuildExe <> '') and FileExists(E.MSBuildExe))));
  Obj.Add('pmmake_exe', StrToU8(E.PmmakeExe));
  Obj.Add('modelscope_exe', StrToU8(E.ModelscopeExe));
  Obj.Add('managed_modelscope_exe', StrToU8(E.ManagedModelscopeExe));
end;

function RunCheckEnv: Integer;
var
  Paths: TZStudioPaths;
  E: TZStudioEnvInfo;
  Obj: TJSONObject;
  Ok, PyOk, CppOk, ModelOk: Boolean;
begin
  Result := 1;
  Paths := ResolvePaths(GOptions);
  E := DetectEnv(Paths);
  PyOk := (E.PythonExe <> '') and FileExists(E.PythonExe);
  CppOk := ((E.CMakeExe <> '') and FileExists(E.CMakeExe)) and
    ((E.GppExe <> '') or (E.ClangPpExe <> '') or ((E.ClExe <> '') and FileExists(E.ClExe)) or
     ((E.MSBuildExe <> '') and FileExists(E.MSBuildExe)));
  ModelOk := FileExists(ManagedModelscopeExe) or
    ((E.ModelscopeExe <> '') and FileExists(E.ModelscopeExe));
  Ok := PyOk and CppOk;
  Obj := TJSONObject.Create;
  try
    Obj.Add('ok', Ok);
    Obj.Add('command', 'check-env');
    Obj.Add('version', StrToU8(ZSTUDIO_VERSION));
    AddEnvDiagnostics(Obj, E);
    Obj.Add('python_ok', PyOk);
    Obj.Add('cpp_ok', CppOk);
    Obj.Add('modelscope_ready', ModelOk);
    EmitJson(Obj, GOptions.OutFile);
  finally
    Obj.Free;
  end;
  if Ok then
    Result := 0;
end;

function PrepareEnvAtPath(const RepoPath: string; const Paths: TZStudioPaths; const LogFile: string;
  out PyOk, BuildOk: Boolean; out PyLog, BuildLog: string): Boolean;
begin
  PyLog := '';
  BuildLog := '';
  PyOk := PreparePythonEnvironment(RepoPath, Paths, LogFile, 5, 35, PyLog);
  BuildOk := False;
  if PyOk then
    BuildOk := BuildRepo(RepoPath, Paths, LogFile, BuildLog);
  Result := PyOk and BuildOk;
end;

function RunPrepareEnv: Integer;
var
  Store: TZStudioStore;
  Paths: TZStudioPaths;
  Target, RepoPath, LogFile, Log, PyLog, BuildLog, Cli, TailText: string;
  Ok, PyOk, BuildOk, DownloadOk, HasBuild: Boolean;
  Repo: TSearchItem;
  Obj: TJSONObject;
begin
  Result := 1;
  Paths := ResolvePaths(GOptions);
  Target := Trim(GOptions.Target);
  if (Target = '') or SameText(Target, 'modelscope') or SameText(Target, 'managed-modelscope') then
  begin
    LogFile := NewLogFile('prepare-env', 'modelscope');
    AppendLog(LogFile, '=== Z-Studio prepare-env modelscope ===');
    Ok := ResolveModelscopeCLI(Paths, LogFile, True, 5, 85, Cli, Log);
    Obj := TJSONObject.Create;
    try
      Obj.Add('ok', Ok);
      Obj.Add('command', 'prepare-env');
      Obj.Add('target', 'modelscope');
      Obj.Add('tool_path', StrToU8(Cli));
      Obj.Add('log_file', StrToU8(LogFile));
      Obj.Add('log_tail', StrToU8(LogTail(Log, 800)));
      EmitJson(Obj, GOptions.OutFile);
    finally
      Obj.Free;
    end;
    if Ok then
      Result := 0;
    Exit;
  end;
  if DirectoryExists(Target) then
  begin
    RepoPath := ExpandFileName(ExcludeTrailingPathDelimiter(Target));
    LogFile := NewLogFile('prepare-env', ExtractFileName(RepoPath));
    AppendLog(LogFile, '=== Z-Studio prepare-env ' + RepoPath + ' ===');
    Ok := PrepareEnvAtPath(RepoPath, Paths, LogFile, PyOk, BuildOk, PyLog, BuildLog);
    HasBuild := HasBuildConfig(RepoPath);
    TailText := LogTail(PyLog + LineEnding + BuildLog, 1000);
    Obj := TJSONObject.Create;
    try
      Obj.Add('ok', Ok);
      Obj.Add('command', 'prepare-env');
      Obj.Add('target', StrToU8(RepoPath));
      Obj.Add('repo_path', StrToU8(RepoPath));
      Obj.Add('python_env_success', PyOk);
      Obj.Add('build_success', BuildOk);
      Obj.Add('has_build_config', HasBuild);
      Obj.Add('log_file', StrToU8(LogFile));
      Obj.Add('log_tail', StrToU8(TailText));
      EmitJson(Obj, GOptions.OutFile);
    finally
      Obj.Free;
    end;
    if Ok then
      Result := 0;
    Exit;
  end;
  if not OpenStore(Store, 'prepare-env') then
    Exit;
  try
    Repo := Store.GetItem('repo', Target);
    if Repo = nil then
    begin
      EmitError('prepare-env', 'unknown_repo',
        'repo not found in database and directory does not exist: ' + Target, GOptions.OutFile);
      Exit(2);
    end;
    try
      RepoPath := RepoDirectoryFor(Repo.Id, Paths);
      LogFile := NewLogFile('prepare-env', Repo.Id);
      AppendLog(LogFile, '=== Z-Studio prepare-env ' + Repo.Id + ' ===');
      DownloadOk := EnsureRepoDownloaded(Repo.Id, Repo.Url, Repo.GiteeUrl, Paths,
        GOptions.Force, LogFile, RepoPath, Log);
      PyOk := False;
      BuildOk := False;
      PyLog := '';
      BuildLog := '';
      if DownloadOk then
      begin
        Store.SetLocalState('repo', Repo.Id, 'installed', RepoPath, 'prepare-env');
        Ok := PrepareEnvAtPath(RepoPath, Paths, LogFile, PyOk, BuildOk, PyLog, BuildLog);
      end
      else
        Ok := False;
      HasBuild := DownloadOk and HasBuildConfig(RepoPath);
      TailText := LogTail(PyLog + LineEnding + BuildLog, 1000);
      Obj := TJSONObject.Create;
      try
        Obj.Add('ok', Ok);
        Obj.Add('command', 'prepare-env');
        Obj.Add('target', StrToU8(Target));
        Obj.Add('repo_id', StrToU8(Repo.Id));
        Obj.Add('repo_path', StrToU8(RepoPath));
        Obj.Add('download_success', DownloadOk);
        Obj.Add('python_env_success', PyOk);
        Obj.Add('build_success', BuildOk);
        Obj.Add('has_build_config', HasBuild);
        Obj.Add('log_file', StrToU8(LogFile));
        if DownloadOk then
          Obj.Add('log_tail', StrToU8(TailText))
        else
        begin
          Obj.Add('error', 'repo_download_failed');
          Obj.Add('log_tail', StrToU8(LogTail(Log, 600)));
        end;
        EmitJson(Obj, GOptions.OutFile);
      finally
        Obj.Free;
      end;
      if Ok then
        Result := 0;
    finally
      Repo.Free;
    end;
  finally
    Store.Free;
  end;
end;

function RunQuery(const Command: string): Integer;
var
  Store: TZStudioStore;
  Items: TList;
  Obj: TJSONObject;
  Arr: TJSONArray;
  I, Total, Limit: Integer;
begin
  Result := 1;
  if not OpenStore(Store, Command) then
    Exit;
  try
    Limit := GOptions.Limit;
    if Limit <= 0 then
      Limit := 50;
    Items := Store.Search(GOptions.Query, GOptions.Kind, GOptions.Category, Limit, Total);
    try
      Obj := TJSONObject.Create;
      try
        Arr := TJSONArray.Create;
        for I := 0 to Items.Count - 1 do
          AddItemJson(Arr, TSearchItem(Items[I]));
        Obj.Add('ok', True);
        Obj.Add('command', StrToU8(Command));
        Obj.Add('query', StrToU8(GOptions.Query));
        Obj.Add('kind', StrToU8(LowerCase(GOptions.Kind)));
        Obj.Add('category', StrToU8(GOptions.Category));
        Obj.Add('total', Total);
        Obj.Add('returned', Items.Count);
        Obj.Add('items', Arr);
        EmitJson(Obj, GOptions.OutFile);
      finally
        Obj.Free;
      end;
      Result := 0;
    finally
      while Items.Count > 0 do
      begin
        TObject(Items[0]).Free;
        Items.Delete(0);
      end;
      Items.Free;
    end;
  finally
    Store.Free;
  end;
end;

function RunLaunch: Integer;
var
  Store: TZStudioStore;
  Paths: TZStudioPaths;
  It: TSearchItem;
  ExePath, ErrMsg, DbFile: string;
  PID: Integer;
  Ok: Boolean;
  Obj: TJSONObject;
begin
  Result := 1;
  if not OpenStore(Store, 'launch') then
    Exit;
  try
    It := Store.GetItem('demo', GOptions.Target);
    if It = nil then
    begin
      EmitError('launch', 'unknown_demo', 'demo not found in database: ' + GOptions.Target, GOptions.OutFile);
      Exit(2);
    end;
    try
      Paths := ResolvePaths(GOptions);
      ExePath := ResolveDemoExe(It.ExeRel, It.ExeName, It.RepoId, Paths);
      if ExePath = '' then
      begin
        EmitError('launch', 'demo_not_local',
          'demo executable not found locally; configure --demo-root or run --run-repo ' + It.RepoId,
          GOptions.OutFile);
        Exit(3);
      end;
      Ok := LaunchDetached(ExePath, ExtractFileDir(ExePath), PID, ErrMsg);
      DbFile := EnsureDatabase(GOptions);
      Obj := TJSONObject.Create;
      try
        Obj.Add('ok', Ok);
        Obj.Add('command', 'launch');
        Obj.Add('demo_id', StrToU8(It.Id));
        Obj.Add('repo_id', StrToU8(It.RepoId));
        Obj.Add('exe_path', StrToU8(ExePath));
        Obj.Add('requires_local_service', It.RequiresLocalService);
        if Ok then
        begin
          Obj.Add('pid', PID);
          Store.SetLocalState('demo', It.Id, 'launched', ExePath, 'PID ' + IntToStr(PID));
        end
        else
        begin
          Obj.Add('error', 'launch_failed');
          Obj.Add('message', StrToU8(ErrMsg));
        end;
        EmitJson(Obj, GOptions.OutFile);
      finally
        Obj.Free;
      end;
      if Ok then
        Result := 0
      else
        Result := 1;
    finally
      It.Free;
    end;
  finally
    Store.Free;
  end;
end;

function RunRunDemo: Integer;
var
  Store: TZStudioStore;
  Paths: TZStudioPaths;
  Demo: TSearchItem;
  LogFile, ModelId: string;
  LaunchOk: Boolean;
  Outcome: TJobOutcome;
  Obj: TJSONObject;
begin
  Result := 1;
  if not OpenStore(Store, 'run-demo') then
    Exit;
  try
    Demo := Store.GetItem('demo', GOptions.Target);
    if Demo = nil then
    begin
      EmitError('run-demo', 'unknown_demo', 'demo not found in database: ' + GOptions.Target, GOptions.OutFile);
      Exit(2);
    end;
    try
      Paths := ResolvePaths(GOptions);
      LogFile := NewLogFile('run-demo', Demo.Id);
      AppendLog(LogFile, '=== Z-Studio run-demo ' + Demo.Id + ' (repo ' + Demo.RepoId + ') ===');
      ModelId := '';
      if Demo.RequiresLocalService or (Pos('模型', Demo.Dependencies) > 0) then
        ModelId := Store.RecommendedModelForRepo(Demo.RepoId);
      LaunchOk := EnsureDemoAndLaunch(Demo.Id, Demo.RepoId, Demo.Url, Demo.GiteeUrl,
        Demo.ExeRel, Demo.ExeName, ModelId, Paths, GOptions.AllowBuild, LogFile, Outcome);
      Obj := TJSONObject.Create;
      try
        Obj.Add('ok', LaunchOk);
        Obj.Add('command', 'run-demo');
        Obj.Add('demo_id', StrToU8(Demo.Id));
        Obj.Add('demo_title', StrToU8(Demo.Title));
        Obj.Add('repo_id', StrToU8(Demo.RepoId));
        Obj.Add('requires_local_service', Demo.RequiresLocalService);
        Obj.Add('recommended_model', StrToU8(ModelId));
        Obj.Add('log_file', StrToU8(LogFile));
        Obj.Add('log_tail', StrToU8(Copy(LastNonEmptyLine(LogFile), 1, 600)));
        if LaunchOk then
        begin
          Obj.Add('launch_success', True);
          Obj.Add('launch_message', StrToU8(Outcome.Message));
          Obj.Add('launch_path', StrToU8(Outcome.Path));
          if Outcome.Path <> '' then
            Store.SetLocalState('demo', Demo.Id, 'launched', Outcome.Path, Outcome.Message);
        end
        else
        begin
          Obj.Add('launch_success', False);
          Obj.Add('error', 'demo_run_failed');
          Obj.Add('message', StrToU8(Outcome.Message));
          if Outcome.Path <> '' then
            Obj.Add('launch_path', StrToU8(Outcome.Path));
        end;
        EmitJson(Obj, GOptions.OutFile);
      finally
        Obj.Free;
      end;
      if LaunchOk then
        Result := 0;
    finally
      Demo.Free;
    end;
  finally
    Store.Free;
  end;
end;

function RunRepo(const Command: string; LaunchDemo: Boolean): Integer;
var
  Store: TZStudioStore;
  Paths: TZStudioPaths;
  Repo, Demo: TSearchItem;
  LogFile, RepoPath, Log, BuildLog, DemoId, RepoId, ModelId: string;
  Ok, BuildOk, LaunchOk, HasPrimary: Boolean;
  Outcome: TJobOutcome;
  Obj: TJSONObject;
begin
  Result := 1;
  if not OpenStore(Store, Command) then
    Exit;
  try
    Repo := Store.GetItem('repo', GOptions.Target);
    if Repo = nil then
    begin
      EmitError(Command, 'unknown_repo', 'repo not found in database: ' + GOptions.Target, GOptions.OutFile);
      Exit(2);
    end;
    try
      Paths := ResolvePaths(GOptions);
      RepoId := Repo.Id;
      LogFile := NewLogFile(Command, RepoId);
      AppendLog(LogFile, '=== Z-Studio ' + Command + ' ' + RepoId + ' ===');
      Ok := EnsureRepoDownloaded(RepoId, Repo.Url, Repo.GiteeUrl, Paths,
        GOptions.Force, LogFile, RepoPath, Log);
      Obj := TJSONObject.Create;
      try
        Obj.Add('ok', Ok);
        Obj.Add('command', StrToU8(Command));
        Obj.Add('repo_id', StrToU8(RepoId));
        Obj.Add('repo_path', StrToU8(RepoPath));
        Obj.Add('log_file', StrToU8(LogFile));
        Obj.Add('log_tail', StrToU8(Copy(LastNonEmptyLine(Log), 1, 600)));
        if Ok then
        begin
          Store.SetLocalState('repo', RepoId, 'installed', RepoPath, Command);
          HasPrimary := False;
          if LaunchDemo then
          begin
            DemoId := Repo.PrimaryDemoId;
            Obj.Add('primary_demo_id', StrToU8(DemoId));
            Demo := nil;
            if DemoId <> '' then
              Demo := Store.GetItem('demo', DemoId);
            if Demo <> nil then
            begin
              HasPrimary := True;
              try
                ModelId := '';
                if Demo.RequiresLocalService or (Pos('模型', Demo.Dependencies) > 0) then
                  ModelId := Store.RecommendedModelForRepo(Demo.RepoId);
                LaunchOk := EnsureDemoAndLaunch(Demo.Id, Demo.RepoId, Demo.Url, Demo.GiteeUrl,
                  Demo.ExeRel, Demo.ExeName, ModelId, Paths, GOptions.AllowBuild, LogFile, Outcome);
                Obj.Add('launch_success', LaunchOk);
                Obj.Add('launch_message', StrToU8(Outcome.Message));
                Obj.Add('launch_path', StrToU8(Outcome.Path));
                if Outcome.Success then
                  Store.SetLocalState('demo', Demo.Id, 'launched', Outcome.Path, Outcome.Message);
                if not LaunchOk then
                begin
                  Obj.Add('ok', False);
                  Ok := False;
                end;
              finally
                Demo.Free;
              end;
            end
            else
            begin
              Obj.Add('launch_success', False);
              Obj.Add('launch_message', StrToU8('仓库未登记代表 Demo，改为仅下载并构建'));
            end;
          end;
          if ((not LaunchDemo) or (not HasPrimary)) and GOptions.AllowBuild and
            (LaunchDemo or FileExists(IncludeTrailingPathDelimiter(RepoPath) + 'pmmake.pms')) then
          begin
            BuildOk := BuildRepo(RepoPath, Paths, LogFile, BuildLog);
            Obj.Add('build_success', BuildOk);
            Obj.Add('build_tail', StrToU8(LogTail(Trim(BuildLog), 500)));
            Obj.Add('has_build_config', HasBuildConfig(RepoPath));
            if not BuildOk then
            begin
              Obj.Add('ok', False);
              Ok := False;
            end;
          end;
        end
        else
        begin
          Obj.Add('error', 'repo_download_failed');
          Obj.Add('message', StrToU8(LogTail(Log, 600)));
        end;
        EmitJson(Obj, GOptions.OutFile);
      finally
        Obj.Free;
      end;
      if Ok then
        Result := 0
      else
        Result := 1;
    finally
      Repo.Free;
    end;
  finally
    Store.Free;
  end;
end;

function RunDownloadModel: Integer;
var
  Store: TZStudioStore;
  Paths: TZStudioPaths;
  LogFile, ModelPath, Log: string;
  Ok: Boolean;
  Obj: TJSONObject;
begin
  Result := 1;
  if not OpenStore(Store, 'download-model') then
    Exit;
  try
    Paths := ResolvePaths(GOptions);
    LogFile := NewLogFile('download-model', GOptions.Target);
    AppendLog(LogFile, '=== Z-Studio download-model ' + GOptions.Target + ' ===');
    Ok := DownloadModel(GOptions.Target, GOptions.IncludePattern, Paths, LogFile, ModelPath, Log);
    Obj := TJSONObject.Create;
    try
      Obj.Add('ok', Ok);
      Obj.Add('command', 'download-model');
      Obj.Add('model_id', StrToU8(GOptions.Target));
      Obj.Add('model_path', StrToU8(ModelPath));
      Obj.Add('include_pattern', StrToU8(GOptions.IncludePattern));
      Obj.Add('log_file', StrToU8(LogFile));
      Obj.Add('log_tail', StrToU8(Copy(LastNonEmptyLine(Log), 1, 600)));
      if Ok then
        Store.SetLocalState('model', GOptions.Target, 'downloaded', ModelPath, 'modelscope cli')
      else
        Obj.Add('error', 'model_download_failed');
      EmitJson(Obj, GOptions.OutFile);
    finally
      Obj.Free;
    end;
    if Ok then
      Result := 0
    else
      Result := 1;
  finally
    Store.Free;
  end;
end;

function RunDownloadBundle: Integer;
var
  Store: TZStudioStore;
  Paths: TZStudioPaths;
  Repo: TSearchItem;
  LogFile, RepoPath, ModelPath, Log, ModelLog, ModelId, Combined: string;
  Ok: Boolean;
  Obj: TJSONObject;
begin
  Result := 1;
  if not OpenStore(Store, 'download-bundle') then
    Exit;
  try
    Repo := Store.GetItem('repo', GOptions.Target);
    if Repo = nil then
    begin
      EmitError('download-bundle', 'unknown_repo', 'repo not found in database: ' + GOptions.Target, GOptions.OutFile);
      Exit(2);
    end;
    try
      Paths := ResolvePaths(GOptions);
      ModelId := Store.RecommendedModelForRepo(Repo.Id);
      LogFile := NewLogFile('download-bundle', Repo.Id);
      AppendLog(LogFile, '=== Z-Studio download-bundle ' + Repo.Id + ' model=' + ModelId + ' ===');
      Ok := EnsureRepoDownloaded(Repo.Id, Repo.Url, Repo.GiteeUrl, Paths, GOptions.Force, LogFile, RepoPath, Log);
      if Ok then
      begin
        Store.SetLocalState('repo', Repo.Id, 'installed', RepoPath, 'download-bundle');
        if ModelId <> '' then
        begin
          Ok := DownloadModelRange(ModelId, GOptions.IncludePattern, Paths, LogFile, 4, 92, GOptions.Force, ModelPath, ModelLog);
          Combined := LogTail(Log + LineEnding + ModelLog, 20000);
          if Ok then
            Store.SetLocalState('model', ModelId, 'downloaded', ModelPath, 'download-bundle');
        end
        else
        begin
          ModelPath := '';
          Combined := Log;
        end;
      end
      else
      begin
        ModelPath := '';
        Combined := Log;
      end;
      Obj := TJSONObject.Create;
      try
        Obj.Add('ok', Ok);
        Obj.Add('command', 'download-bundle');
        Obj.Add('repo_id', StrToU8(Repo.Id));
        Obj.Add('repo_path', StrToU8(RepoPath));
        Obj.Add('model_id', StrToU8(ModelId));
        Obj.Add('model_path', StrToU8(ModelPath));
        Obj.Add('download_source', StrToU8(GDownloadSource));
        Obj.Add('log_file', StrToU8(LogFile));
        Obj.Add('log_tail', StrToU8(Copy(LastNonEmptyLine(Combined), 1, 600)));
        if not Ok then
          Obj.Add('error', 'bundle_download_failed');
        EmitJson(Obj, GOptions.OutFile);
      finally
        Obj.Free;
      end;
      if Ok then
        Result := 0
      else
        Result := 1;
    finally
      Repo.Free;
    end;
  finally
    Store.Free;
  end;
end;

function RunIntegrateProject: Integer;
var
  Store: TZStudioStore;
  Paths: TZStudioPaths;
  Item: TSearchItem;
  RepoId, RepoName, RepoDir, ProjName, ProjDir, LogTail: string;
  R: TZProjectIntegrationResult;
  Ok: Boolean;
  Obj: TJSONObject;
begin
  Result := 1;
  if not OpenStore(Store, 'integrate-project') then
    Exit;
  try
    Paths := ResolvePaths(GOptions);
    RepoDir := ExpandFileName(NormalizeSlashes(Trim(GOptions.Target)));
    RepoId := '';
    RepoName := Trim(GOptions.RepoName);
    if not DirectoryExists(RepoDir) then
    begin
      Item := Store.GetItem('repo', GOptions.Target);
      if Item = nil then
      begin
        EmitError('integrate-project', 'repo_not_found_or_not_local',
          '仓库目录不存在，且数据库中没有该仓库：' + GOptions.Target, GOptions.OutFile);
        Exit(2);
      end;
      try
        RepoId := Item.Id;
        if RepoName = '' then
          RepoName := Item.Title;
        RepoDir := RepoDirectoryFor(Item.Id, Paths);
      finally
        Item.Free;
      end;
      if not DirectoryExists(RepoDir) then
      begin
        EmitError('integrate-project', 'repo_not_downloaded',
          '仓库尚未下载到本机：' + RepoDir, GOptions.OutFile);
        Exit(2);
      end;
    end
    else
    begin
      RepoDir := ExcludeTrailingPathDelimiter(RepoDir);
      if RepoName = '' then
        RepoName := ExtractFileName(RepoDir);
      RepoId := RepoName;
    end;
    ProjDir := Trim(GOptions.ProjectDir);
    if ProjDir = '' then
      ProjDir := ExcludeTrailingPathDelimiter(GetCurrentDir) + PathDelim + 'PascalProject';
    ProjName := Trim(GOptions.ProjectName);
    if ProjName = '' then
      ProjName := ExtractFileName(ExcludeTrailingPathDelimiter(ProjDir));
    try
      Ok := IntegrateRepoIntoProject(ProjName, ProjDir, RepoId, RepoName, RepoDir, Paths, nil, R);
    except
      on E: Exception do
      begin
        Ok := False;
        R.Message := E.ClassName + ': ' + E.Message;
      end;
    end;
    if Ok then
      SaveUserProject(Store.Db, R);
    LogTail := R.PmmakeLog;
    if Length(LogTail) > 1200 then
      LogTail := Copy(LogTail, Length(LogTail) - 1199, 1200);
    Obj := TJSONObject.Create;
    try
      Obj.Add('ok', Ok);
      Obj.Add('command', 'integrate-project');
      Obj.Add('project_name', StrToU8(R.ProjectName));
      Obj.Add('project_dir', StrToU8(R.ProjectDir));
      Obj.Add('project_kind', StrToU8(R.ProjectKind));
      Obj.Add('pmmake_file', StrToU8(R.PmmakeFile));
      Obj.Add('repo_id', StrToU8(R.RepoId));
      Obj.Add('repo_name', StrToU8(R.RepoName));
      Obj.Add('repo_dir', StrToU8(R.RepoDir));
      Obj.Add('unit_dir_count', R.UnitDirCount);
      Obj.Add('unit_paths', StrToU8(R.UnitPaths));
      Obj.Add('sample_uses', StrToU8(R.SampleUses));
      Obj.Add('generated_files', StrToU8(R.GeneratedFiles));
      Obj.Add('message', StrToU8(R.Message));
      Obj.Add('log_tail', StrToU8(LogTail));
      if not Ok then
        Obj.Add('error', 'integrate_failed');
      EmitJson(Obj, GOptions.OutFile);
    finally
      Obj.Free;
    end;
    if Ok then
      Result := 0
    else
      Result := 1;
  finally
    Store.Free;
  end;
end;

function RunImportKb: Integer;
var
  Store: TZStudioStore;
  Paths: TZStudioPaths;
  Dir, Err: string;
  Imported, Skipped: Integer;
  Ok: Boolean;
  Obj: TJSONObject;
begin
  Result := 1;
  if not OpenStore(Store, 'import-kb') then
    Exit;
  try
    Paths := ResolvePaths(GOptions);
    Dir := Trim(GOptions.Target);
    if Dir = '' then
      Dir := Paths.KnowledgeRoot;
    Ok := False;
    if Dir = '' then
      Err := 'no knowledge directory configured; pass --import-kb=<dir> or configure it in settings'
    else
      Ok := Store.ImportKnowledgeDir(Dir, Imported, Skipped, Err);
    Obj := TJSONObject.Create;
    try
      Obj.Add('ok', Ok);
      Obj.Add('command', 'import-kb');
      Obj.Add('dir', StrToU8(Dir));
      Obj.Add('imported', Imported);
      Obj.Add('skipped', Skipped);
      Obj.Add('knowledge_count', Store.CountByKind('knowledge'));
      if not Ok then
        Obj.Add('message', StrToU8(Err));
      EmitJson(Obj, GOptions.OutFile);
    finally
      Obj.Free;
    end;
    if Ok then
      Result := 0
    else
      Result := 1;
  finally
    Store.Free;
  end;
end;

function RunSyncSite: Integer;
var
  Store: TZStudioStore;
  DbFile, Base, Err, Src, Ver: string;
  C: TZStudioCounts;
  Ok: Boolean;
  Obj: TJSONObject;
begin
  Result := 1;
  Base := Trim(GOptions.SiteBase);
  if Base = '' then
    Base := DefaultSiteBase;
  try
    DbFile := EnsureDatabase(GOptions);
    Store := TZStudioStore.Create(DbFile);
  except
    on E: Exception do
    begin
      EmitError('sync-site', 'db_open_failed', E.Message, GOptions.OutFile);
      Exit;
    end;
  end;
  try
    Ok := SyncRuntimeData(Base, DbFile, GOptions.Offline, C, Ver, Src, Err);
    GStoreSynced := True;
    GStoreSyncOk := Ok;
    GStoreSource := Src;
    GStoreVersion := Ver;
    GStoreSyncError := Err;
    Obj := TJSONObject.Create;
    try
      Obj.Add('ok', Ok);
      Obj.Add('command', 'sync-site');
      Obj.Add('site_base', StrToU8(Base));
      Obj.Add('data_source', StrToU8(Src));
      Obj.Add('dataset_version', StrToU8(Ver));
      Obj.Add('repo_count', C.Repos);
      Obj.Add('demo_count', C.Demos);
      Obj.Add('model_count', C.Models);
      Obj.Add('knowledge_count', C.Knowledge);
      Obj.Add('image_count', C.Images);
      Obj.Add('demo_image_rows', C.DemoImages);
      Obj.Add('project_count', C.Projects);
      Obj.Add('update_count', C.Updates);
      Obj.Add('runtime_download_packages', RuntimePackagesCount);
      Obj.Add('runtime_dependency_assets', RuntimeDependencyAssetsCount);
      if Ok then
      begin
        Obj.Add('total_project_count', Store.CountByKind('project'));
        Obj.Add('total_update_count', Store.CountByKind('update'));
      end
      else
        Obj.Add('message', StrToU8(Err));
      EmitJson(Obj, GOptions.OutFile);
    finally
      Obj.Free;
    end;
    if Ok then
      Result := 0;
  finally
    Store.Free;
  end;
end;

function RunProbePip: Integer;
var
  Probes: TPipMirrorProbeArray;
  Order: TStringList;
  LogFile, Log, Pref, SelectedKey, SelectedName, SelectedUrl: string;
  I, Healthy: Integer;
  Obj, M: TJSONObject;
  Arr, OrderArr: TJSONArray;
begin
  Result := 1;
  Pref := Trim(GOptions.PipMirror);
  if Pref <> '' then
    Pref := NormalizePipMirrorChoice(Pref)
  else
    Pref := NormalizePipMirrorChoice(GPipMirrorChoice);
  LogFile := NewLogFile('probe-pip', 'pip_mirrors_' + FormatDateTime('yyyymmdd_hhnnss', Now));
  Probes := ProbePipMirrors(LogFile);
  Order := TStringList.Create;
  try
    BuildPipMirrorOrder(Pref, LogFile, Order, Log);
    Healthy := 0;
    for I := 0 to High(Probes) do
      if Probes[I].Ok then
        Inc(Healthy);
    SelectedKey := '';
    SelectedName := '';
    SelectedUrl := '';
    if Order.Count > 0 then
    begin
      SelectedUrl := Order[0];
      for I := 0 to High(Probes) do
        if Probes[I].IndexUrl = SelectedUrl then
        begin
          SelectedKey := Probes[I].Key;
          SelectedName := Probes[I].Name;
          Break;
        end;
      if SelectedKey = '' then
      begin
        SelectedKey := NormalizePipMirrorChoice(SelectedUrl);
        SelectedName := PipMirrorDisplayName(SelectedKey);
      end;
    end;
    Obj := TJSONObject.Create;
    try
      Obj.Add('ok', Healthy > 0);
      Obj.Add('command', 'probe-pip');
      Obj.Add('preference', StrToU8(Pref));
      Obj.Add('healthy_count', Healthy);
      Obj.Add('selected_key', StrToU8(SelectedKey));
      Obj.Add('selected_name', StrToU8(SelectedName));
      Obj.Add('selected_url', StrToU8(SelectedUrl));
      Obj.Add('summary', StrToU8(Log));
      Obj.Add('log_file', StrToU8(LogFile));
      Arr := TJSONArray.Create;
      for I := 0 to High(Probes) do
      begin
        M := TJSONObject.Create;
        M.Add('key', StrToU8(Probes[I].Key));
        M.Add('name', StrToU8(Probes[I].Name));
        M.Add('index_url', StrToU8(Probes[I].IndexUrl));
        M.Add('test_url', StrToU8(Probes[I].TestUrl));
        M.Add('http_code', Probes[I].HttpCode);
        M.Add('speed_bps', Probes[I].SpeedBps);
        M.Add('speed_mbps', Probes[I].SpeedBps / 1048576.0);
        M.Add('time_sec', Probes[I].TimeSec);
        M.Add('ok', Probes[I].Ok);
        M.Add('note', StrToU8(Probes[I].Note));
        Arr.Add(M);
      end;
      Obj.Add('mirrors', Arr);
      OrderArr := TJSONArray.Create;
      for I := 0 to Order.Count - 1 do
        OrderArr.Add(StrToU8(Order[I]));
      Obj.Add('order', OrderArr);
      EmitJson(Obj, GOptions.OutFile);
    finally
      Obj.Free;
    end;
    if Healthy > 0 then
      Result := 0;
  finally
    Order.Free;
  end;
end;

function RunDepsList: Integer;
var
  Obj, M: TJSONObject;
  Arr, ChArr: TJSONArray;
  Spec: TZDependencyAsset;
  Channels: TZDownloadChannels;
  I, C: Integer;
begin
  Result := 1;
  EnsureRuntimeRules;
  Obj := TJSONObject.Create;
  try
    Obj.Add('ok', True);
    Obj.Add('command', 'deps');
    Obj.Add('data_source', StrToU8(GStoreSource));
    Obj.Add('rules_from_website', RuntimeRulesActive);
    Arr := TJSONArray.Create;
    for I := 0 to DependencyAssetCount - 1 do
    begin
      Spec := DependencyAssetAt(I);
      Channels := ResolveDependencyChannels(Spec, GOptions.SiteBase);
      M := TJSONObject.Create;
      M.Add('id', StrToU8(Spec.Id));
      M.Add('title', StrToU8(Spec.Title));
      M.Add('category', StrToU8(Spec.Category));
      M.Add('platform', StrToU8(Spec.Platform));
      M.Add('detail', StrToU8(Spec.Detail));
      M.Add('repo', StrToU8(Spec.RepoSlug));
      M.Add('tag', StrToU8(Spec.Tag));
      M.Add('asset', StrToU8(Spec.Asset));
      ChArr := TJSONArray.Create;
      for C := 0 to High(Channels) do
        ChArr.Add(StrToU8(Channels[C].Key + '=' + Channels[C].Url));
      M.Add('channels', ChArr);
      Arr.Add(M);
    end;
    Obj.Add('count', Arr.Count);
    Obj.Add('items', Arr);
    EmitJson(Obj, GOptions.OutFile);
    Result := 0;
  finally
    Obj.Free;
  end;
end;

function RunDownloadDep: Integer;
var
  Spec: TZDependencyAsset;
  Channels: TZDownloadChannels;
  DestDir, LogFile, SavedPath, UsedKey, Log: string;
  Ok: Boolean;
  Obj, M: TJSONObject;
  Arr: TJSONArray;
  I: Integer;
begin
  Result := 1;
  EnsureRuntimeRules;
  if not FindDependencyAsset(GOptions.Target, Spec) then
  begin
    EmitError('download-dep', 'unknown_dependency', 'Unknown dependency asset: ' + GOptions.Target, GOptions.OutFile);
    Exit;
  end;
  Channels := ResolveDependencyChannels(Spec, GOptions.SiteBase);
  DestDir := Trim(GOptions.DestDir);
  if DestDir = '' then
    DestDir := IncludeTrailingPathDelimiter(LocalAppDir) + 'deps' + PathDelim +
      SafeFileComponent(Spec.Category) + PathDelim + SafeFileComponent(Spec.Platform);
  LogFile := NewLogFile('download-dep', Spec.Id);
  AppendLog(LogFile, '=== Z-Studio download-dep ' + Spec.Id + ' ===');
  Ok := DownloadAssetWithFallback(Channels, DestDir, GOptions.Source, LogFile, 5, 90,
    SavedPath, UsedKey, Log);
  Obj := TJSONObject.Create;
  try
    Obj.Add('ok', Ok);
    Obj.Add('command', 'download-dep');
    Obj.Add('id', StrToU8(Spec.Id));
    Obj.Add('title', StrToU8(Spec.Title));
    Obj.Add('platform', StrToU8(Spec.Platform));
    Obj.Add('asset', StrToU8(Spec.Asset));
    Obj.Add('dest_dir', StrToU8(DestDir));
    Obj.Add('saved_path', StrToU8(SavedPath));
    Obj.Add('used_source', StrToU8(UsedKey));
    Obj.Add('log_file', StrToU8(LogFile));
    if FileExists(SavedPath) then
      Obj.Add('bytes', FileUtil.FileSize(SavedPath));
    Obj.Add('summary', StrToU8(LogTail(Log, 2000)));
    Arr := TJSONArray.Create;
    for I := 0 to High(Channels) do
    begin
      M := TJSONObject.Create;
      M.Add('key', StrToU8(Channels[I].Key));
      M.Add('caption', StrToU8(Channels[I].Caption));
      M.Add('url', StrToU8(Channels[I].Url));
      Arr.Add(M);
    end;
    Obj.Add('channels', Arr);
    EmitJson(Obj, GOptions.OutFile);
  finally
    Obj.Free;
  end;
  if Ok then
    Result := 0;
end;

function RunDownloadUrl: Integer;
var
  Raw, Rest, OneUrl, DestDir, LogFile, SavedPath, UsedKey, Log: string;
  Channels, OneChannels: TZDownloadChannels;
  P, I, J, K, N: Integer;
  Duplicate, Ok: Boolean;
  Obj, M: TJSONObject;
  Arr: TJSONArray;
begin
  Result := 1;
  Raw := Trim(GOptions.Url);
  if Raw = '' then
  begin
    EmitError('download-url', 'empty_url', 'No URL supplied', GOptions.OutFile);
    Exit;
  end;
  Channels := nil;
  Rest := Raw;
  while Trim(Rest) <> '' do
  begin
    P := Pos('|', Rest);
    if P > 0 then
    begin
      OneUrl := Trim(Copy(Rest, 1, P - 1));
      Rest := Copy(Rest, P + 1, MaxInt);
    end
    else
    begin
      OneUrl := Trim(Rest);
      Rest := '';
    end;
    if OneUrl = '' then
      Continue;
    OneChannels := ResolveCustomDownloadChannels(OneUrl, GOptions.SiteBase);
    for J := 0 to High(OneChannels) do
    begin
      Duplicate := False;
      for K := 0 to High(Channels) do
        if SameText(Channels[K].Url, OneChannels[J].Url) then
        begin
          Duplicate := True;
          Break;
        end;
      if not Duplicate then
      begin
        N := Length(Channels);
        SetLength(Channels, N + 1);
        Channels[N] := OneChannels[J];
        if Channels[N].Key = 'direct' then
          Channels[N].Caption := '直链 ' + IntToStr(N + 1);
      end;
    end;
  end;
  if Length(Channels) = 0 then
  begin
    EmitError('download-url', 'empty_url', 'No usable URL supplied', GOptions.OutFile);
    Exit;
  end;
  DestDir := Trim(GOptions.DestDir);
  if DestDir = '' then
    DestDir := IncludeTrailingPathDelimiter(LocalAppDir) + 'deps' + PathDelim + 'custom';
  LogFile := NewLogFile('download-url', 'custom');
  AppendLog(LogFile, '=== Z-Studio download-url ' + Raw + ' ===');
  Ok := DownloadAssetWithFallback(Channels, DestDir, GOptions.Source, LogFile, 5, 90,
    SavedPath, UsedKey, Log);
  Obj := TJSONObject.Create;
  try
    Obj.Add('ok', Ok);
    Obj.Add('command', 'download-url');
    Obj.Add('url', StrToU8(Raw));
    Obj.Add('dest_dir', StrToU8(DestDir));
    Obj.Add('saved_path', StrToU8(SavedPath));
    Obj.Add('used_source', StrToU8(UsedKey));
    Obj.Add('log_file', StrToU8(LogFile));
    if FileExists(SavedPath) then
      Obj.Add('bytes', FileUtil.FileSize(SavedPath));
    Obj.Add('summary', StrToU8(LogTail(Log, 2000)));
    Arr := TJSONArray.Create;
    for I := 0 to High(Channels) do
    begin
      M := TJSONObject.Create;
      M.Add('key', StrToU8(Channels[I].Key));
      M.Add('caption', StrToU8(Channels[I].Caption));
      M.Add('url', StrToU8(Channels[I].Url));
      Arr.Add(M);
    end;
    Obj.Add('channels', Arr);
    EmitJson(Obj, GOptions.OutFile);
  finally
    Obj.Free;
  end;
  if Ok then
    Result := 0;
end;

function RunProjectEnv: Integer;
var
  Paths: TZStudioPaths;
  Dir, Variant, LogFile, Log, LogText, PyVer, TorchVer, EnvCfg: string;
  Ok: Boolean;
  Obj: TJSONObject;
begin
  Result := 1;
  Dir := Trim(GOptions.Target);
  if Dir = '' then
    Dir := Trim(GOptions.ProjectDir);
  if Dir = '' then
  begin
    EmitError('project-env', 'missing_project', 'No project directory supplied', GOptions.OutFile);
    Exit;
  end;
  Dir := ExcludeTrailingPathDelimiter(ExpandFileName(Dir));
  Paths := ResolvePaths(GOptions);
  Variant := Trim(GOptions.TorchVariant);
  if Variant = '' then
    Variant := GTorchVariant;
  LogFile := NewLogFile('project-env', ExtractFileName(Dir));
  AppendLog(LogFile, '=== Z-Studio project-env ' + Dir + ' ===');
  Ok := PrepareProjectEnv(Dir, GOptions.PythonVersion, Variant, GOptions.WithTorch,
    Paths, LogFile, 5, 90, Log);
  PyVer := '';
  TorchVer := '';
  if Ok then
  begin
    PyVer := ReadProjectPythonVersion(Dir);
    TorchVer := ReadProjectTorchVariant(Dir, Variant);
  end;
  EnvCfg := IncludeTrailingPathDelimiter(Dir) + '.zstudio' + PathDelim + 'env.json';
  LogText := LogTail(Log, 2000);
  Obj := TJSONObject.Create;
  try
    Obj.Add('ok', Ok);
    Obj.Add('command', 'project-env');
    Obj.Add('project_dir', StrToU8(Dir));
    Obj.Add('python_version', StrToU8(PyVer));
    Obj.Add('torch_variant', StrToU8(TorchVer));
    Obj.Add('env_config', StrToU8(EnvCfg));
    Obj.Add('run_script_windows', StrToU8(IncludeTrailingPathDelimiter(Dir) + 'run-project.cmd'));
    Obj.Add('run_script_posix', StrToU8(IncludeTrailingPathDelimiter(Dir) + 'run-project.sh'));
    Obj.Add('venv', StrToU8(IncludeTrailingPathDelimiter(Dir) + '.venv'));
    Obj.Add('log_file', StrToU8(LogFile));
    Obj.Add('summary', StrToU8(LogText));
    EmitJson(Obj, GOptions.OutFile);
  finally
    Obj.Free;
  end;
  if Ok then
    Result := 0;
end;
procedure InitCliRuntime;
begin
  if Trim(GOptions.Source) <> '' then
    GDownloadSource := NormalizeSourceName(GOptions.Source)
  else
    GDownloadSource := LoadDownloadSource;
  if Trim(GOptions.PipMirror) <> '' then
    GPipMirrorChoice := NormalizePipMirrorChoice(GOptions.PipMirror)
  else if Trim(SysUtils.GetEnvironmentVariable('ZSTUDIO_PIP_MIRROR')) <> '' then
    GPipMirrorChoice := NormalizePipMirrorChoice(SysUtils.GetEnvironmentVariable('ZSTUDIO_PIP_MIRROR'))
  else
    GPipMirrorChoice := LoadPipMirrorPreference;
  if Trim(GOptions.TorchVariant) <> '' then
    GTorchVariant := NormalizeTorchVariant(GOptions.TorchVariant)
  else
    GTorchVariant := LoadTorchVariantPreference;
end;

function RunCliMode: Integer;
begin
  case GOptions.Mode of
    zmCheck:
      Result := RunCheck;
    zmCheckEnv:
      Result := RunCheckEnv;
    zmPrepareEnv:
      Result := RunPrepareEnv;
    zmProbePip:
      Result := RunProbePip;
    zmList:
      begin
        GOptions.Query := '';
        Result := RunQuery('list');
      end;
    zmSearch:
      Result := RunQuery('search');
    zmLaunch:
      Result := RunLaunch;
    zmRunDemo:
      Result := RunRunDemo;
    zmDownloadRepo:
      Result := RunRepo('download-repo', False);
    zmRunRepo:
      Result := RunRepo('run-repo', True);
    zmDownloadModel:
      Result := RunDownloadModel;
    zmDownloadBundle:
      Result := RunDownloadBundle;
    zmIntegrateProject:
      Result := RunIntegrateProject;
    zmImportKb:
      Result := RunImportKb;
    zmSyncSite:
      Result := RunSyncSite;
    zmDeps:
      Result := RunDepsList;
    zmDownloadDep:
      Result := RunDownloadDep;
    zmDownloadUrl:
      Result := RunDownloadUrl;
    zmProjectEnv:
      Result := RunProjectEnv;
    zmMcp:
      Result := RunMcpServer(False, GOptions.McpHost, GOptions.McpPort, GOptions.McpToken);
    zmMcpHttp:
      Result := RunMcpServer(True, GOptions.McpHost, GOptions.McpPort, GOptions.McpToken);
  else
    begin
      EmitError('cli', 'unsupported_mode',
        'This mode requires the desktop GUI (ZStudio.exe).', GOptions.OutFile);
      Result := 2;
    end;
  end;
end;

function RunCliMain: Integer;
begin
  CliProductName := 'Z-Studio CLI';
  CliProgName := 'zstudio-cli.exe';
  if ParamCount = 0 then
  begin
    PrintUsage;
    Exit(0);
  end;
  if not ParseCommandLine then
  begin
    if ParseErrorText <> '' then
    begin
      EmitError('cli', 'invalid_arguments', ParseErrorText, '');
      Exit(2);
    end;
    Exit(0);
  end;
  InitCliRuntime;
  if GOptions.Mode = zmGui then
  begin
    EmitError('gui', 'unsupported_mode',
      'zstudio-cli.exe is console-only; run ZStudio.exe to open the GUI.', GOptions.OutFile);
    Exit(2);
  end;
  if GOptions.Mode = zmSmoke then
  begin
    EmitError('smoke', 'unsupported_mode',
      '--smoke is the GUI smoke test; use ZStudio.exe --smoke. Use --check for headless validation.',
      GOptions.OutFile);
    Exit(2);
  end;
  Result := RunCliMode;
end;

end.
