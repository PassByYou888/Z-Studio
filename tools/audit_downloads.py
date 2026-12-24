#!/usr/bin/env python3
"""Audit Z ecosystem repositories for source + binary release downloads.

Usage:
  set GITHUB_TOKEN=...            (optional, strongly recommended for rate limits)
  python tools/audit_downloads.py --db data/zstudio.db --out-json ... --out-md ...

The audit checks every repository in the local Z-Studio catalog against GitHub
Releases. It records whether the latest release carries real binary assets,
whether a zpascal.net mirror / Gitee release URL can be verified, and writes a
ledger with explicit gaps. No credentials are written to the output.
"""
from __future__ import annotations

import argparse
import json
import os
import sqlite3
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from datetime import datetime
from pathlib import Path

USER_AGENT = "ZStudio-DownloadAudit/1.0"
BINARY_EXT = (
    ".exe", ".msi", ".zip", ".7z", ".rar", ".whl", ".dll", ".lib", ".so",
    ".dylib", ".nupkg", ".pkg", ".deb", ".rpm", ".appimage",
)
# Repositories blocked by GitHub/DMCA with a maintained replacement repository.
BLOCKED_REPLACEMENTS = {
    "zrasterization": "Z-Raster（自带公开 Release v1.0.0 与 FFmpeg 预编译包）",
}


def is_binary_asset(name: str) -> bool:
    low = name.lower()
    if "-sdk-" in low and low.endswith(".zip"):
        return True
    if any(tag in low for tag in ("source", "src_", "_src", "boost_")):
        return False
    if low.endswith(BINARY_EXT):
        return True
    if low.endswith((".tar.gz", ".tgz")):
        return any(tag in low for tag in ("prebuilt", "binary", "win64", "win32", "runtime", "sdk"))
    return False


def github_get(url: str, token: str):
    headers = {"User-Agent": USER_AGENT, "Accept": "application/vnd.github+json"}
    if token:
        headers["Authorization"] = f"Bearer {token}"
    req = urllib.request.Request(url, headers=headers)
    with urllib.request.urlopen(req, timeout=25) as resp:
        return resp.status, json.loads(resp.read().decode("utf-8", "replace"))


def check_url(url: str) -> dict:
    if not url:
        return {"url": "", "status": 0, "ok": False}
    headers = {"User-Agent": USER_AGENT, "Range": "bytes=0-0"}
    req = urllib.request.Request(url, headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=15) as resp:
            code = resp.status
            resp.read(1)
        return {"url": url, "status": code, "ok": 200 <= code < 300}
    except urllib.error.HTTPError as exc:
        return {"url": url, "status": exc.code, "ok": False}
    except Exception as exc:  # network errors are reported, never hidden
        return {"url": url, "status": 0, "ok": False, "error": type(exc).__name__}


def extract_slug(url: str) -> str:
    if not url:
        return ""
    path = urllib.parse.urlparse(url).path.strip("/")
    parts = [p for p in path.split("/") if p]
    if len(parts) >= 2 and "github.com" in url:
        return parts[1]
    if len(parts) >= 2 and "gitee.com" in url:
        return parts[1]
    return parts[-1] if parts else ""


def is_python_repo(language: str) -> bool:
    return "python" in (language or "").lower()


def audit_repo(row: dict, token: str, check_links: bool) -> dict:
    slug = extract_slug(row.get("url") or "")
    result = {
        "repo_id": row.get("id") or slug,
        "name": row.get("name") or slug,
        "slug": slug,
        "github_url": row.get("url") or "",
        "gitee_url": row.get("gitee_url") or "",
        "category": row.get("category") or "",
        "language": row.get("language") or "",
        "is_site_project": bool(row.get("is_site_project")),
        "tag": "",
        "release_url": "",
        "release_name": "",
        "asset_count": 0,
        "assets": [],
        "has_binary": False,
        "status": "",
        "note": "",
        "checks": [],
    }
    if not slug:
        result["status"] = "无仓库地址"
        return result
    api_url = f"https://api.github.com/repos/PassByYou888/{urllib.parse.quote(slug)}/releases?per_page=5"
    try:
        _, releases = github_get(api_url, token)
    except urllib.error.HTTPError as exc:
        body = ""
        try:
            body = exc.read().decode("utf-8", "replace")
        except Exception:
            pass
        if exc.code == 451:
            result["status"] = "平台封锁"
            replacement = BLOCKED_REPLACEMENTS.get(slug.lower(), "")
            result["note"] = "GitHub HTTP 451（DMCA 封锁）；须记录证据并走 Gitee/主站替代入口" + (
                f"；替代项目：{replacement}" if replacement else ""
            )
            return result
        result["status"] = "API错误"
        result["note"] = f"GitHub HTTP {exc.code}" + ("（限流）" if "rate limit" in body.lower() else "")
        return result
    except Exception as exc:
        result["status"] = "API错误"
        result["note"] = type(exc).__name__
        return result
    if not isinstance(releases, list) or not releases:
        if is_python_repo(result["language"]):
            result["status"] = "Python豁免"
            result["note"] = "Python 仓库不要求自有 Release；依赖由 Z-Studio 通过国内 PyPI 镜像自动安装"
            return result
        result["status"] = "无Release"
        result["note"] = "需补源码入口 + 可下载资产（demo/工具/依赖/SDK 分发包）"
        return result
    published = [x for x in releases if isinstance(x, dict) and not x.get("draft")]
    if not published:
        if is_python_repo(result["language"]):
            result["status"] = "Python豁免"
            result["note"] = "Python 仓库不要求自有 Release；依赖由 Z-Studio 通过国内 PyPI 镜像自动安装"
            return result
        result["status"] = "无Release"
        result["note"] = "仅有草稿 Release（未对外发布），需发布草稿或新建公开 Release"
        return result
    rel = published[0]
    result["tag"] = rel.get("tag_name") or ""
    result["release_url"] = rel.get("html_url") or ""
    result["release_name"] = rel.get("name") or ""
    assets = rel.get("assets") or []
    result["assets"] = [
        {
            "name": a.get("name") or "",
            "size": a.get("size") or 0,
            "github_url": a.get("browser_download_url") or "",
        }
        for a in assets
    ]
    result["asset_count"] = len(result["assets"])
    result["has_binary"] = any(is_binary_asset(a["name"]) for a in result["assets"])
    if is_python_repo(result["language"]):
        result["status"] = "Python豁免"
        result["note"] = (
            f"已有附带资产（{result['asset_count']} 个）保留；Python 依赖仍由 Z-Studio 国内 PyPI 镜像管理"
            if result["assets"]
            else "Python 仓库不要求自有 Release 资产；依赖由 Z-Studio 通过国内 PyPI 镜像自动安装"
        )
        return result
    if not result["has_binary"]:
        result["status"] = "仅源码"
        if result["assets"]:
            result["note"] = "Release 仅含源码/文档附件，无 demo/工具/依赖/SDK 分发包；需补可下载资产"
        else:
            result["note"] = "有 Release 但无可下载附件；源码可下，demo/工具/SDK 分发包待补"
        return result
    result["status"] = "有二进制"
    if any("-sdk-" in a["name"].lower() and a["name"].lower().endswith(".zip") for a in result["assets"]):
        result["note"] = "SDK 分发包（含源码/示例/构建文件/预编译依赖）"
    if check_links:
        for asset in result["assets"]:
            name = asset["name"]
            qname = urllib.parse.quote(name)
            site_url = f"https://zpascal.net/download/{qname}"
            gitee_url = f"https://gitee.com/passbyyou888/{urllib.parse.quote(slug)}/releases/download/{urllib.parse.quote(result['tag'])}/{qname}"
            gd = check_url(asset["github_url"])
            sd = check_url(site_url)
            gt = check_url(gitee_url)
            result["checks"].append(
                {
                    "asset": name,
                    "github": gd,
                    "zpascal": sd,
                    "gitee": gt,
                }
            )
        site_ok = any(c["zpascal"]["ok"] for c in result["checks"])
        gitee_ok = any(c["gitee"]["ok"] for c in result["checks"])
        if not (site_ok and gitee_ok):
            result["note"] = (
                ("站内镜像缺" if not site_ok else "")
                + ("；" if (not site_ok and not gitee_ok) else "")
                + ("Gitee直链待核验" if not gitee_ok else "")
            )
    else:
        result["note"] = "已列 GitHub 资产；站内/Gitee 直链按三渠道门禁补验"
    return result


def load_rows(db_path: str):
    con = sqlite3.connect(db_path)
    con.row_factory = sqlite3.Row
    site_projects = {r["repo_id"] for r in con.execute("select repo_id from site_projects where repo_id != ''")}
    site_slugs = set()
    for r in con.execute("select repo_url from site_projects"):
        site_slugs.add(extract_slug(r["repo_url"] or "").lower())
    rows = []
    for r in con.execute("select * from repos order by featured desc, name collate nocase"):
        d = dict(r)
        url = (d.get("url") or "").rstrip("/")
        # Profile/owner URL is not a software repository; Z-Studio is added below.
        if url.lower().endswith("/passbyyou888") and (d.get("name") or "") == "PassByYou888":
            continue
        d["is_site_project"] = (d.get("id") in site_projects) or (extract_slug(url).lower() in site_slugs)
        rows.append(d)
    # include site projects whose repo is not in repos table (or use owner URL placeholder)
    known = {extract_slug(r.get("url") or "").lower() for r in rows}
    known.update((r.get("id") or "").lower() for r in rows)
    for p in con.execute("select * from site_projects order by id"):
        slug = extract_slug(p["repo_url"] or "")
        if p["id"] == "zstudio-desktop":
            if "z-studio" not in known:
                rows.append(
                    {
                        "id": "Z-Studio",
                        "name": "Z-Studio",
                        "url": "https://github.com/PassByYou888/Z-Studio",
                        "gitee_url": "https://gitee.com/passbyyou888/Z-Studio",
                        "category": p["category"] or "桌面工具",
                        "language": "Pascal",
                        "is_site_project": True,
                    }
                )
                known.add("z-studio")
            continue
        if slug.lower() and slug.lower() not in known:
            rows.append(
                {
                    "id": p["repo_id"] or p["id"],
                    "name": p["title"],
                    "url": p["repo_url"] or "",
                    "gitee_url": "",
                    "category": p["category"] or "",
                    "language": p["language"] or "",
                    "is_site_project": True,
                }
            )
    con.close()
    return rows


def to_markdown(results: list, generated_at: str) -> str:
    site = [r for r in results if r["is_site_project"]]
    libs = [r for r in results if not r["is_site_project"]]
    total = len(results)
    has_bin = sum(1 for r in results if r["status"] == "有二进制")
    source_only = sum(1 for r in results if r["status"] == "仅源码")
    no_release = sum(1 for r in results if r["status"] == "无Release")
    python_exempt = sum(1 for r in results if r["status"] == "Python豁免")
    blocked = sum(1 for r in results if r["status"] == "平台封锁")
    errors = sum(1 for r in results if r["status"] == "API错误")
    lines = []
    lines.append("# Z 系软件 Release 与下载渠道台账")
    lines.append("")
    lines.append(f"> 生成时间：{generated_at}；口径：所有非 Python 仓库必须有自己的 Release 并可下载 demo/工具/依赖/SDK 分发包（二进制/SDK 一律三渠道：zpascal.net / GitHub Releases / Gitee Releases）；Python 仓库豁免，依赖由 Z-Studio 通过国内 PyPI 镜像自动配置安装。")
    lines.append("> 本页由 `Z-Studio/tools/audit_downloads.py` 依据数据库目录与 GitHub API 自动盘点，缺口须在后续迭代补齐；未核验项不得写成已上线。")
    lines.append("")
    lines.append("## 一、总览")
    lines.append("")
    lines.append(f"- 收录仓库/项目：{total} 个（站点主推项目 {len(site)} 个，能力库/其他 {len(libs)} 个）")
    lines.append(f"- 具备可下载 Release 资产（二进制或 SDK 分发包）：{has_bin} 个")
    lines.append(f"- 仅源码 Release（缺可下载资产）：{source_only} 个")
    lines.append(f"- 尚无 Release（非 Python 缺口）：{no_release} 个")
    lines.append(f"- Python 仓库豁免：{python_exempt} 个")
    lines.append(f"- 平台封锁（DMCA 451，需替代入口）：{blocked} 个")
    lines.append(f"- API/网络错误待重查：{errors} 个")
    lines.append("")
    lines.append("## 二、站点主推项目逐项台账")
    lines.append("")
    for r in site:
        assets = ", ".join(a["name"] for a in r["assets"]) or "—"
        note = (r["note"] or "").replace("\n", " ")
        lines.append(f"- **{r['name']}** — Tag：{r['tag'] or '—'} · Release：{r['release_url'] or '—'}")
        lines.append(f"  - 二进制资产：{assets}")
        lines.append(f"  - 状态/缺口：{r['status']}{('：' + note) if note else ''}")
    lines.append("")
    lines.append("## 三、其他仓库/能力库台账")
    lines.append("")
    for r in libs:
        assets = ", ".join(a["name"] for a in r["assets"]) or "—"
        note = (r["note"] or "").replace("\n", " ")
        lines.append(f"- **{r['name']}** — Tag：{r['tag'] or '—'}；二进制：{assets}；状态：{r['status']}{('：' + note) if note else ''}")
    lines.append("")
    lines.append("## 四、整改口径")
    lines.append("")
    lines.append("1. **有二进制/有 SDK 分发包**：补齐 zpascal.net `/download/` 同文件镜像与 Gitee Release 直链，三处同字节数同 SHA-256；在 Z-Studio `Z_DOWNLOAD_PACKAGES` 登记后才可展示客户端胶囊。")
    lines.append("2. **仅源码**：该 Release 记缺口，必须上传 demo/工具/依赖/SDK 分发包（没有现成可执行物时由 `tools/publish_release_bundles.py` 生成 `<slug>-sdk-<tag>.zip`）。")
    lines.append("3. **无 Release（非 Python）**：必须新建 Release 并上传可下载资产；禁止只停留在仓库首页源码 ZIP。Python 仓库记“Python豁免”，依赖由 Z-Studio 国内 PyPI 镜像自动安装。")
    lines.append("4. **平台封锁/API 错误**：DMCA 451 等平台封锁须记录证据并使用 Gitee/主站或替代仓库（如 `Z-Raster`）入口；限流/网络错误换窗口重跑，不凭猜测填状态。")
    lines.append("")
    return "\n".join(lines)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--db", default="data/zstudio.db")
    ap.add_argument("--out-json", default="")
    ap.add_argument("--out-md", default="")
    ap.add_argument("--check-urls", action="store_true")
    ap.add_argument("--only-site-projects", action="store_true")
    args = ap.parse_args()
    token = os.environ.get("GITHUB_TOKEN", "").strip()
    rows = load_rows(args.db)
    if args.only_site_projects:
        rows = [r for r in rows if r.get("is_site_project")]
    results = []
    for i, row in enumerate(rows, 1):
        r = audit_repo(row, token, args.check_urls)
        results.append(r)
        print(f"[{i}/{len(rows)}] {r['name']}: {r['status']} {r['tag']}", flush=True)
        time.sleep(0.08)
    payload = {
        "generated_at": datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
        "db": Path(args.db).name,
        "total": len(results),
        "with_binary": sum(1 for r in results if r["status"] == "有二进制"),
        "source_only": sum(1 for r in results if r["status"] == "仅源码"),
        "no_release": sum(1 for r in results if r["status"] == "无Release"),
        "python_exempt": sum(1 for r in results if r["status"] == "Python豁免"),
        "blocked": sum(1 for r in results if r["status"] == "平台封锁"),
        "api_errors": sum(1 for r in results if r["status"] == "API错误"),
        "repos": results,
    }
    md = to_markdown(results, payload["generated_at"])
    if args.out_json:
        Path(args.out_json).parent.mkdir(parents=True, exist_ok=True)
        Path(args.out_json).write_text(json.dumps(payload, ensure_ascii=False, indent=2), encoding="utf-8")
    if args.out_md:
        Path(args.out_md).parent.mkdir(parents=True, exist_ok=True)
        Path(args.out_md).write_text(md, encoding="utf-8")
    print(json.dumps({k: payload[k] for k in ("total", "with_binary", "source_only", "no_release", "python_exempt", "blocked", "api_errors")}, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())