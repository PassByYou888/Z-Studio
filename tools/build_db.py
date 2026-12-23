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
from pathlib import Path

SCHEMA_VERSION = "2"
APP_VERSION = "2.0.0"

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
  PRIMARY KEY (kind, entity_id)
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
"""


def load(seed_dir: Path, name: str) -> list:
    p = seed_dir / name
    if not p.exists():
        raise SystemExit(f"missing seed file: {p}")
    return json.loads(p.read_text(encoding="utf-8"))


def insert_dict(conn: sqlite3.Connection, table: str, rows: list, columns: list[str]) -> None:
    placeholders = ",".join("?" for _ in columns)
    sql = f"INSERT INTO {table} ({','.join(columns)}) VALUES ({placeholders})"
    conn.executemany(sql, [[r.get(c) for c in columns] for r in rows])


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--seed-dir", required=True)
    ap.add_argument("--out", required=True)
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

        # Unified search index. For knowledge, entity_id is the slug.
        for r in repos:
            subtitle = r.get("summary", "")
            conn.execute(
                "INSERT INTO search_index(kind,entity_id,title,subtitle,category,repo_id,image,featured,search_text) VALUES(?,?,?,?,?,?,?,?,?)",
                ("repo", r["id"], r["name"], subtitle, r.get("category", ""), r["id"], "",
                 int(r.get("featured", 0)), r.get("search_text", "")),
            )
        for d in demos:
            repo_name = d.get("repo_id", "")
            conn.execute(
                "INSERT INTO search_index(kind,entity_id,title,subtitle,category,repo_id,image,featured,search_text) VALUES(?,?,?,?,?,?,?,?,?)",
                ("demo", d["id"], d["name"], f"{repo_name} · {d.get('exe_name','')}", d.get("category", ""),
                 repo_name, d.get("image", ""), int(d.get("featured", 0)), d.get("search_text", "")),
            )
        for m in models:
            conn.execute(
                "INSERT INTO search_index(kind,entity_id,title,subtitle,category,repo_id,image,featured,search_text) VALUES(?,?,?,?,?,?,?,?,?)",
                ("model", m["id"], m["id"], f"{m.get('task','')} · {m.get('visibility','')} · {m.get('license','')}",
                 m.get("task", ""), m.get("project_id", ""), "", 0, m.get("search_text", "")),
            )
        for k in knowledge:
            conn.execute(
                "INSERT INTO search_index(kind,entity_id,title,subtitle,category,repo_id,image,featured,search_text) VALUES(?,?,?,?,?,?,?,?,?)",
                ("knowledge", k["slug"], k["title"], k.get("summary", ""), k.get("category", ""),
                 "", "", int(k.get("featured", 0)), k.get("search_text", "")),
            )

        meta = {
            "schema_version": SCHEMA_VERSION,
            "app_version": APP_VERSION,
            "title": "Z-Studio",
            "site_url": "https://zpascal.net",
            "updated_at": "2026-12-23",
            "repo_count": str(len(repos)),
            "demo_count": str(len(demos)),
            "model_count": str(len(models)),
            "knowledge_count": str(len(knowledge)),
        }
        conn.executemany("INSERT INTO meta(key,value) VALUES(?,?)", list(meta.items()))
        conn.commit()
        conn.execute("VACUUM")
    finally:
        conn.close()

    size = out.stat().st_size
    print(f"built {out} ({size:,} bytes)")
    print(f"repos={len(repos)} demos={len(demos)} models={len(models)} knowledge={len(knowledge)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())