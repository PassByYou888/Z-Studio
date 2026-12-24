#!/usr/bin/env python3
"""Build and publish downloadable Release bundles for non-Python Z repos.

Every non-Python repository must expose at least one downloadable asset on its
own GitHub Release (demo / tool / dependency / SDK bundle). Python-only
projects are exempt because their dependencies are installed via PyPI mirrors
managed by Z-Studio.

Usage:
  set GITHUB_TOKEN=...
  python tools/publish_release_bundles.py --audit-json data/download_audit.json \
      --out-dir <bundle-dir> --log-json data/release_publish_log.json \
      [--only PascalString] [--limit N] [--build-only] [--publish]
"""
from __future__ import annotations

import argparse
import hashlib
import io
import json
import os
import re
import shutil
import tarfile
import time
import urllib.parse
import zipfile
from datetime import datetime, timezone
from pathlib import Path

import requests

OWNER = "PassByYou888"
API = "https://api.github.com"
UPLOADS = "https://uploads.github.com"
UA = "ZStudio-ReleasePublisher/1.0"

EXCLUDE_DIRS = {
    ".git", ".svn", ".hg", "venv", ".venv", "node_modules", "__pycache__",
    ".vs", ".idea", ".zstudio", "temp", "logs", "log", "out", "source-data",
    ".github", ".pytest_cache", ".mypy_cache", ".ruff_cache", "dist",
    "third_party", "third-party", "3rdparty", "3rd_party", "external",
}
EXCLUDE_EXT = {".pyc", ".pyo", ".log"}
MAX_FILE_BYTES = 120 * 1024 * 1024

SESSION = requests.Session()
SESSION.headers.update({"User-Agent": UA, "Accept": "application/vnd.github+json"})
TOKEN = ""


def auth_headers(extra: dict | None = None) -> dict:
    headers = {}
    if TOKEN:
        headers["Authorization"] = f"Bearer {TOKEN}"
    if extra:
        headers.update(extra)
    return headers


def api_get(url: str, retries: int = 3):
    for attempt in range(retries):
        try:
            resp = SESSION.get(url, headers=auth_headers(), timeout=30)
            if resp.status_code == 403 and "rate limit" in resp.text.lower():
                raise RuntimeError("GitHub API rate limit")
            return resp
        except Exception:
            if attempt == retries - 1:
                raise
            time.sleep(2 + attempt * 2)


def find_local_repo(name: str, roots: list[Path]) -> Path | None:
    for root in roots:
        cand = root / name
        if cand.is_dir():
            return cand
    return None


def fetch_remote_repo(slug: str, work_dir: Path) -> Path | None:
    """Download the GitHub tarball for repos missing on local disks."""
    dest = work_dir / ("_remote_" + re.sub(r"[^A-Za-z0-9._-]", "_", slug))
    if dest.is_dir():
        shutil.rmtree(dest)
    dest.mkdir(parents=True, exist_ok=True)
    url = f"{API}/repos/{OWNER}/{urllib.parse.quote(slug)}/tarball"
    resp = SESSION.get(url, headers=auth_headers(), timeout=180, stream=True)
    if resp.status_code != 200:
        raise RuntimeError(f"github tarball HTTP {resp.status_code}")
    buf = io.BytesIO()
    for chunk in resp.iter_content(1024 * 1024):
        if chunk:
            buf.write(chunk)
    buf.seek(0)
    with tarfile.open(fileobj=buf, mode="r:gz") as tf:
        members = []
        for m in tf.getmembers():
            parts = Path(m.name).parts
            if len(parts) <= 1:
                continue
            m.name = str(Path(*parts[1:]))
            if m.name.startswith("/") or ".." in Path(m.name).parts:
                continue
            members.append(m)
        tf.extractall(dest, members=members)
    return dest


def iter_bundle_files(root: Path):
    for dirpath, dirnames, filenames in os.walk(root):
        dirnames[:] = sorted(d for d in dirnames if d.lower() not in EXCLUDE_DIRS)
        for fn in sorted(filenames):
            fp = Path(dirpath) / fn
            if fp.suffix.lower() in EXCLUDE_EXT:
                continue
            try:
                size = fp.stat().st_size
            except OSError:
                continue
            if size <= 0 or size > MAX_FILE_BYTES:
                continue
            yield fp, fp.relative_to(root)


def release_info_text(name: str, slug: str, tag: str, asset_name: str) -> str:
    return (
        f"Z series release bundle\n"
        f"Repository: https://github.com/{OWNER}/{slug}\n"
        f"Release tag: {tag}\n"
        f"Asset: {asset_name}\n"
        f"Generated: {datetime.now(timezone.utc).strftime('%Y-%m-%d %H:%M UTC')}\n\n"
        f"This archive packages the repository's source, demos, documentation, "
        f"build files and any prebuilt dependencies present in the repository, "
        f"so users can download and run the demo/tool/dependency bundle directly "
        f"from the release page. Python-only projects are managed separately "
        f"through PyPI mirrors in Z-Studio.\n"
    )


def build_bundle(repo: dict, local_dir: Path, out_dir: Path, tag: str) -> dict:
    slug = repo["slug"]
    safe_tag = re.sub(r"[^A-Za-z0-9._-]", "_", tag)
    asset_name = f"{slug}-sdk-{safe_tag}.zip"
    out_path = out_dir / asset_name
    out_dir.mkdir(parents=True, exist_ok=True)
    tmp_path = out_path.with_suffix(".zip.part")

    file_count = 0
    raw_bytes = 0
    with zipfile.ZipFile(tmp_path, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=1) as zf:
        info = release_info_text(repo["name"], slug, tag, asset_name)
        zf.writestr(f"{slug}/RELEASE_INFO.txt", info.encode("utf-8"))
        for fp, rel in iter_bundle_files(local_dir):
            arc = f"{slug}/{rel.as_posix()}"
            zf.write(fp, arc)
            file_count += 1
            try:
                raw_bytes += fp.stat().st_size
            except OSError:
                pass
    tmp_path.replace(out_path)

    sha = hashlib.sha256()
    with out_path.open("rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            sha.update(chunk)
    return {
        "asset_name": asset_name,
        "asset_path": str(out_path),
        "size": out_path.stat().st_size,
        "sha256": sha.hexdigest(),
        "file_count": file_count,
        "raw_bytes": raw_bytes,
    }


def pick_release(releases: list[dict], tag: str) -> dict | None:
    for rel in releases:
        if rel.get("tag_name") == tag:
            return rel
    return None


def publish_draft_release(slug: str, rel: dict, tag: str, body: str) -> dict:
    """Draft releases block creating another release with the same tag; publish it instead."""
    resp = SESSION.patch(
        f"{API}/repos/{OWNER}/{urllib.parse.quote(slug)}/releases/{int(rel['id'])}",
        headers=auth_headers({"Content-Type": "application/json"}),
        json={
            "draft": False,
            "name": f"{slug} {tag} — SDK / demo bundle",
            "body": body,
        },
        timeout=60,
    )
    resp.raise_for_status()
    return resp.json()


def create_release(slug: str, tag: str, body: str) -> dict:
    repo_resp = api_get(f"{API}/repos/{OWNER}/{urllib.parse.quote(slug)}")
    repo_resp.raise_for_status()
    repo_info = repo_resp.json()
    payload = {
        "tag_name": tag,
        "target_commitish": repo_info.get("default_branch") or "main",
        "name": f"{slug} {tag} — SDK / demo bundle",
        "body": body,
        "draft": False,
        "prerelease": False,
    }
    resp = SESSION.post(f"{API}/repos/{OWNER}/{urllib.parse.quote(slug)}/releases",
                        headers=auth_headers({"Content-Type": "application/json"}),
                        json=payload, timeout=60)
    if resp.status_code == 422:
        # Tag may already have a release; return it.
        rels = get_releases(slug)
        found = pick_release(rels, tag)
        if found:
            return {"created": False, "release": found}
    resp.raise_for_status()
    return {"created": True, "release": resp.json()}


def get_releases(slug: str) -> list[dict]:
    resp = api_get(f"{API}/repos/{OWNER}/{urllib.parse.quote(slug)}/releases?per_page=100")
    if resp.status_code == 404:
        return []
    resp.raise_for_status()
    data = resp.json()
    return data if isinstance(data, list) else []


def set_repo_archived(slug: str, archived: bool) -> bool:
    """Archived repositories reject release creation; toggle only when needed."""
    resp = SESSION.patch(
        f"{API}/repos/{OWNER}/{urllib.parse.quote(slug)}",
        headers=auth_headers({"Content-Type": "application/json"}),
        json={"archived": archived},
        timeout=60,
    )
    if resp.status_code not in (200, 204):
        raise RuntimeError(f"archive toggle HTTP {resp.status_code}: {resp.text[:160]}")
    return True


def upload_asset(slug: str, release_id: int, asset: dict, retries: int = 3) -> dict:
    name = asset["asset_name"]
    path = Path(asset["asset_path"])
    url = f"{UPLOADS}/repos/{OWNER}/{urllib.parse.quote(slug)}/releases/{release_id}/assets"
    last_err = ""
    for attempt in range(retries):
        try:
            with path.open("rb") as fh:
                resp = SESSION.post(
                    url,
                    params={"name": name},
                    headers=auth_headers({
                        "Content-Type": "application/zip",
                        "Content-Length": str(path.stat().st_size),
                    }),
                    data=fh,
                    timeout=(30, 1800),
                )
            if resp.status_code in (200, 201):
                return resp.json()
            last_err = f"HTTP {resp.status_code}: {resp.text[:200]}"
            if resp.status_code == 422 and "already_exists" in resp.text:
                raise RuntimeError("asset already exists")
        except RuntimeError:
            raise
        except Exception as exc:
            last_err = f"{type(exc).__name__}: {exc}"
        if attempt < retries - 1:
            time.sleep(5 + attempt * 10)
    raise RuntimeError(f"upload failed: {last_err}")


def release_body(repo: dict, tag: str, asset_name: str) -> str:
    slug = repo["slug"]
    return (
        f"## 下载入口 / Download bundle\n\n"
        f"- `{asset_name}` — 本仓库的 SDK / Demo / 依赖包（含源码、示例、文档、构建文件与仓库中已有的预编译依赖）。\n"
        f"- 源码仓库：https://github.com/{OWNER}/{slug}\n"
        f"- Gitee 镜像：{repo.get('gitee_url') or ''}\n"
        f"- Z-Studio：https://zpascal.net/zstudio.html\n\n"
        f"该 Release 资产为所有非 Python 仓库的必备下载入口；Python 项目由 Z-Studio 通过国内 PyPI 镜像自动安装依赖。\n"
    )


def main() -> int:
    global TOKEN
    ap = argparse.ArgumentParser()
    ap.add_argument("--audit-json", default="data/download_audit.json")
    ap.add_argument("--out-dir", required=True)
    ap.add_argument("--log-json", default="")
    ap.add_argument("--roots", default=os.environ.get("ZSTUDIO_REPO_ROOTS", ""))
    ap.add_argument("--only", default="")
    ap.add_argument("--limit", type=int, default=0)
    ap.add_argument("--build-only", action="store_true")
    ap.add_argument("--remote-only", action="store_true",
                    help="下 GitHub tarball 打包，不读 SMB 本地仓库（更快，避免携带超大预编译目录）")
    ap.add_argument("--reuse-built", action="store_true",
                    help="复用 out-dir 中已打包的 <slug>-sdk-<tag>.zip，不重复遍历仓库")
    ap.add_argument("--publish", action="store_true")
    args = ap.parse_args()

    TOKEN = os.environ.get("GITHUB_TOKEN", "").strip()
    audit = json.loads(Path(args.audit_json).read_text(encoding="utf-8"))
    roots = [Path(p) for p in args.roots.split(";") if p]
    out_dir = Path(args.out_dir)
    work_remote = out_dir / "_remote"
    work_remote.mkdir(parents=True, exist_ok=True)

    only = {s.strip().lower() for s in args.only.split(",") if s.strip()}
    targets = [
        r for r in audit.get("repos", [])
        if r.get("status") != "有二进制"
        and "python" not in (r.get("language") or "").lower()
        and r.get("slug")
    ]
    if only:
        targets = [r for r in targets if r["name"].lower() in only or r["slug"].lower() in only]
    if args.limit:
        targets = targets[: args.limit]

    log_path = Path(args.log_json) if args.log_json else out_dir / "publish_log.json"
    existing_log = []
    if log_path.exists():
        try:
            existing_log = json.loads(log_path.read_text(encoding="utf-8")).get("items", [])
        except Exception:
            existing_log = []
    log_by_name = {x.get("name"): x for x in existing_log}
    results = []
    print(f"targets={len(targets)} token_present={bool(TOKEN)} publish={args.publish}", flush=True)

    for idx, repo in enumerate(targets, 1):
        name = repo["name"]
        slug = repo["slug"]
        tag = repo.get("tag") or pick_fallback_tag(repo)
        rec = {
            "name": name, "slug": slug, "tag": tag, "status": "pending",
            "asset_name": "", "size": 0, "sha256": "", "release_url": "",
            "release_id": 0, "created_release": False, "error": "",
            "updated_at": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        }
        try:
            local_dir = None if args.remote_only else find_local_repo(name, roots[:2])
            remote_fetched = False
            safe_tag = re.sub(r"[^A-Za-z0-9._-]", "_", tag)
            asset_name = f"{slug}-sdk-{safe_tag}.zip"
            existing_zip = out_dir / asset_name
            if args.reuse_built and existing_zip.is_file() and existing_zip.stat().st_size > 4096:
                sha = hashlib.sha256()
                with existing_zip.open("rb") as f:
                    for chunk in iter(lambda: f.read(1024 * 1024), b""):
                        sha.update(chunk)
                asset = {
                    "asset_name": asset_name,
                    "asset_path": str(existing_zip),
                    "size": existing_zip.stat().st_size,
                    "sha256": sha.hexdigest(),
                    "file_count": 0,
                    "raw_bytes": 0,
                }
                print(f"[{idx}/{len(targets)}] reuse {asset_name} {asset['size']/1048576:.2f} MB", flush=True)
            else:
                if local_dir is None:
                    local_dir = fetch_remote_repo(slug, work_remote)
                    remote_fetched = True
                if local_dir is None:
                    raise RuntimeError("local repository not found")
                asset = build_bundle(repo, local_dir, out_dir, tag)
                if remote_fetched:
                    shutil.rmtree(local_dir, ignore_errors=True)
                print(f"[{idx}/{len(targets)}] built {asset['asset_name']} "
                      f"{asset['size']/1048576:.2f} MB files={asset['file_count']}", flush=True)
            rec.update(asset)
            if args.build_only:
                rec["status"] = "built"
            if args.publish:
                if not TOKEN:
                    raise RuntimeError("GITHUB_TOKEN is empty")
                repo_meta_resp = api_get(f"{API}/repos/{OWNER}/{urllib.parse.quote(slug)}")
                repo_meta_resp.raise_for_status()
                was_archived = bool(repo_meta_resp.json().get("archived"))
                rec["was_archived"] = was_archived
                if was_archived:
                    set_repo_archived(slug, False)
                try:
                    rels = get_releases(slug)
                    rel = pick_release(rels, tag)
                    body = release_body(repo, tag, asset["asset_name"])
                    if rel is None:
                        created = create_release(slug, tag, body)
                        rel = created["release"]
                        rec["created_release"] = bool(created["created"])
                    elif rel.get("draft"):
                        rel = publish_draft_release(slug, rel, tag, body)
                        rec["published_draft"] = True
                    rec["release_id"] = int(rel["id"])
                    rec["release_url"] = rel.get("html_url") or ""
                    existing_names = {a.get("name") for a in rel.get("assets", [])}
                    if asset["asset_name"] in existing_names:
                        rec["status"] = "already_exists"
                    else:
                        uploaded = upload_asset(slug, int(rel["id"]), asset)
                        rec["release_url"] = uploaded.get("browser_download_url") or rec["release_url"]
                        rec["status"] = "published"
                finally:
                    if was_archived:
                        set_repo_archived(slug, True)
                print(f"[{idx}/{len(targets)}] {rec['status']} {rec['release_url']}", flush=True)
        except Exception as exc:
            rec["status"] = "error"
            rec["error"] = f"{type(exc).__name__}: {exc}"
            print(f"[{idx}/{len(targets)}] ERROR {name}: {rec['error']}", flush=True)
        log_by_name[name] = rec
        results.append(rec)
        payload = {
            "generated_at": datetime.now(timezone.utc).isoformat(timespec="seconds"),
            "items": list(log_by_name.values()),
        }
        log_path.parent.mkdir(parents=True, exist_ok=True)
        log_path.write_text(json.dumps(payload, ensure_ascii=False, indent=2), encoding="utf-8")

    summary = {}
    for r in results:
        summary[r["status"]] = summary.get(r["status"], 0) + 1
    print(json.dumps({"total": len(results), "summary": summary}, ensure_ascii=False))
    return 0


def pick_fallback_tag(repo: dict) -> str:
    name = repo.get("name") or repo.get("slug") or ""
    for root in (Path(x) for x in (os.environ.get("ZSTUDIO_REPO_ROOTS") or "").split(os.pathsep) if x):
        p = root / name
        if (p / ".git").exists():
            try:
                import subprocess
                out = subprocess.run(
                    ["git", "-C", str(p), "tag", "--list"],
                    capture_output=True, text=True, timeout=15,
                ).stdout
                tags = [t.strip() for t in out.splitlines() if t.strip()]
                if tags:
                    return tags[-1]
            except Exception:
                pass
    return "v1.0.0"


if __name__ == "__main__":
    raise SystemExit(main())