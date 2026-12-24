#!/usr/bin/env python3
"""Compile data/seed/*.json into the shipped SQLite catalog database.

Usage:
  python tools/build_db.py --seed-dir data/seed --out data/zstudio.db

The output DB is a public seed database: it contains catalog rows and empty
local_state / jobs tables. Runtime writes go to a per-user copy of this DB.
"""

from __future__ import annotations

import argparse
import json
import sqlite3
import subprocess
import sys
from pathlib import Path

SCHEMA_VERSION = "5"
APP_VERSION = "2.10.0"

DDL = """
PRAGMA foreign_keys = ON;

CREATE TABLE meta (
  key TEXT PRIMARY KEY,
  value TEXT NOT NULL
);

CREATE TABLE repos (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  owner TEXT NOT NULL DEFAULT 'PassByYou888',
  url TEXT NOT NULL,
  gitee_url TEXT DEFAULT '',
  category TEXT DEFAULT '',
  language TEXT DEFAULT '',
  summary TEXT DEFAULT '',
  license TEXT DEFAULT '',
  size_mb REAL DEFAULT 0,
  updated_at TEXT DEFAULT '',
  has_code INTEGER DEFAULT 1,
  code_lines INTEGER DEFAULT 0,
  code_files INTEGER DEFAULT 0,
  archived INTEGER DEFAULT 0,
  featured INTEGER DEFAULT 0,
  primary_demo_id TEXT DEFAULT '',
  build_hint TEXT DEFAULT '',
  keywords TEXT DEFAULT '',
  search_text TEXT DEFAULT ''
);

CREATE TABLE demos (
  id TEXT PRIMARY KEY,
  repo_id TEXT NOT NULL DEFAULT '',
  name TEXT NOT NULL,
  product TEXT DEFAULT '',
  category TEXT DEFAULT '',
  summary TEXT DEFAULT '',
  problem TEXT DEFAULT '',
  scenarios TEXT DEFAULT '',
  input_output TEXT DEFAULT '',
  dependencies TEXT DEFAULT '',
  requires_local_service INTEGER DEFAULT 0,
  exe_name TEXT DEFAULT '',
  exe_rel TEXT DEFAULT '',
  local_dir_hint TEXT DEFAULT '',
  image TEXT DEFAULT '',
  keywords TEXT DEFAULT '',
  status TEXT DEFAULT '',
  click_path TEXT DEFAULT '',
  build_hint TEXT DEFAULT '',
  featured INTEGER DEFAULT 0,
  updated_at TEXT DEFAULT '',
  search_text TEXT DEFAULT ''
);

CREATE TABLE models (
  id TEXT PRIMARY KEY,
  owner TEXT NOT NULL,
  name TEXT NOT NULL,
  url TEXT NOT NULL,
  visibility TEXT DEFAULT 'public',
  task TEXT DEFAULT '',
  project_id TEXT DEFAULT '',
  downloads INTEGER DEFAULT 0,
  likes INTEGER DEFAULT 0,
  license TEXT DEFAULT '',
  summary TEXT DEFAULT '',
  keywords TEXT DEFAULT '',
  updated_at TEXT DEFAULT '',
  search_text TEXT DEFAULT ''
);

CREATE TABLE knowledge (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  slug TEXT UNIQUE NOT NULL,
  title TEXT NOT NULL,
  kind TEXT DEFAULT 'guide',
  category TEXT DEFAULT '',
  source TEXT DEFAULT '',
  summary TEXT DEFAULT '',
  body TEXT DEFAULT '',
  keywords TEXT DEFAULT '',
  featured INTEGER DEFAULT 0,
  updated_at TEXT DEFAULT '',
  search_text TEXT DEFAULT ''
);

CREATE TABLE local_state (
  entity_type TEXT NOT NULL,
  entity_id TEXT NOT NULL,
  status TEXT DEFAULT '',
  local_path TEXT DEFAULT '',
  detail TEXT DEFAULT '',
  updated_at TEXT DEFAULT '',
  PRIMARY KEY (entity_type, entity_id)
);

CREATE TABLE jobs (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  kind TEXT NOT NULL,
  entity_id TEXT NOT NULL DEFAULT '',
  status TEXT NOT NULL,
  message TEXT DEFAULT '',
  log TEXT DEFAULT '',
  created_at TEXT DEFAULT '',
  finished_at TEXT DEFAULT ''
);

CREATE TABLE search_index (
  kind TEXT NOT NULL,
  entity_id TEXT NOT NULL,
  title TEXT NOT NULL,
  subtitle TEXT DEFAULT '',
  category TEXT DEFAULT '',
  repo_id TEXT DEFAULT '',
  image TEXT DEFAULT '',
  featured INTEGER DEFAULT 0,
  search_text TEXT DEFAULT '',
  url TEXT DEFAULT '',
  PRIMARY KEY (kind, entity_id)
);

CREATE TABLE site_projects (
  id TEXT PRIMARY KEY,
  slug TEXT DEFAULT '',
  product TEXT DEFAULT '',
  title TEXT NOT NULL,
  category TEXT DEFAULT '',
  summary TEXT DEFAULT '',
  repo_url TEXT DEFAULT '',
  repo_label TEXT DEFAULT '',
  page_url TEXT DEFAULT '',
  status TEXT DEFAULT '',
  archived INTEGER DEFAULT 0,
  github_source TEXT DEFAULT '',
  stars INTEGER DEFAULT 0,
  forks INTEGER DEFAULT 0,
  open_issues INTEGER DEFAULT 0,
  pushed_at TEXT DEFAULT '',
  pushed_days_ago INTEGER DEFAULT -1,
  updated_at TEXT DEFAULT '',
  created_at TEXT DEFAULT '',
  language TEXT DEFAULT '',
  license TEXT DEFAULT '',
  topics TEXT DEFAULT '',
  latest_release TEXT DEFAULT '',
  latest_release_name TEXT DEFAULT '',
  latest_release_at TEXT DEFAULT '',
  latest_release_url TEXT DEFAULT '',
  repo_id TEXT DEFAULT '',
  keywords TEXT DEFAULT '',
  search_text TEXT DEFAULT ''
);

CREATE TABLE site_updates (
  id TEXT PRIMARY KEY,
  date TEXT DEFAULT '',
  tag TEXT DEFAULT '',
  title TEXT NOT NULL,
  summary TEXT DEFAULT '',
  link TEXT DEFAULT '',
  source TEXT DEFAULT '',
  search_text TEXT DEFAULT ''
);

CREATE TABLE images (
  id TEXT PRIMARY KEY,
  repo_id TEXT DEFAULT '',
  source_path TEXT DEFAULT '',
  source_url TEXT DEFAULT '',
  caption TEXT DEFAULT '',
  mime TEXT DEFAULT 'image/jpeg',
  width INTEGER DEFAULT 0,
  height INTEGER DEFAULT 0,
  bytes INTEGER DEFAULT 0,
  sha256 TEXT DEFAULT '',
  data BLOB NOT NULL
);

CREATE TABLE demo_images (
  demo_id TEXT NOT NULL,
  image_id TEXT NOT NULL,
  sort_order INTEGER DEFAULT 0,
  caption TEXT DEFAULT '',
  PRIMARY KEY (demo_id, image_id)
);

CREATE TABLE user_projects (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  project_dir TEXT NOT NULL,
  repo_id TEXT DEFAULT '',
  repo_name TEXT DEFAULT '',
  repo_dir TEXT DEFAULT '',
  pmmake_file TEXT DEFAULT '',
  unit_dir_count INTEGER DEFAULT 0,
  unit_paths TEXT DEFAULT '',
  sample_uses TEXT DEFAULT '',
  status TEXT DEFAULT '',
  note TEXT DEFAULT '',
  created_at TEXT DEFAULT '',
  updated_at TEXT DEFAULT ''
);

CREATE INDEX idx_repos_category ON repos(category);
CREATE INDEX idx_demos_repo ON demos(repo_id);
CREATE INDEX idx_demos_category ON demos(category);
CREATE INDEX idx_models_project ON models(project_id);
CREATE INDEX idx_models_task ON models(task);
CREATE INDEX idx_knowledge_category ON knowledge(category);
CREATE INDEX idx_search_kind ON search_index(kind);
CREATE INDEX idx_search_category ON search_index(category);
CREATE INDEX idx_search_featured ON search_index(featured DESC);
CREATE INDEX idx_jobs_created ON jobs(created_at DESC);
CREATE INDEX idx_site_projects_category ON site_projects(category);
CREATE INDEX idx_site_updates_date ON site_updates(date DESC);
CREATE INDEX idx_demo_images_demo ON demo_images(demo_id, sort_order);
"""


def load(seed_dir: Path, name: str) -> list:
    p = seed_dir / name
    if not p.exists():
        raise SystemExit(f"missing seed file: {p}")
    return json.loads(p.read_text(encoding="utf-8"))


def load_optional(seed_dir: Path, name: str, default):
    p = seed_dir / name
    if not p.exists():
        return default
    return json.loads(p.read_text(encoding="utf-8"))


def insert_dict(conn: sqlite3.Connection, table: str, rows: list, columns: list[str]) -> None:
    placeholders = ",".join("?" for _ in columns)
    sql = f"INSERT INTO {table} ({','.join(columns)}) VALUES ({placeholders})"
    conn.executemany(sql, [[r.get(c) for c in columns] for r in rows])


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--seed-dir", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--skip-demo-images", action="store_true",
                    help="Do not rebuild the embedded Demo preview image catalog.")
    ap.add_argument("--demo-repos-root", default=str(Path(__file__).resolve().parents[2]))
    ap.add_argument("--site-base", default="https://zpascal.net")
    ap.add_argument("--image-cache", default="")
    args = ap.parse_args()

    seed_dir = Path(args.seed_dir)
    out = Path(args.out)
    out.parent.mkdir(parents=True, exist_ok=True)
    if out.exists():
        out.unlink()

    repos = load(seed_dir, "repos.json")
    demos = load(seed_dir, "demos.json")
    models = load(seed_dir, "models.json")
    knowledge = load(seed_dir, "knowledge.json")
    site_projects = load_optional(seed_dir, "site_projects.json", [])
    site_updates = load_optional(seed_dir, "site_updates.json", [])
    site_meta = load_optional(seed_dir, "site_meta.json", {})

    conn = sqlite3.connect(out)
    try:
        conn.executescript(DDL)
        repo_cols = [
            "id", "name", "owner", "url", "gitee_url", "category", "language",
            "summary", "license", "size_mb", "updated_at", "has_code", "code_lines",
            "code_files", "archived", "featured", "primary_demo_id", "build_hint",
            "keywords", "search_text",
        ]
        insert_dict(conn, "repos", repos, repo_cols)
        demo_cols = [
            "id", "repo_id", "name", "product", "category", "summary", "problem",
            "scenarios", "input_output", "dependencies", "requires_local_service",
            "exe_name", "exe_rel", "local_dir_hint", "image", "keywords", "status",
            "click_path", "build_hint", "featured", "updated_at", "search_text",
        ]
        insert_dict(conn, "demos", demos, demo_cols)
        model_cols = [
            "id", "owner", "name", "url", "visibility", "task", "project_id",
            "downloads", "likes", "license", "summary", "keywords", "updated_at",
            "search_text",
        ]
        insert_dict(conn, "models", models, model_cols)
        knowledge_cols = [
            "slug", "title", "kind", "category", "source", "summary", "body",
            "keywords", "featured", "updated_at", "search_text",
        ]
        insert_dict(conn, "knowledge", knowledge, knowledge_cols)
        site_project_cols = [
            "id", "slug", "product", "title", "category", "summary", "repo_url",
            "repo_label", "page_url", "status", "archived", "github_source", "stars",
            "forks", "open_issues", "pushed_at", "pushed_days_ago", "updated_at",
            "created_at", "language", "license", "topics", "latest_release",
            "latest_release_name", "latest_release_at", "latest_release_url",
            "repo_id", "keywords", "search_text",
        ]
        insert_dict(conn, "site_projects", site_projects, site_project_cols)
        site_update_cols = ["id", "date", "tag", "title", "summary", "link", "source", "search_text"]
        insert_dict(conn, "site_updates", site_updates, site_update_cols)

        # Unified search index. For knowledge, entity_id is the slug.
        repo_url_by_id = {r["id"]: r.get("url", "") for r in repos}
        for r in repos:
            subtitle = r.get("summary", "")
            conn.execute(
                "INSERT INTO search_index(kind,entity_id,title,subtitle,category,repo_id,image,featured,search_text,url) VALUES(?,?,?,?,?,?,?,?,?,?)",
                ("repo", r["id"], r["name"], subtitle, r.get("category", ""), r["id"], "",
                 int(r.get("featured", 0)), r.get("search_text", ""), r.get("url", "")),
            )
        for d in demos:
            repo_name = d.get("repo_id", "")
            conn.execute(
                "INSERT INTO search_index(kind,entity_id,title,subtitle,category,repo_id,image,featured,search_text,url) VALUES(?,?,?,?,?,?,?,?,?,?)",
                ("demo", d["id"], d["name"], f"{repo_name} · {d.get('exe_name','')}", d.get("category", ""),
                 repo_name, d.get("image", ""), int(d.get("featured", 0)), d.get("search_text", ""),
                 repo_url_by_id.get(repo_name, "")),
            )
        for m in models:
            conn.execute(
                "INSERT INTO search_index(kind,entity_id,title,subtitle,category,repo_id,image,featured,search_text,url) VALUES(?,?,?,?,?,?,?,?,?,?)",
                ("model", m["id"], m["id"], f"{m.get('task','')} · {m.get('visibility','')} · {m.get('license','')}",
                 m.get("task", ""), m.get("project_id", ""), "", 0, m.get("search_text", ""), m.get("url", "")),
            )
        for k in knowledge:
            conn.execute(
                "INSERT INTO search_index(kind,entity_id,title,subtitle,category,repo_id,image,featured,search_text,url) VALUES(?,?,?,?,?,?,?,?,?,?)",
                ("knowledge", k["slug"], k["title"], k.get("summary", ""), k.get("category", ""),
                 "", "", int(k.get("featured", 0)), k.get("search_text", ""), k.get("source", "")),
            )
        for p in site_projects:
            subtitle = f"{p.get('product','')} · {p.get('title','')}"
            conn.execute(
                "INSERT INTO search_index(kind,entity_id,title,subtitle,category,repo_id,image,featured,search_text,url) VALUES(?,?,?,?,?,?,?,?,?,?)",
                ("project", p["id"], p.get("product", "") or p.get("title", ""), subtitle,
                 p.get("category", ""), p.get("repo_id", ""), "", 0, p.get("search_text", ""),
                 p.get("page_url", "") or p.get("repo_url", "")),
            )
        for u in site_updates:
            conn.execute(
                "INSERT INTO search_index(kind,entity_id,title,subtitle,category,repo_id,image,featured,search_text,url) VALUES(?,?,?,?,?,?,?,?,?,?)",
                ("update", u["id"], u.get("title", ""), f"{u.get('date','')} · {u.get('tag','')}",
                 u.get("tag", ""), "", "", 0, u.get("search_text", ""), u.get("link", "")),
            )

        meta = {
            "schema_version": SCHEMA_VERSION,
            "demo_images_version": "pending",
            "app_version": APP_VERSION,
            "title": "Z-Studio",
            "site_url": site_meta.get("base_url", "https://zpascal.net") if isinstance(site_meta, dict) else "https://zpascal.net",
            "updated_at": "2026-12-25",
            "site_synced_at": str(site_meta.get("synced_at", "")) if isinstance(site_meta, dict) else "",
            "repo_count": str(len(repos)),
            "demo_count": str(len(demos)),
            "model_count": str(len(models)),
            "knowledge_count": str(len(knowledge)),
            "project_count": str(len(site_projects)),
            "update_count": str(len(site_updates)),
        }
        conn.executemany("INSERT INTO meta(key,value) VALUES(?,?)", list(meta.items()))
        conn.commit()
        conn.execute("VACUUM")
    finally:
        conn.close()

    size = out.stat().st_size
    print(f"built {out} ({size:,} bytes)")
    print(f"repos={len(repos)} demos={len(demos)} models={len(models)} knowledge={len(knowledge)} "
          f"projects={len(site_projects)} updates={len(site_updates)}")

    if not args.skip_demo_images:
        helper = Path(__file__).resolve().with_name("build_demo_images.py")
        cmd = [
            sys.executable, str(helper),
            "--db", str(out),
            "--seed-dir", str(seed_dir),
            "--repos-root", args.demo_repos_root,
            "--site-base", args.site_base,
        ]
        if args.image_cache:
            cmd += ["--cache", args.image_cache]
        print("rebuilding embedded demo preview image catalog ...")
        result = subprocess.run(cmd)
        if result.returncode != 0:
            print("ERROR: embedded demo preview image catalog build failed", file=sys.stderr)
            return result.returncode
    return 0


if __name__ == "__main__":
    raise SystemExit(main())