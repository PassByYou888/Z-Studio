unit ZStudio.Mcp;

{$mode objfpc}{$H+}

// MCP (Model Context Protocol) server for Z-Studio.
//
// Two transports share the same dispatcher and tool set:
//   --mcp                       newline-delimited JSON-RPC 2.0 over stdin/stdout
//   --mcp-http [--mcp-port=N]   Streamable HTTP endpoint (POST /mcp, GET /healthz)
//
// Tool calls run the existing pure-console CLI commands in a child process and
// forward their JSON result as MCP structuredContent + text content. Keeping
// one implementation in zstudio.cli.pas guarantees CLI, GUI and MCP semantics
// never drift apart.

interface

function RunMcpServer(const HttpTransport: Boolean; const BindHost: string; Port: Integer;
  const AuthToken: string): Integer;

implementation

uses
  SysUtils, Classes, Math, fpjson, jsonparser, fphttpserver, ShellApi, Windows,
  ZStudio.Config, ZStudio.Util, ZStudio.Engine;

const
  MCP_SERVER_NAME = 'z-studio';
  MCP_SERVER_TITLE = 'Z-Studio';
  MCP_SERVER_VERSION = '2.12.0';
  MCP_PROTOCOL_LATEST = '2025-06-18';

var
  GStdinBuffer: RawByteString = '';
  GTempSeq: Integer = 0;

{ ---------------------------------------------------------------------------
  Raw UTF-8 stdio (no console code page conversion, no BOM, no extra stdout)
  --------------------------------------------------------------------------- }

function ReadStdInLine(out Line: RawByteString): Boolean;
var
  H: THandle;
  Buf: array[0..8191] of Byte;
  N, P: DWORD;
  Chunk: RawByteString;
begin
  Line := '';
  H := GetStdHandle(STD_INPUT_HANDLE);
  while True do
  begin
    P := Pos(#10, GStdinBuffer);
    if P > 0 then
    begin
      Line := Copy(GStdinBuffer, 1, P - 1);
      Delete(GStdinBuffer, 1, P);
      if (Length(Line) > 0) and (Line[Length(Line)] = #13) then
        SetLength(Line, Length(Line) - 1);
      Exit(True);
    end;
    if not ReadFile(H, Buf[0], SizeOf(Buf), N, nil) then
    begin
      if Length(GStdinBuffer) > 0 then
      begin
        Line := GStdinBuffer;
        GStdinBuffer := '';
        Exit(True);
      end;
      Exit(False);
    end;
    if N = 0 then
    begin
      if Length(GStdinBuffer) > 0 then
      begin
        Line := GStdinBuffer;
        GStdinBuffer := '';
        Exit(True);
      end;
      Exit(False);
    end;
    SetLength(Chunk, N);
    Move(Buf[0], Chunk[1], N);
    GStdinBuffer := GStdinBuffer + Chunk;
  end;
end;

procedure WriteHandleText(Handle: THandle; const Text: RawByteString);
var
  Data: RawByteString;
  Offset, Total: Integer;
  Written: DWORD;
begin
  if Text = '' then
    Exit;
  Data := Text;
  Offset := 1;
  Total := Length(Data);
  while Total > 0 do
  begin
    if not WriteFile(Handle, Data[Offset], Total, Written, nil) then
      Exit;
    if Written = 0 then
      Exit;
    Inc(Offset, Written);
    Dec(Total, Written);
  end;
end;

procedure WriteStdOutLine(const Text: RawByteString);
begin
  WriteHandleText(GetStdHandle(STD_OUTPUT_HANDLE), Text + #10);
end;

procedure WriteErrLine(const Text: string);
begin
  WriteHandleText(GetStdHandle(STD_ERROR_HANDLE), RawByteString(Text) + #10);
end;

{ ---------------------------------------------------------------------------
  JSON helpers
  --------------------------------------------------------------------------- }

function JsonStr(Obj: TJSONObject; const Name, Default: string): string;
var
  D: TJSONData;
begin
  Result := Default;
  if Obj = nil then
    Exit;
  D := Obj.Find(Name);
  if (D = nil) or (D is TJSONNull) then
    Exit;
  case D.JSONType of
    jtString:
      Result := D.AsString;
    jtNumber, jtBoolean:
      Result := D.AsString;
  else
    Result := '';
  end;
end;

function JsonBool(Obj: TJSONObject; const Name: string; Default: Boolean): Boolean;
var
  D: TJSONData;
  S: string;
begin
  Result := Default;
  if Obj = nil then
    Exit;
  D := Obj.Find(Name);
  if (D = nil) or (D is TJSONNull) then
    Exit;
  if D.JSONType = jtBoolean then
    Result := D.AsBoolean
  else if D.JSONType = jtString then
  begin
    S := LowerCase(Trim(D.AsString));
    if (S = 'true') or (S = '1') or (S = 'yes') then
      Result := True
    else if (S = 'false') or (S = '0') or (S = 'no') then
      Result := False;
  end
  else if D.JSONType in [jtNumber] then
    Result := D.AsInteger <> 0;
end;

function JsonInt(Obj: TJSONObject; const Name: string; Default: Integer): Integer;
var
  D: TJSONData;
begin
  Result := Default;
  if Obj = nil then
    Exit;
  D := Obj.Find(Name);
  if (D = nil) or (D is TJSONNull) then
    Exit;
  if D.JSONType in [jtNumber] then
    Result := D.AsInteger
  else if D.JSONType = jtString then
    Result := StrToIntDef(Trim(D.AsString), Default);
end;

function JsonObjectArg(Obj: TJSONObject; const Name: string): TJSONObject;
var
  D: TJSONData;
begin
  Result := nil;
  if Obj = nil then
    Exit;
  D := Obj.Find(Name);
  if (D <> nil) and (D is TJSONObject) then
    Result := TJSONObject(D);
end;

function NewToolErrorText(const Text: string): TJSONObject;
var
  TextObj, Structured: TJSONObject;
  Arr: TJSONArray;
begin
  Result := TJSONObject.Create;
  Arr := TJSONArray.Create;
  TextObj := TJSONObject.Create;
  TextObj.Add('type', 'text');
  TextObj.Add('text', StrToU8(Text));
  Arr.Add(TextObj);
  Result.Add('content', Arr);
  Structured := TJSONObject.Create;
  Structured.Add('ok', False);
  Structured.Add('error', 'invalid_arguments');
  Structured.Add('message', StrToU8(Text));
  Result.Add('structuredContent', Structured);
  Result.Add('isError', True);
end;

function BuildToolResult(const Text: string; Structured: TJSONData; IsErr: Boolean): TJSONObject;
var
  Arr: TJSONArray;
  TextObj: TJSONObject;
  Wrapper: TJSONObject;
begin
  Result := TJSONObject.Create;
  Arr := TJSONArray.Create;
  TextObj := TJSONObject.Create;
  TextObj.Add('type', 'text');
  TextObj.Add('text', StrToU8(Text));
  Arr.Add(TextObj);
  Result.Add('content', Arr);
  if Structured = nil then
  begin
    Wrapper := TJSONObject.Create;
    Wrapper.Add('ok', not IsErr);
    Wrapper.Add('text', StrToU8(Text));
    Result.Add('structuredContent', Wrapper);
  end
  else if Structured is TJSONObject then
    Result.Add('structuredContent', Structured)
  else
  begin
    Wrapper := TJSONObject.Create;
    Wrapper.Add('result', Structured);
    Result.Add('structuredContent', Wrapper);
  end;
  Result.Add('isError', IsErr);
end;

function MakeRpcResult(Id: TJSONData; ResultValue: TJSONData): TJSONObject;
begin
  Result := TJSONObject.Create;
  Result.Add('jsonrpc', '2.0');
  if Id <> nil then
    Result.Add('id', Id.Clone)
  else
    Result.Add('id', TJSONNull.Create);
  Result.Add('result', ResultValue);
end;

function MakeRpcError(Id: TJSONData; Code: Integer; const MessageText: string;
  Data: TJSONData = nil): TJSONObject;
var
  ErrObj: TJSONObject;
begin
  Result := TJSONObject.Create;
  Result.Add('jsonrpc', '2.0');
  if Id <> nil then
    Result.Add('id', Id.Clone)
  else
    Result.Add('id', TJSONNull.Create);
  ErrObj := TJSONObject.Create;
  ErrObj.Add('code', Code);
  ErrObj.Add('message', StrToU8(MessageText));
  if Data <> nil then
    ErrObj.Add('data', Data);
  Result.Add('error', ErrObj);
end;

{ ---------------------------------------------------------------------------
  Tool schemas
  --------------------------------------------------------------------------- }

function StrProp(const Desc: string): TJSONObject;
begin
  Result := TJSONObject.Create;
  Result.Add('type', 'string');
  Result.Add('description', StrToU8(Desc));
end;

function EnumProp(const Desc: string; const Values: array of string): TJSONObject;
var
  A: TJSONArray;
  I: Integer;
begin
  Result := StrProp(Desc);
  A := TJSONArray.Create;
  for I := 0 to High(Values) do
    A.Add(Values[I]);
  Result.Add('enum', A);
end;

function BoolProp(const Desc: string): TJSONObject;
begin
  Result := TJSONObject.Create;
  Result.Add('type', 'boolean');
  Result.Add('description', StrToU8(Desc));
end;

function IntProp(const Desc: string; MinV, MaxV: Integer): TJSONObject;
begin
  Result := TJSONObject.Create;
  Result.Add('type', 'integer');
  Result.Add('description', StrToU8(Desc));
  Result.Add('minimum', MinV);
  Result.Add('maximum', MaxV);
end;

function ArrayProp(const Desc: string): TJSONObject;
var
  Items: TJSONObject;
begin
  Result := TJSONObject.Create;
  Result.Add('type', 'array');
  Result.Add('description', StrToU8(Desc));
  Items := TJSONObject.Create;
  Items.Add('type', 'string');
  Result.Add('items', Items);
end;

function ToolDef(const Name, Desc: string; Props: TJSONObject;
  const RequiredNames: array of string): TJSONObject;
var
  Schema: TJSONObject;
  Req: TJSONArray;
  I: Integer;
begin
  Result := TJSONObject.Create;
  Result.Add('name', Name);
  Result.Add('description', StrToU8(Desc));
  Schema := TJSONObject.Create;
  Schema.Add('type', 'object');
  if Props = nil then
    Props := TJSONObject.Create;
  Schema.Add('properties', Props);
  if Length(RequiredNames) > 0 then
  begin
    Req := TJSONArray.Create;
    for I := 0 to High(RequiredNames) do
      Req.Add(RequiredNames[I]);
    Schema.Add('required', Req);
  end;
  Result.Add('inputSchema', Schema);
  Result.Add('annotations', TJSONObject.Create);
end;

procedure SetAnnotations(ToolObj: TJSONObject; ReadOnly, Destructive: Boolean);
var
  Ann: TJSONData;
begin
  Ann := ToolObj.Find('annotations');
  if (Ann = nil) or not (Ann is TJSONObject) then
    Exit;
  TJSONObject(Ann).Add('readOnlyHint', ReadOnly);
  TJSONObject(Ann).Add('destructiveHint', Destructive);
  TJSONObject(Ann).Add('openWorldHint', True);
end;

function BuildTools: TJSONArray;
var
  T: TJSONObject;
  P: TJSONObject;
begin
  Result := TJSONArray.Create;

  T := ToolDef('zstudio_status',
    '检查 Z-Studio 状态：运行数据来源/版本/条目计数（仓库、Demo、模型、知识、项目、动态、在线截图）、本机工具链（Python、C++、ModelScope、pmmake）与下载源。开始任务或排查环境时先调用。',
    TJSONObject.Create, []);
  // add optional refresh property after creation
  TJSONObject(TJSONObject(T.Find('inputSchema')).Find('properties')).Add('refresh',
    BoolProp('true 时强制联网刷新运行数据；默认 false 优先使用本机缓存，速度更快'));
  SetAnnotations(T, True, False);
  Result.Add(T);

  P := TJSONObject.Create;
  P.Add('query', StrProp('搜索关键词；留空则按 kind 列出条目。支持项目名、用途、分类词（如 TTS、YOLO、MCP、模型）'));
  P.Add('kind', EnumProp('条目类型；不填则搜索全部类型', ['demo', 'repo', 'model', 'knowledge', 'project', 'update']));
  P.Add('category', StrProp('可选分类过滤，例如 TTS、图像、搜索等，具体值可从搜索结果观察'));
  P.Add('limit', IntProp('最多返回条数，默认 15，范围 1-100', 1, 100));
  P.Add('refresh', BoolProp('true 时强制联网刷新目录后再搜索；默认 false 优先用本机缓存'));
  T := ToolDef('zstudio_search',
    '搜索 Z-Studio 目录里的开源仓库(repo)、Demo(demo)、模型(model)、知识(knowledge)、用户项目(project)、动态(update)。返回 id、标题、用途说明、分类、所属 repo_id 和链接。用户提到想体验/下载/查看的项目或 Demo 时，先用本工具确认准确 id；后续运行 Demo 时要用 kind=demo 返回的 id，运行仓库时要用 kind=repo 返回的 id。',
    P, []);
  SetAnnotations(T, True, False);
  Result.Add(T);

  T := ToolDef('zstudio_check_environment',
    '检查本机工具链：Python、git、CMake、g++/clang/MSVC、MSBuild、make/ninja、pmmake、ModelScope，以及 Python/C++/ModelScope 是否就绪。',
    TJSONObject.Create, []);
  SetAnnotations(T, True, False);
  Result.Add(T);

  T := ToolDef('zstudio_list_dependencies',
    '列出依赖库中心里可下载的依赖资产（LingoFuse 各平台包、Z-Raster FFmpeg 等）及 zpascal/GitHub/Gitee 三渠道链接，返回 id 供 zstudio_download_dependency 使用。',
    TJSONObject.Create, []);
  SetAnnotations(T, True, False);
  Result.Add(T);

  P := TJSONObject.Create;
  P.Add('target', StrProp('目标：留空或 modelscope = 准备托管 ModelScope 模型下载工具；仓库 id = 下载该仓库并创建 Python 环境与构建；已存在的本地目录 = 直接准备该目录的 Python/C++ 环境'));
  P.Add('source', EnumProp('仓库下载源优先级（仅 target 为仓库 id 时有效）', ['auto', 'github', 'gitee']));
  P.Add('force', BoolProp('true 时强制重新下载/更新；默认 false'));
  T := ToolDef('zstudio_prepare_environment',
    '准备运行环境：target 为空或 modelscope 时初始化托管 ModelScope；target 为仓库 id 时下载仓库、创建独立 Python .venv、安装依赖并尝试构建；target 为本地目录时直接准备该目录。',
    P, []);
  SetAnnotations(T, False, False);
  Result.Add(T);

  P := TJSONObject.Create;
  P.Add('repo_id', StrProp('仓库 id（来自 zstudio_search 的 kind=repo 结果）'));
  P.Add('source', EnumProp('下载源优先级；默认沿用本机设置', ['auto', 'github', 'gitee']));
  P.Add('build', BoolProp('true（默认）下载后在存在 pmmake.pms 时自动构建；false 只下载不构建'));
  P.Add('force', BoolProp('true 时强制更新已有仓库；默认 false'));
  T := ToolDef('zstudio_download_repo',
    '下载或更新指定 id 的 Z 系开源仓库到本机安装目录，默认在仓库含 pmmake.pms 时构建。只下载/构建、不自动启动 Demo；要运行请用 zstudio_run_repo 或 zstudio_run_demo。',
    P, ['repo_id']);
  SetAnnotations(T, False, False);
  Result.Add(T);

  P := TJSONObject.Create;
  P.Add('repo_id', StrProp('仓库 id（来自 zstudio_search 的 kind=repo 结果）'));
  P.Add('source', EnumProp('下载源优先级；默认沿用本机设置', ['auto', 'github', 'gitee']));
  P.Add('build', BoolProp('true（默认）必要时自动构建；false 跳过构建'));
  P.Add('force', BoolProp('true 时强制更新仓库；默认 false'));
  T := ToolDef('zstudio_run_repo',
    '一键运行某个仓库的代表 Demo：自动下载/更新仓库、准备 Python 环境、必要时下载配套模型与构建，然后启动代表 Demo。用户说“运行/体验某某项目”时优先使用；repo_id 必须来自 zstudio_search(kind=repo)。',
    P, ['repo_id']);
  SetAnnotations(T, False, False);
  Result.Add(T);

  P := TJSONObject.Create;
  P.Add('demo_id', StrProp('Demo id（来自 zstudio_search 的 kind=demo 结果）'));
  P.Add('source', EnumProp('下载源优先级；默认沿用本机设置', ['auto', 'github', 'gitee']));
  P.Add('build', BoolProp('true（默认）需要时自动构建；false 跳过构建'));
  P.Add('force', BoolProp('true 时强制更新仓库；默认 false'));
  T := ToolDef('zstudio_run_demo',
    '一键运行指定 Demo：自动检查本机可执行文件，缺仓库则下载，需要模型时下载配套模型，准备 Python 环境并构建，最后启动 Demo。用户说“运行/体验某个 Demo”时优先用它；demo_id 来自 zstudio_search(kind=demo)。',
    P, ['demo_id']);
  SetAnnotations(T, False, False);
  Result.Add(T);

  P := TJSONObject.Create;
  P.Add('model_id', StrProp('ModelScope 模型 id，格式 owner/name，例如 Qwen/Qwen2.5-0.5B-Instruct'));
  P.Add('include_pattern', StrProp('可选文件过滤，如 *.safetensors 或 *.gguf'));
  P.Add('force', BoolProp('true 时强制重下；默认 false'));
  T := ToolDef('zstudio_download_model',
    '从 ModelScope 下载指定 owner/name 模型到本机模型目录。用户明确给出模型 id 或需要单独预下载模型时使用。',
    P, ['model_id']);
  SetAnnotations(T, False, False);
  Result.Add(T);

  P := TJSONObject.Create;
  P.Add('repo_id', StrProp('仓库 id（来自 zstudio_search 的 kind=repo 结果）'));
  P.Add('source', EnumProp('仓库下载源优先级；默认沿用本机设置', ['auto', 'github', 'gitee']));
  P.Add('include_pattern', StrProp('可选模型文件过滤，如 *.safetensors'));
  P.Add('force', BoolProp('true 时强制更新；默认 false'));
  T := ToolDef('zstudio_download_bundle',
    '一键下载仓库及其网站推荐的配套模型（模型从 ModelScope 下载），适合离线部署或同时需要项目与模型资源的场景；repo_id 先用 zstudio_search 确认。',
    P, ['repo_id']);
  SetAnnotations(T, False, False);
  Result.Add(T);

  P := TJSONObject.Create;
  P.Add('dependency_id', StrProp('依赖资产 id（来自 zstudio_list_dependencies 的结果）'));
  P.Add('source', EnumProp('下载渠道优先级', ['auto', 'zpascal', 'github', 'gitee']));
  P.Add('dest', StrProp('可选保存目录；默认按类别存到 Z-Studio 依赖目录'));
  T := ToolDef('zstudio_download_dependency',
    '下载依赖库中心里的某个依赖资产（id 来自 zstudio_list_dependencies），自动按 zpascal/GitHub/Gitee 三渠道回退，可指定保存目录。',
    P, ['dependency_id']);
  SetAnnotations(T, False, False);
  Result.Add(T);

  P := TJSONObject.Create;
  P.Add('urls', ArrayProp('一个或多个直链；也可以直接传单个 URL 字符串'));
  P.Add('dest', StrProp('可选保存目录；默认 Z-Studio 自定义依赖目录'));
  P.Add('source', EnumProp('下载渠道优先级', ['auto', 'zpascal', 'github', 'gitee']));
  T := ToolDef('zstudio_download_url',
    '从一个或多个任意直链下载文件（自动展开 GitHub/Gitee Release 三源并回退），用于下载文档、模型、工具包等非目录资产。',
    P, ['urls']);
  SetAnnotations(T, False, False);
  Result.Add(T);

  P := TJSONObject.Create;
  P.Add('project_dir', StrProp('本地项目目录（必须已存在）'));
  P.Add('python_version', StrProp('可选 Python 版本，如 3.12'));
  P.Add('torch_variant', EnumProp('PyTorch 构建变体', ['auto', 'cpu', 'cu118', 'cu121', 'cu124']));
  P.Add('with_torch', BoolProp('true 时同时安装 PyTorch；默认 false'));
  T := ToolDef('zstudio_prepare_project_env',
    '为某个本地项目目录创建独立 Python .venv、写入 .zstudio/env.json 与 run-project 脚本，可选安装 PyTorch，返回环境路径与脚本位置。',
    P, ['project_dir']);
  SetAnnotations(T, False, False);
  Result.Add(T);

  P := TJSONObject.Create;
  P.Add('repo', StrProp('仓库 id 或已下载的本地仓库目录'));
  P.Add('project_name', StrProp('可选 Pascal 工程名；默认取工程目录名'));
  P.Add('project_dir', StrProp('可选工程目录；默认基于当前目录创建 PascalProject'));
  P.Add('repo_name', StrProp('可选仓库显示名；默认取仓库目录名'));
  T := ToolDef('zstudio_integrate_project',
    '用 PascalMake 把一个已下载 Z 系仓库（repo id 或本地目录）接入新建或已有 Pascal 工程，生成 .lpi/.dproj 并登记到 Z-Studio 项目列表。',
    P, ['repo']);
  SetAnnotations(T, False, False);
  Result.Add(T);

  P := TJSONObject.Create;
  P.Add('site_base', StrProp('可选站点地址，默认 https://zpascal.net'));
  T := ToolDef('zstudio_sync_data',
    '立即从网站重新下载 Z-Studio 运行数据（目录、在线截图索引、下载规则）并导入本机数据库；目录过期或刚发布新数据时使用。',
    P, []);
  SetAnnotations(T, False, False);
  Result.Add(T);

  P := TJSONObject.Create;
  P.Add('dir', StrProp('可选 Markdown 知识目录；留空使用设置里的知识目录'));
  T := ToolDef('zstudio_import_knowledge',
    '把本机 Markdown 知识目录导入 Z-Studio 知识库（默认使用设置里的知识目录）。',
    P, []);
  SetAnnotations(T, False, False);
  Result.Add(T);

  P := TJSONObject.Create;
  P.Add('pip_mirror', EnumProp('指定优先镜像；auto 表示实测后自动选择', ['auto', 'tsinghua', 'aliyun', 'tencent', 'ustc', 'huawei', 'pypi']));
  T := ToolDef('zstudio_probe_pip',
    '实测国内 PyPI 镜像速度并给出 pip 镜像优先顺序；环境准备缓慢或失败时可用来诊断镜像。',
    P, []);
  SetAnnotations(T, True, False);
  Result.Add(T);

  T := ToolDef('zstudio_open_gui',
    '启动 Z-Studio 桌面图形界面（不阻塞），让用户可以直接看到图形界面中的条目与运行结果。',
    TJSONObject.Create, []);
  SetAnnotations(T, False, False);
  Result.Add(T);
end;

{ ---------------------------------------------------------------------------
  CLI bridge: execute zstudio-cli with --out temp file and wrap JSON as MCP
  --------------------------------------------------------------------------- }

function ResolveCliExe: string;
var
  Dir, Candidate: string;
begin
  Dir := ExtractFileDir(ParamStr(0));
  Candidate := IncludeTrailingPathDelimiter(Dir) + 'zstudio-cli.exe';
  if FileExists(Candidate) then
    Exit(Candidate);
  Result := ParamStr(0);
end;

function ResolveGuiExe: string;
var
  Dir, Candidate: string;
begin
  Dir := ExtractFileDir(ParamStr(0));
  Candidate := IncludeTrailingPathDelimiter(Dir) + 'ZStudio.exe';
  if FileExists(Candidate) then
    Exit(Candidate);
  if SameText(ExtractFileName(ParamStr(0)), 'ZStudio.exe') then
    Exit(ParamStr(0));
  Result := '';
end;

procedure AppendGlobalOptions(Args: TStringList; const AddOffline: Boolean);
begin
  if Trim(GOptions.DbOverride) <> '' then
    Args.Add('--db=' + GOptions.DbOverride);
  if Trim(GOptions.SeedDbOverride) <> '' then
    Args.Add('--seed-db=' + GOptions.SeedDbOverride);
  if Trim(GOptions.DemoRootOverride) <> '' then
    Args.Add('--demo-root=' + GOptions.DemoRootOverride);
  if Trim(GOptions.InstallRootOverride) <> '' then
    Args.Add('--install-root=' + GOptions.InstallRootOverride);
  if Trim(GOptions.ModelsRootOverride) <> '' then
    Args.Add('--models-root=' + GOptions.ModelsRootOverride);
  if Trim(GOptions.KnowledgeRootOverride) <> '' then
    Args.Add('--knowledge-root=' + GOptions.KnowledgeRootOverride);
  if Trim(GOptions.PmmakeOverride) <> '' then
    Args.Add('--pmmake=' + GOptions.PmmakeOverride);
  if Trim(GOptions.ModelscopeOverride) <> '' then
    Args.Add('--modelscope=' + GOptions.ModelscopeOverride);
  if Trim(GOptions.PythonOverride) <> '' then
    Args.Add('--python=' + GOptions.PythonOverride);
  if Trim(GOptions.ToolsOverride) <> '' then
    Args.Add('--tools-dir=' + GOptions.ToolsOverride);
  if Trim(GOptions.Source) <> '' then
    Args.Add('--source=' + GOptions.Source);
  if Trim(GOptions.PipMirror) <> '' then
    Args.Add('--pip-mirror=' + GOptions.PipMirror);
  if Trim(GOptions.SiteBase) <> '' then
    Args.Add('--site-base=' + GOptions.SiteBase);
  if AddOffline then
    Args.Add('--offline');
end;

function NewTempOutFile: string;
begin
  Inc(GTempSeq);
  Result := IncludeTrailingPathDelimiter(GetTempDir) + 'zstudio_mcp_' +
    FormatDateTime('yyyymmdd_hhnnsszzz', Now) + '_' + IntToStr(GTempSeq) + '.json';
end;

function MakeSyntheticError(const Command, Code, MessageText, Detail: string;
  ExitCode: Integer): TJSONObject;
begin
  Result := TJSONObject.Create;
  Result.Add('ok', False);
  Result.Add('command', StrToU8(Command));
  Result.Add('error', StrToU8(Code));
  Result.Add('message', StrToU8(MessageText));
  if Detail <> '' then
    Result.Add('detail', StrToU8(Detail));
  Result.Add('exit_code', ExitCode);
end;

function ExecuteCliCommand(const ToolName: string; ToolArgs: TStringList;
  ForceOnline: Boolean = False): TJSONObject;
var
  OutFile, OutputText, FileText, ErrText, Text: string;
  FullArgs: TStringList;
  ExitCode, I: Integer;
  Parsed: TJSONData;
  UseOffline: Boolean;
  IsErr: Boolean;
begin
  OutFile := NewTempOutFile;
  if FileExists(OutFile) then
    SysUtils.DeleteFile(OutFile);
  FullArgs := TStringList.Create;
  try
    // After one successful online sync (runtime-cache.json exists), later tool
    // calls use the cached runtime bundle to avoid re-downloading bootstrap
    // data and keep multi-step AI workflows snappy. Explicit sync/search with
    // refresh=true always goes online.
    UseOffline := (not ForceOnline) and (not GOptions.Offline) and
      FileExists(RuntimeCacheFile) and (ToolName <> 'zstudio_sync_data');
    if GOptions.Offline then
      UseOffline := True;
    AppendGlobalOptions(FullArgs, UseOffline);
    for I := 0 to ToolArgs.Count - 1 do
      FullArgs.Add(ToolArgs[I]);
    FullArgs.Add('--out=' + OutFile);
    OutputText := RunProcessCapture(ResolveCliExe, FullArgs, '', 0, '', ExitCode);
    FileText := '';
    if FileExists(OutFile) then
    begin
      try
        FileText := ReadRawTextFile(OutFile);
      except
        FileText := '';
      end;
      SysUtils.DeleteFile(OutFile);
    end;
    if Trim(FileText) = '' then
      FileText := Trim(OutputText);
    Parsed := nil;
    if Trim(FileText) <> '' then
    begin
      try
        Parsed := GetJSON(FileText);
      except
        Parsed := nil;
      end;
    end;
    if Parsed = nil then
    begin
      ErrText := Copy(Trim(FileText + ' ' + OutputText), 1, 1200);
      if ErrText = '' then
        ErrText := '子进程没有返回 JSON 结果';
      Parsed := MakeSyntheticError(ToolName, 'mcp_child_failed',
        'Z-Studio CLI 未返回可解析的 JSON（退出码 ' + IntToStr(ExitCode) + '）', ErrText, ExitCode);
    end;
    IsErr := ExitCode <> 0;
    if Parsed is TJSONObject then
      IsErr := IsErr or (not JsonBool(TJSONObject(Parsed), 'ok', True));
    if Trim(FileText) <> '' then
      Text := FileText
    else
      Text := Parsed.AsJSON;
    Result := BuildToolResult(Text, Parsed, IsErr);
  finally
    FullArgs.Free;
    if FileExists(OutFile) then
      SysUtils.DeleteFile(OutFile);
  end;
end;

function NeedString(Args: TJSONObject; const Name: string; out Value: string): Boolean;
begin
  Value := Trim(JsonStr(Args, Name, ''));
  Result := Value <> '';
end;

function LaunchGuiProcess(out ExePath, ErrMsg: string): Boolean;
var
  R: Integer;
begin
  Result := False;
  ErrMsg := '';
  ExePath := ResolveGuiExe;
  if ExePath = '' then
  begin
    ErrMsg := '未找到 ZStudio.exe（请确认与命令行程序位于同一目录）';
    Exit;
  end;
  R := PtrInt(ShellExecute(0, 'open', PAnsiChar(ExePath), nil,
    PAnsiChar(ExtractFileDir(ExePath)), SW_SHOWNORMAL));
  if R > 32 then
    Result := True
  else
    ErrMsg := '启动 ZStudio.exe 失败（ShellExecute 返回 ' + IntToStr(R) + '）';
end;

function ExecuteTool(const ToolName: string; Args: TJSONObject): TJSONObject;
var
  A: TStringList;
  V, SiteBase: string;
  B: Boolean;
  I: Integer;
  D: TJSONData;
  Obj: TJSONObject;
  ExePath, ErrMsg: string;
begin
  A := TStringList.Create;
  try
    if ToolName = 'zstudio_status' then
    begin
      A.Add('--check');
      Exit(ExecuteCliCommand(ToolName, A, JsonBool(Args, 'refresh', False)));
    end
    else if ToolName = 'zstudio_search' then
    begin
      V := Trim(JsonStr(Args, 'query', ''));
      if V <> '' then
        A.Add('--search=' + V)
      else
      begin
        A.Add('--list');
        A.Add('--limit=' + IntToStr(Max(1, JsonInt(Args, 'limit', 15))));
      end;
      if V <> '' then
        A.Add('--limit=' + IntToStr(Max(1, Min(100, JsonInt(Args, 'limit', 15)))));
      if Trim(JsonStr(Args, 'kind', '')) <> '' then
        A.Add('--kind=' + LowerCase(Trim(JsonStr(Args, 'kind', ''))));
      if Trim(JsonStr(Args, 'category', '')) <> '' then
        A.Add('--category=' + Trim(JsonStr(Args, 'category', '')));
      Exit(ExecuteCliCommand(ToolName, A, JsonBool(Args, 'refresh', False)));
    end
    else if ToolName = 'zstudio_check_environment' then
    begin
      A.Add('--check-env');
      Exit(ExecuteCliCommand(ToolName, A));
    end
    else if ToolName = 'zstudio_list_dependencies' then
    begin
      A.Add('--deps');
      Exit(ExecuteCliCommand(ToolName, A));
    end
    else if ToolName = 'zstudio_prepare_environment' then
    begin
      A.Add('--prepare-env');
      V := Trim(JsonStr(Args, 'target', ''));
      if (V = '') or SameText(V, 'modelscope') or SameText(V, 'managed-modelscope') then
        A.Add('--target=modelscope')
      else
        A.Add('--target=' + V);
      if JsonBool(Args, 'force', False) then
        A.Add('--force');
      if Trim(JsonStr(Args, 'source', '')) <> '' then
        A.Add('--source=' + LowerCase(Trim(JsonStr(Args, 'source', ''))));
      Exit(ExecuteCliCommand(ToolName, A));
    end
    else if ToolName = 'zstudio_download_repo' then
    begin
      if not NeedString(Args, 'repo_id', V) then
        Exit(NewToolErrorText('缺少必填参数 repo_id；请先调用 zstudio_search(kind="repo") 找到准确仓库 id。'));
      A.Add('--download-repo=' + V);
      if Trim(JsonStr(Args, 'source', '')) <> '' then
        A.Add('--source=' + LowerCase(Trim(JsonStr(Args, 'source', ''))));
      if JsonBool(Args, 'force', False) then
        A.Add('--force');
      if not JsonBool(Args, 'build', True) then
        A.Add('--no-build');
      Exit(ExecuteCliCommand(ToolName, A));
    end
    else if ToolName = 'zstudio_run_repo' then
    begin
      if not NeedString(Args, 'repo_id', V) then
        Exit(NewToolErrorText('缺少必填参数 repo_id；请先调用 zstudio_search(kind="repo") 找到准确仓库 id。'));
      A.Add('--run-repo=' + V);
      if Trim(JsonStr(Args, 'source', '')) <> '' then
        A.Add('--source=' + LowerCase(Trim(JsonStr(Args, 'source', ''))));
      if JsonBool(Args, 'force', False) then
        A.Add('--force');
      if not JsonBool(Args, 'build', True) then
        A.Add('--no-build');
      Exit(ExecuteCliCommand(ToolName, A));
    end
    else if ToolName = 'zstudio_run_demo' then
    begin
      if not NeedString(Args, 'demo_id', V) then
        Exit(NewToolErrorText('缺少必填参数 demo_id；请先调用 zstudio_search(kind="demo") 找到准确 Demo id。'));
      A.Add('--run-demo=' + V);
      if Trim(JsonStr(Args, 'source', '')) <> '' then
        A.Add('--source=' + LowerCase(Trim(JsonStr(Args, 'source', ''))));
      if JsonBool(Args, 'force', False) then
        A.Add('--force');
      if not JsonBool(Args, 'build', True) then
        A.Add('--no-build');
      Exit(ExecuteCliCommand(ToolName, A));
    end
    else if ToolName = 'zstudio_download_model' then
    begin
      if not NeedString(Args, 'model_id', V) then
        Exit(NewToolErrorText('缺少必填参数 model_id（格式 owner/name）。'));
      A.Add('--download-model=' + V);
      if Trim(JsonStr(Args, 'include_pattern', '')) <> '' then
        A.Add('--include=' + Trim(JsonStr(Args, 'include_pattern', '')));
      if JsonBool(Args, 'force', False) then
        A.Add('--force');
      Exit(ExecuteCliCommand(ToolName, A));
    end
    else if ToolName = 'zstudio_download_bundle' then
    begin
      if not NeedString(Args, 'repo_id', V) then
        Exit(NewToolErrorText('缺少必填参数 repo_id；请先调用 zstudio_search(kind="repo") 找到准确仓库 id。'));
      A.Add('--download-bundle=' + V);
      if Trim(JsonStr(Args, 'source', '')) <> '' then
        A.Add('--source=' + LowerCase(Trim(JsonStr(Args, 'source', ''))));
      if Trim(JsonStr(Args, 'include_pattern', '')) <> '' then
        A.Add('--include=' + Trim(JsonStr(Args, 'include_pattern', '')));
      if JsonBool(Args, 'force', False) then
        A.Add('--force');
      Exit(ExecuteCliCommand(ToolName, A));
    end
    else if ToolName = 'zstudio_download_dependency' then
    begin
      if not NeedString(Args, 'dependency_id', V) then
        Exit(NewToolErrorText('缺少必填参数 dependency_id；请先调用 zstudio_list_dependencies 获取 id。'));
      A.Add('--download-dep=' + V);
      if Trim(JsonStr(Args, 'dest', '')) <> '' then
        A.Add('--dest=' + Trim(JsonStr(Args, 'dest', '')));
      if Trim(JsonStr(Args, 'source', '')) <> '' then
        A.Add('--source=' + LowerCase(Trim(JsonStr(Args, 'source', ''))));
      Exit(ExecuteCliCommand(ToolName, A));
    end
    else if ToolName = 'zstudio_download_url' then
    begin
      D := Args.Find('urls');
      V := '';
      if D <> nil then
      begin
        if D is TJSONArray then
        begin
          for I := 0 to TJSONArray(D).Count - 1 do
          begin
            if V <> '' then
              V := V + '|';
            V := V + TJSONArray(D).Items[I].AsString;
          end;
        end
        else if not (D is TJSONNull) then
          V := Trim(D.AsString);
      end;
      if V = '' then
        Exit(NewToolErrorText('缺少必填参数 urls（字符串或字符串数组）。'));
      A.Add('--download-url=' + V);
      if Trim(JsonStr(Args, 'dest', '')) <> '' then
        A.Add('--dest=' + Trim(JsonStr(Args, 'dest', '')));
      if Trim(JsonStr(Args, 'source', '')) <> '' then
        A.Add('--source=' + LowerCase(Trim(JsonStr(Args, 'source', ''))));
      Exit(ExecuteCliCommand(ToolName, A));
    end
    else if ToolName = 'zstudio_prepare_project_env' then
    begin
      if not NeedString(Args, 'project_dir', V) then
        Exit(NewToolErrorText('缺少必填参数 project_dir（本地已存在的项目目录）。'));
      A.Add('--project-env=' + V);
      if Trim(JsonStr(Args, 'python_version', '')) <> '' then
        A.Add('--python-version=' + Trim(JsonStr(Args, 'python_version', '')));
      if Trim(JsonStr(Args, 'torch_variant', '')) <> '' then
        A.Add('--torch-variant=' + LowerCase(Trim(JsonStr(Args, 'torch_variant', ''))));
      if JsonBool(Args, 'with_torch', False) then
        A.Add('--with-torch');
      Exit(ExecuteCliCommand(ToolName, A));
    end
    else if ToolName = 'zstudio_integrate_project' then
    begin
      if not NeedString(Args, 'repo', V) then
        Exit(NewToolErrorText('缺少必填参数 repo（仓库 id 或本地仓库目录）。'));
      A.Add('--integrate-project=' + V);
      if Trim(JsonStr(Args, 'project_name', '')) <> '' then
        A.Add('--project-name=' + Trim(JsonStr(Args, 'project_name', '')));
      if Trim(JsonStr(Args, 'project_dir', '')) <> '' then
        A.Add('--project-dir=' + Trim(JsonStr(Args, 'project_dir', '')));
      if Trim(JsonStr(Args, 'repo_name', '')) <> '' then
        A.Add('--repo-name=' + Trim(JsonStr(Args, 'repo_name', '')));
      Exit(ExecuteCliCommand(ToolName, A));
    end
    else if ToolName = 'zstudio_sync_data' then
    begin
      SiteBase := Trim(JsonStr(Args, 'site_base', ''));
      A.Add('--sync-site');
      if SiteBase <> '' then
        A.Add('--site-base=' + SiteBase);
      Exit(ExecuteCliCommand(ToolName, A));
    end
    else if ToolName = 'zstudio_import_knowledge' then
    begin
      V := Trim(JsonStr(Args, 'dir', ''));
      if V <> '' then
        A.Add('--import-kb=' + V)
      else
        A.Add('--import-kb');
      Exit(ExecuteCliCommand(ToolName, A));
    end
    else if ToolName = 'zstudio_probe_pip' then
    begin
      A.Add('--probe-pip');
      if Trim(JsonStr(Args, 'pip_mirror', '')) <> '' then
        A.Add('--pip-mirror=' + Trim(JsonStr(Args, 'pip_mirror', '')));
      Exit(ExecuteCliCommand(ToolName, A));
    end
    else if ToolName = 'zstudio_open_gui' then
    begin
      B := LaunchGuiProcess(ExePath, ErrMsg);
      Obj := TJSONObject.Create;
      Obj.Add('ok', B);
      Obj.Add('command', 'open-gui');
      Obj.Add('exe_path', StrToU8(ExePath));
      if B then
        Obj.Add('message', StrToU8('Z-Studio 桌面界面已启动'))
      else
      begin
        Obj.Add('error', 'gui_launch_failed');
        Obj.Add('message', StrToU8(ErrMsg));
      end;
      Exit(BuildToolResult(Obj.AsJSON, Obj, not B));
    end;
    Result := NewToolErrorText('未知工具：' + ToolName + '。请调用 tools/list 查看可用工具。');
  finally
    A.Free;
  end;
end;

{ ---------------------------------------------------------------------------
  MCP resources and instructions
  --------------------------------------------------------------------------- }

function McpInstructions: string;
begin
  Result :=
    'Z-Studio 是 Z 系开源项目的本地体验与部署启动器，运行数据来自 zpascal.net。' + #10 +
    '当用户想体验/运行/下载/部署 Z 系项目、模型或 Demo 时，请按以下顺序操作：' + #10 +
    '1. 先用 zstudio_search 查找准确的 repo_id 或 demo_id（想运行 Demo 用 kind="demo" 的 id；想运行项目代表 Demo 用 kind="repo" 的 id）。' + #10 +
    '2. 直接体验某个 Demo → zstudio_run_demo(demo_id)；体验某仓库代表 Demo → zstudio_run_repo(repo_id)；只下载/构建 → zstudio_download_repo(repo_id)；需要项目+配套模型 → zstudio_download_bundle(repo_id)。' + #10 +
    '3. 环境或模型下载工具缺失时，先 zstudio_check_environment，再用 zstudio_prepare_environment（target="modelscope" 或仓库 id）。' + #10 +
    '4. 下载、构建、模型拉取可能耗时较长，这是正常现象；不要对同一任务并发重复调用，失败时读取 structuredContent 中的 error/message/log_tail 后修正参数或先检查环境。' + #10 +
    '5. 完成后用中文清楚告诉用户：做了什么、产物/启动路径、下一步怎么用。不要编造未返回的结果。';
end;

function BuildGuideText: string;
begin
  Result :=
    '# Z-Studio MCP 工具使用指南' + #10 + #10 +
    '## 推荐工作流' + #10 +
    '- 搜索：`zstudio_search(query="TTS", kind="demo")` 或 `kind="repo"`，拿到 id。' + #10 +
    '- 运行 Demo：`zstudio_run_demo(demo_id="...")`（自动下载仓库、配套模型、Python 环境、构建并启动）。' + #10 +
    '- 运行仓库代表 Demo：`zstudio_run_repo(repo_id="...")`。' + #10 +
    '- 只下载/构建：`zstudio_download_repo(repo_id="...")`；项目+配套模型：`zstudio_download_bundle(repo_id="...")`。' + #10 +
    '- 环境检查：`zstudio_check_environment()`；准备 ModelScope：`zstudio_prepare_environment(target="modelscope")`。' + #10 +
    '- 依赖资产：`zstudio_list_dependencies()` → `zstudio_download_dependency(dependency_id="...")`。' + #10 +
    '- 项目环境：`zstudio_prepare_project_env(project_dir="...")`；工程接入：`zstudio_integrate_project(repo="...", project_name="...", project_dir="...")`。' + #10 +
    '- 数据同步：`zstudio_sync_data()`；状态：`zstudio_status()`；打开图形界面：`zstudio_open_gui()`。' + #10 + #10 +
    '## 约定' + #10 +
    '- 工具返回 JSON；`structuredContent` 是完整结果，`content[0].text` 是同一份 JSON 文本。' + #10 +
    '- 失败时 `isError=true`，先看 `error`、`message`、`log_tail`。' + #10 +
    '- 下载/构建/模型准备同步执行，耗时可能数分钟，属正常现象。';
end;

function BuildResourcesList: TJSONObject;
var
  A: TJSONArray;
  O: TJSONObject;

  procedure AddRes(const Uri, Name, Desc, Mime: string);
  begin
    O := TJSONObject.Create;
    O.Add('uri', Uri);
    O.Add('name', StrToU8(Name));
    O.Add('description', StrToU8(Desc));
    O.Add('mimeType', Mime);
    A.Add(O);
  end;

begin
  A := TJSONArray.Create;
  AddRes('zstudio://guide', 'Z-Studio MCP 使用指南', 'AI 操作 Z-Studio 的推荐工作流与工具约定', 'text/markdown');
  AddRes('zstudio://status', 'Z-Studio 运行状态', '运行数据计数、来源、工具链接与目录状态', 'application/json');
  AddRes('zstudio://dependencies', 'Z-Studio 依赖资产目录', '依赖库中心可下载资产与三渠道链接', 'application/json');
  Result := TJSONObject.Create;
  Result.Add('resources', A);
end;

function ReadResource(const Uri: string): TJSONObject;
var
  A: TJSONArray;
  O: TJSONObject;
  Text: string;
  A2: TStringList;
  ToolRes: TJSONObject;
  Structured: TJSONData;
  Mime: string;
begin
  Text := '';
  Mime := 'application/json';
  if Uri = 'zstudio://guide' then
  begin
    Text := BuildGuideText;
    Mime := 'text/markdown';
  end
  else if (Uri = 'zstudio://status') or (Uri = 'zstudio://dependencies') then
  begin
    A2 := TStringList.Create;
    try
      if Uri = 'zstudio://status' then
        A2.Add('--check')
      else
        A2.Add('--deps');
      ToolRes := ExecuteCliCommand('resource', A2);
      try
        Structured := ToolRes.Find('structuredContent');
        if Structured <> nil then
          Text := Structured.AsJSON;
      finally
        ToolRes.Free;
      end;
    finally
      A2.Free;
    end;
  end
  else
    Exit(nil);
  A := TJSONArray.Create;
  O := TJSONObject.Create;
  O.Add('uri', Uri);
  O.Add('mimeType', Mime);
  O.Add('text', StrToU8(Text));
  A.Add(O);
  Result := TJSONObject.Create;
  Result.Add('contents', A);
end;

{ ---------------------------------------------------------------------------
  JSON-RPC dispatcher
  --------------------------------------------------------------------------- }

function DispatchRequest(Req: TJSONObject): TJSONObject;
var
  Method, Proto, Text: string;
  Id, ParamsData, ResourceData: TJSONData;
  Params, ParamsObj, ResObj, ToolRes: TJSONObject;
  ArgsObj: TJSONObject;
  Dummy: TStringList;
  ReadRes: TJSONObject;
  Uri: string;
begin
  Result := nil;
  Id := Req.Find('id');
  Method := JsonStr(Req, 'method', '');
  ParamsData := Req.Find('params');
  Params := nil;
  if (ParamsData <> nil) and not (ParamsData is TJSONNull) then
  begin
    if ParamsData is TJSONObject then
      Params := TJSONObject(ParamsData)
    else
      Exit(MakeRpcError(Id, -32602, 'params 必须是 JSON 对象'));
  end;

  if Method = '' then
    Exit(MakeRpcError(Id, -32600, '缺少 method 字段'));

  if (Method = 'notifications/initialized') or
     (Copy(Method, 1, 13) = 'notifications/') then
  begin
    // Notifications never receive a response.
    if Id = nil then
      Exit(nil);
    Exit(MakeRpcResult(Id, TJSONObject.Create));
  end;

  if Method = 'initialize' then
  begin
    ResObj := TJSONObject.Create;
    Proto := JsonStr(Params, 'protocolVersion', MCP_PROTOCOL_LATEST);
    if (Proto <> '2025-06-18') and (Proto <> '2025-03-26') and (Proto <> '2024-11-05') then
      Proto := MCP_PROTOCOL_LATEST;
    ResObj.Add('protocolVersion', Proto);
    ParamsObj := TJSONObject.Create;
    ParamsObj.Add('tools', TJSONObject.Create);
    TJSONObject(ParamsObj.Find('tools')).Add('listChanged', False);
    ParamsObj.Add('resources', TJSONObject.Create);
    TJSONObject(ParamsObj.Find('resources')).Add('listChanged', False);
    ResObj.Add('capabilities', ParamsObj);
    ParamsObj := TJSONObject.Create;
    ParamsObj.Add('name', MCP_SERVER_NAME);
    ParamsObj.Add('title', MCP_SERVER_TITLE);
    ParamsObj.Add('version', MCP_SERVER_VERSION);
    ResObj.Add('serverInfo', ParamsObj);
    ResObj.Add('instructions', StrToU8(McpInstructions));
    Exit(MakeRpcResult(Id, ResObj));
  end
  else if Method = 'ping' then
    Exit(MakeRpcResult(Id, TJSONObject.Create))
  else if Method = 'logging/setLevel' then
    Exit(MakeRpcResult(Id, TJSONObject.Create))
  else if Method = 'tools/list' then
  begin
    ResObj := TJSONObject.Create;
    ResObj.Add('tools', BuildTools);
    Exit(MakeRpcResult(Id, ResObj));
  end
  else if Method = 'tools/call' then
  begin
    Method := Trim(JsonStr(Params, 'name', ''));
    if Method = '' then
      Exit(MakeRpcError(Id, -32602, 'tools/call 缺少工具名 name'));
    ArgsObj := JsonObjectArg(Params, 'arguments');
    if ArgsObj = nil then
      ArgsObj := TJSONObject.Create
    else
      ArgsObj := TJSONObject(ArgsObj.Clone);
    try
      ToolRes := ExecuteTool(Method, ArgsObj);
    finally
      ArgsObj.Free;
    end;
    Exit(MakeRpcResult(Id, ToolRes));
  end
  else if Method = 'resources/list' then
    Exit(MakeRpcResult(Id, BuildResourcesList))
  else if Method = 'resources/read' then
  begin
    Uri := Trim(JsonStr(Params, 'uri', ''));
    if Uri = '' then
      Exit(MakeRpcError(Id, -32602, 'resources/read 缺少 uri'));
    ReadRes := ReadResource(Uri);
    if ReadRes = nil then
      Exit(MakeRpcError(Id, -32602, '未知资源：' + Uri));
    Exit(MakeRpcResult(Id, ReadRes));
  end
  else if Method = 'resources/templates/list' then
  begin
    ResObj := TJSONObject.Create;
    ResObj.Add('resourceTemplates', TJSONArray.Create);
    Exit(MakeRpcResult(Id, ResObj));
  end
  else if Method = 'prompts/list' then
  begin
    ResObj := TJSONObject.Create;
    ResObj.Add('prompts', TJSONArray.Create);
    Exit(MakeRpcResult(Id, ResObj));
  end;

  // Unknown method: keep the id so clients can fail cleanly.
  if Id = nil then
    Result := nil
  else
    Result := MakeRpcError(Id, -32601, '未知方法：' + Method);
  if ResObj <> nil then;
  if ResourceData <> nil then;
  if Dummy <> nil then;
  if Text <> '' then;
end;

function ProcessJsonLine(const Line: RawByteString): RawByteString;
var
  Parsed: TJSONData;
  ReqObj: TJSONObject;
  Resp: TJSONObject;
  Arr: TJSONArray;
  I: Integer;
  Responses: TJSONArray;
  Item: TJSONObject;
begin
  Result := '';
  if Trim(Line) = '' then
    Exit;
  Parsed := nil;
  try
    try
      Parsed := GetJSON(Line);
    except
      on E: Exception do
      begin
        Resp := MakeRpcError(nil, -32700, 'JSON 解析失败：' + E.Message);
        try
          Result := Resp.AsJSON;
        finally
          Resp.Free;
        end;
        Exit;
      end;
    end;
    if Parsed is TJSONObject then
    begin
      ReqObj := TJSONObject(Parsed);
      if LowerCase(JsonStr(ReqObj, 'jsonrpc', '')) <> '2.0' then
      begin
        Resp := MakeRpcError(ReqObj.Find('id'), -32600, 'jsonrpc 必须为 "2.0"');
        try
          Result := Resp.AsJSON;
        finally
          Resp.Free;
        end;
        Exit;
      end;
      Resp := DispatchRequest(ReqObj);
      if Resp = nil then
        Exit('');
      try
        Result := Resp.AsJSON;
      finally
        Resp.Free;
      end;
    end
    else if Parsed is TJSONArray then
    begin
      Arr := TJSONArray(Parsed);
      Responses := TJSONArray.Create;
      try
        for I := 0 to Arr.Count - 1 do
        begin
          if not (Arr.Items[I] is TJSONObject) then
          begin
            Resp := MakeRpcError(nil, -32600, '批量请求元素必须是 JSON 对象');
            Responses.Add(Resp);
            Continue;
          end;
          Resp := DispatchRequest(TJSONObject(Arr.Items[I]));
          if Resp <> nil then
            Responses.Add(Resp);
        end;
        if Responses.Count = 0 then
          Result := ''
        else
          Result := Responses.AsJSON;
      finally
        Responses.Free;
      end;
    end
    else
    begin
      Resp := MakeRpcError(nil, -32600, '请求必须是 JSON 对象或数组');
      try
        Result := Resp.AsJSON;
      finally
        Resp.Free;
      end;
    end;
  finally
    Parsed.Free;
  end;
end;

{ ---------------------------------------------------------------------------
  stdio transport
  --------------------------------------------------------------------------- }

function ServeStdio: Integer;
var
  Line, Resp: RawByteString;
begin
  WriteErrLine('Z-Studio MCP stdio server ' + MCP_SERVER_VERSION + ' ready');
  while ReadStdInLine(Line) do
  begin
    if Trim(Line) = '' then
      Continue;
    try
      Resp := RawByteString(ProcessJsonLine(Line));
    except
      on E: Exception do
      begin
        Resp := RawByteString('{"jsonrpc":"2.0","id":null,"error":{"code":-32603,"message":"' +
          StringReplace(StringReplace(E.Message, '\', '\\', [rfReplaceAll]), '"', '\"', [rfReplaceAll]) +
          '"}}');
      end;
    end;
    if Resp <> '' then
      WriteStdOutLine(Resp);
  end;
  Result := 0;
end;

{ ---------------------------------------------------------------------------
  Streamable HTTP transport
  --------------------------------------------------------------------------- }

type
  TZMcpHttpServer = class(TFPHTTPServer)
  public
    procedure BindTo(const AHost: string; APort: Integer);
  end;

  TMcpHttpHandler = class
  private
    FToken: string;
    procedure HandleRequest(Sender: TObject; var ARequest: TFPHTTPConnectionRequest;
      var AResponse: TFPHTTPConnectionResponse);
  public
    constructor Create(const AToken: string);
  end;

procedure TZMcpHttpServer.BindTo(const AHost: string; APort: Integer);
begin
  Address := AHost;
  Port := Word(APort);
end;

constructor TMcpHttpHandler.Create(const AToken: string);
begin
  inherited Create;
  FToken := Trim(AToken);
end;

procedure TMcpHttpHandler.HandleRequest(Sender: TObject;
  var ARequest: TFPHTTPConnectionRequest; var AResponse: TFPHTTPConnectionResponse);
var
  Auth, Body, Resp, Path: string;
  Parsed: TJSONData;
  HasId: Boolean;
  Health: TJSONObject;
begin
  Path := ARequest.URL;
  if Pos('?', Path) > 0 then
    Path := Copy(Path, 1, Pos('?', Path) - 1);
  if (ARequest.Method = 'GET') and ((Path = '/healthz') or (Path = '/health')) then
  begin
    Health := TJSONObject.Create;
    try
      Health.Add('ok', True);
      Health.Add('service', 'z-studio-mcp');
      Health.Add('version', MCP_SERVER_VERSION);
      Health.Add('transport', 'http');
      Health.Add('tools', BuildTools.Count);
      AResponse.Code := 200;
      AResponse.ContentType := 'application/json; charset=utf-8';
      AResponse.Content := RawByteString(Health.AsJSON);
    finally
      Health.Free;
    end;
    Exit;
  end;
  if Path = '/' then
    Path := '/mcp';
  if Path <> '/mcp' then
  begin
    AResponse.Code := 404;
    AResponse.ContentType := 'application/json; charset=utf-8';
    AResponse.Content := '{"ok":false,"error":"not_found","message":"Use POST /mcp or GET /healthz"}';
    Exit;
  end;
  if ARequest.Method = 'OPTIONS' then
  begin
    AResponse.Code := 204;
    AResponse.Content := '';
    Exit;
  end;
  if ARequest.Method <> 'POST' then
  begin
    AResponse.Code := 405;
    AResponse.ContentType := 'application/json; charset=utf-8';
    AResponse.Content := '{"ok":false,"error":"method_not_allowed","message":"Use POST /mcp"}';
    Exit;
  end;
  if FToken <> '' then
  begin
    Auth := Trim(ARequest.Authorization);
    if not ((Auth = FToken) or SameText(Auth, 'Bearer ' + FToken)) then
    begin
      AResponse.Code := 401;
      AResponse.ContentType := 'application/json; charset=utf-8';
      AResponse.Content := '{"ok":false,"error":"unauthorized","message":"Invalid or missing bearer token"}';
      Exit;
    end;
  end;
  Body := ARequest.Content;
  if Trim(Body) = '' then
  begin
    AResponse.Code := 400;
    AResponse.ContentType := 'application/json; charset=utf-8';
    AResponse.Content := '{"jsonrpc":"2.0","id":null,"error":{"code":-32700,"message":"空请求体"}}';
    Exit;
  end;
  // Detect notifications (no id) so Streamable HTTP can answer 202 Accepted.
  HasId := False;
  Parsed := nil;
  try
    try
      Parsed := GetJSON(Body);
      if Parsed is TJSONObject then
        HasId := TJSONObject(Parsed).Find('id') <> nil;
    except
      Parsed := nil;
    end;
  finally
    Parsed.Free;
  end;
  Resp := ProcessJsonLine(RawByteString(Body));
  if (not HasId) and (Trim(Resp) = '') then
  begin
    AResponse.Code := 202;
    AResponse.ContentType := 'application/json; charset=utf-8';
    AResponse.Content := '';
    Exit;
  end;
  AResponse.Code := 200;
  AResponse.ContentType := 'application/json; charset=utf-8';
  AResponse.Content := RawByteString(Resp);
end;

function ServeHttp(const BindHost: string; Port: Integer; const AuthToken: string): Integer;
var
  Server: TZMcpHttpServer;
  Handler: TMcpHttpHandler;
  Host: string;
begin
  Host := Trim(BindHost);
  if Host = '' then
    Host := '127.0.0.1';
  if (Port <= 0) or (Port > 65535) then
    Port := 18765;
  Handler := TMcpHttpHandler.Create(AuthToken);
  Server := TZMcpHttpServer.Create(nil);
  try
    try
      Server.BindTo(Host, Port);
      Server.Threaded := False;
      Server.QueueSize := 16;
      Server.OnRequest := @Handler.HandleRequest;
      Server.Active := True;
      WriteErrLine('Z-Studio MCP HTTP server ' + MCP_SERVER_VERSION + ' listening on http://' +
        Host + ':' + IntToStr(Port) + '/mcp');
      WriteErrLine('Health check: http://' + Host + ':' + IntToStr(Port) + '/healthz');
      while Server.Active do
        Sleep(200);
      Result := 0;
    except
      on E: Exception do
      begin
        WriteErrLine('Z-Studio MCP HTTP server failed: ' + E.Message);
        Result := 1;
      end;
    end;
  finally
    try
      Server.Active := False;
    except
    end;
    Server.Free;
    Handler.Free;
  end;
end;

function RunMcpServer(const HttpTransport: Boolean; const BindHost: string; Port: Integer;
  const AuthToken: string): Integer;
begin
  if HttpTransport then
    Result := ServeHttp(BindHost, Port, AuthToken)
  else
    Result := ServeStdio;
end;

end.