#!/usr/bin/env python3
"""Fetch public Z-Studio site project and update feeds into seed JSON files.

Usage:
  python tools/sync_site.py --base https://zpascal.net --out-dir data/seed

The script reads only public site APIs (projects.json, updates.json and data meta)
and writes site_projects.json, site_updates.json and site_meta.json. Those seed
files are then compiled into data/zstudio.db by tools/build_db.py.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import re
import sys
import urllib.error
import urllib.request
from datetime import datetime, timezone, timedelta
from pathlib import Path

CST = timezone(timedelta(hours=8))


def fetch_json(url: str, timeout: int) -> dict:
    req = urllib.request.Request(
        url,
        headers={
            "User-Agent": "Z-Studio-Sync/2.2 (+https://zpascal.net)",
            "Accept": "application/json",
        },
    )
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        raw = resp.read()
    data = json.loads(raw.decode("utf-8"))
    if not isinstance(data, dict):
        raise ValueError(f"unexpected JSON type from {url}")
    return data


def clean_text(value, limit: int = 0) -> str:
    if value is None:
        return ""
    text = re.sub(r"\s+", " ", str(value)).strip()
    machine_pattern = r"\b(?:" + "|".join([
        "AI" + r"BASE\d*",
        "HP" + "C888",
        "LA" + r"VM(?:-[A-Za-z0-9]+)?",
        "WIN" + "11BUSINESS",
    ]) + r")\b"
    text = re.sub(machine_pattern, "本机", text)
    if limit > 0 and len(text) > limit:
        text = text[:limit]
    return text


def absolute_url(base: str, link: str) -> str:
    link = clean_text(link)
    if not link:
        return ""
    if link.startswith("http://") or link.startswith("https://"):
        return link
    return base.rstrip("/") + "/" + link.lstrip("/")


def slug_from_item(item: dict) -> str:
    detail = clean_text(item.get("detailPath"))
    if detail:
        name = detail.rstrip("/").split("/")[-1]
        if name.endswith(".html"):
            name = name[:-5]
        if name:
            return name
    raw = clean_text(item.get("product")) or clean_text(item.get("id")) or "project"
    slug = re.sub(r"[^a-z0-9]+", "-", raw.lower()).strip("-")
    return slug or "project"


def normalize_project(item: dict, base: str) -> dict:
    slug = slug_from_item(item)
    gh = item.get("github") if isinstance(item.get("github"), dict) else {}
    release = gh.get("latestRelease") if isinstance(gh.get("latestRelease"), dict) else {}
    product = clean_text(item.get("product")) or clean_text(item.get("id"))
    title = clean_text(item.get("title")) or product
    category = clean_text(item.get("category"))
    description = clean_text(gh.get("description"))
    summary = description or title
    repo_label = clean_text(item.get("repoLabel"))
    repo_url = clean_text(item.get("repo")) or clean_text(gh.get("htmlUrl"))
    page_url = absolute_url(base, item.get("detailPath") or "")
    topics = gh.get("topics") if isinstance(gh.get("topics"), list) else []
    topics_text = " ".join(clean_text(t) for t in topics if clean_text(t))
    language = clean_text(gh.get("language"))
    license_name = clean_text(gh.get("license"))
    status = clean_text(item.get("status")) or "active"
    raw_id = clean_text(item.get("id"))
    repo_id = raw_id.split("/", 1)[1] if raw_id.startswith("PassByYou888/") else ""
    stars = int(gh.get("stars") or 0)
    forks = int(gh.get("forks") or 0)
    open_issues = int(gh.get("openIssues") or 0)
    pushed_days = item.get("pushedDaysAgo")
    try:
        pushed_days = int(pushed_days) if pushed_days is not None else -1
    except (TypeError, ValueError):
        pushed_days = -1
    search_text = " ".join(
        part for part in [
            product, title, category, summary, description, language, license_name,
            topics_text, repo_label, repo_id, "站点 项目 看板 GitHub Stars Release",
        ] if part
    )
    return {
        "id": slug,
        "slug": slug,
        "product": product,
        "title": title,
        "category": category,
        "summary": summary,
        "repo_url": repo_url,
        "repo_label": repo_label,
        "page_url": page_url,
        "status": status,
        "archived": 1 if (item.get("archived") or gh.get("archived")) else 0,
        "github_source": clean_text(item.get("githubSource") or gh.get("source")),
        "stars": stars,
        "forks": forks,
        "open_issues": open_issues,
        "pushed_at": clean_text(gh.get("pushedAt")),
        "pushed_days_ago": pushed_days,
        "updated_at": clean_text(gh.get("updatedAt")),
        "created_at": clean_text(gh.get("createdAt")),
        "language": language,
        "license": license_name,
        "topics": topics_text,
        "latest_release": clean_text(release.get("tag") or release.get("name")),
        "latest_release_name": clean_text(release.get("name")),
        "latest_release_at": clean_text(release.get("publishedAt")),
        "latest_release_url": clean_text(release.get("url")),
        "repo_id": repo_id,
        "keywords": " ".join(p for p in [product, category, language, topics_text] if p),
        "search_text": search_text,
    }


def normalize_update(item: dict, base: str) -> dict:
    date = clean_text(item.get("date"))
    title = clean_text(item.get("title")) or "更新动态"
    summary = clean_text(item.get("summary"))
    tag = clean_text(item.get("tag")) or "动态"
    link = absolute_url(base, item.get("link") or "")
    source = clean_text(item.get("source")) or "site"
    digest = hashlib.md5(f"{date}|{title}".encode("utf-8")).hexdigest()[:12]
    search_text = " ".join(p for p in [date, tag, title, summary, source, "更新 动态 站点"] if p)
    return {
        "id": "upd-" + digest,
        "date": date,
        "tag": tag,
        "title": title,
        "summary": summary,
        "link": link,
        "source": source,
        "search_text": search_text,
    }


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--base", default="https://zpascal.net")
    ap.add_argument("--out-dir", default="data/seed")
    ap.add_argument("--timeout", type=int, default=25)
    args = ap.parse_args()
    base = args.base.rstrip("/")
    out_dir = Path(args.out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)

    projects_doc = fetch_json(base + "/api/site/projects.json", args.timeout)
    updates_doc = fetch_json(base + "/api/site/updates.json", args.timeout)
    try:
        data_doc = fetch_json(base + "/api/site/data", args.timeout)
    except Exception:
        data_doc = {}

    projects_in = projects_doc.get("items") or []
    updates_in = updates_doc.get("items") or []
    projects = [normalize_project(x, base) for x in projects_in if isinstance(x, dict)]
    updates = [normalize_update(x, base) for x in updates_in if isinstance(x, dict)]

    projects.sort(key=lambda x: (x["category"], x["product"]))
    updates.sort(key=lambda x: (x["date"], x["id"]), reverse=True)

    for name, rows in (("site_projects.json", projects), ("site_updates.json", updates)):
        (out_dir / name).write_text(json.dumps(rows, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    counts = projects_doc.get("counts") if isinstance(projects_doc.get("counts"), dict) else {}
    upd_counts = updates_doc.get("counts") if isinstance(updates_doc.get("counts"), dict) else {}
    now = datetime.now(CST).strftime("%Y-%m-%dT%H:%M:%S+08:00")
    meta = {
        "base_url": base,
        "synced_at": now,
        "projects_generated_at": clean_text(projects_doc.get("generatedAt")),
        "updates_generated_at": clean_text(updates_doc.get("generatedAt")),
        "projects_count": len(projects),
        "updates_count": len(updates),
        "project_counts": counts,
        "update_counts": upd_counts,
        "site_meta": {
            "generatedAt": clean_text((data_doc.get("meta") or {}).get("generatedAt") if isinstance(data_doc.get("meta"), dict) else ""),
            "counts": (data_doc.get("meta") or {}).get("counts") if isinstance(data_doc.get("meta"), dict) else {},
            "updatesCounts": (data_doc.get("meta") or {}).get("updatesCounts") if isinstance(data_doc.get("meta"), dict) else {},
        },
    }
    (out_dir / "site_meta.json").write_text(json.dumps(meta, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    print(f"site_projects={len(projects)} site_updates={len(updates)} base={base}")
    print(f"wrote {out_dir / 'site_projects.json'}")
    print(f"wrote {out_dir / 'site_updates.json'}")
    print(f"wrote {out_dir / 'site_meta.json'}")
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except (urllib.error.URLError, TimeoutError, ValueError) as exc:
        print(f"sync_site failed: {exc}", file=sys.stderr)
        raise SystemExit(1)