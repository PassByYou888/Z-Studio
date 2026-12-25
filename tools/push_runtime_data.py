#!/usr/bin/env python3
"""Push the Z-Studio runtime dataset (repos / demos / models / knowledge /
demo preview images / download rules) to zpascal.net.

The website is the single source of runtime data for Z-Studio 2.11+:
  GET  /api/zstudio/bootstrap.json   (public, dynamic)
  GET  /api/zstudio/status           (public, counts)
  POST /forum/api/ops/zstudio        (X-Ops-Token; action=dataset|rules|image_batch)

This script is an operations helper run from a machine that owns the local
Z-Studio SQLite catalog and seed JSON files. It never embeds credentials:
pass --token / --token-file or set ZOPS_TOKEN (or ZOPS_SECRET pointing to the
zops secret JSON with {"token": "...", "ops_url": "..."}).
"""
import argparse
import base64
import json
import os
import sqlite3
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

DEFAULT_SITE = "https://zpascal.net"
IMAGE_PREFIX = "/assets/zstudio/demo/"
IMAGE_EXTS = {".jpg", ".jpeg", ".png", ".webp", ".gif"}


def load_json(path: Path):
    return json.loads(path.read_text(encoding="utf-8"))


def resolve_token(args):
    if args.token:
        return args.token.strip(), args.site_base.rstrip("/")
    if args.token_file:
        return Path(args.token_file).read_text(encoding="utf-8").strip(), args.site_base.rstrip("/")
    env_tok = os.environ.get("ZOPS_TOKEN", "").strip()
    if env_tok:
        return env_tok, args.site_base.rstrip("/")
    secret = os.environ.get("ZOPS_SECRET", "").strip()
    if secret and Path(secret).is_file():
        d = load_json(Path(secret))
        tok = str(d.get("token") or "").strip()
        base = args.site_base or str(d.get("ops_url") or "").strip() or DEFAULT_SITE
        return tok, base.rstrip("/")
    raise SystemExit("missing ops token: pass --token / --token-file or set ZOPS_TOKEN / ZOPS_SECRET")


def http_json(url, token, payload, timeout=240):
    body = json.dumps(payload, ensure_ascii=False).encode("utf-8")
    req = urllib.request.Request(url, data=body, method="POST", headers={
        "Content-Type": "application/json; charset=utf-8",
        "X-Ops-Token": token,
        "User-Agent": "Z-Studio-Ops/2.11",
    })
    try:
        with urllib.request.urlopen(req, timeout=timeout) as r:
            return r.status, json.loads(r.read().decode("utf-8"))
    except urllib.error.HTTPError as e:
        raw = e.read().decode("utf-8", "replace")
        try:
            return e.code, json.loads(raw)
        except Exception:
            return e.code, {"ok": False, "error": raw[:500]}


def normalize_url(url: str, image_id: str) -> str:
    u = (url or "").strip()
    if u:
        if u.startswith("http://") or u.startswith("https://"):
            for prefix in ("https://zpascal.net", "http://zpascal.net", "https://www.zpascal.net"):
                if u.startswith(prefix + "/"):
                    return u[len(prefix):]
            return u
        if u.startswith("/"):
            return u
    return ""


def build_dataset(seed_dir: Path, db_path: Path, version: str, max_images: int = 0, all_images: bool = False):
    repos = load_json(seed_dir / "repos.json")
    demos = load_json(seed_dir / "demos.json")
    models = load_json(seed_dir / "models.json")
    knowledge = load_json(seed_dir / "knowledge.json")
    manifest_path = seed_dir / "demo_images_manifest.json"
    kind_by_id = {}
    if manifest_path.exists():
        man = load_json(manifest_path)
        for _, imgs in (man.get("demos") or {}).items():
            for im in imgs:
                iid = im.get("image_id")
                if iid and iid not in kind_by_id:
                    kind_by_id[iid] = im.get("kind") or ""

    con = sqlite3.connect(str(db_path))
    try:
        image_rows = con.execute(
            "SELECT id, repo_id, source_url, caption, mime, width, height, bytes FROM images ORDER BY id"
        ).fetchall()
        demo_image_rows = con.execute(
            "SELECT demo_id, image_id, sort_order, caption FROM demo_images ORDER BY demo_id, sort_order, image_id"
        ).fetchall()
        blobs = {r[0]: r[1] for r in con.execute("SELECT id, data FROM images")}
    finally:
        con.close()

    images = []
    pending = []
    for (iid, repo_id, source_url, caption, mime, w, h, nbytes) in image_rows:
        url = normalize_url(source_url, iid)
        entry = {
            "id": iid,
            "repo_id": repo_id or "",
            "caption": caption or "",
            "mime": mime or "image/jpeg",
            "width": int(w or 0),
            "height": int(h or 0),
            "bytes": int(nbytes or 0),
            "kind": kind_by_id.get(iid, ""),
            "url": url,
        }
        images.append(entry)
        if all_images or not url:
            pending.append(entry)
    if max_images > 0:
        pending = pending[:max_images]

    demo_images = [
        {"demo_id": d, "image_id": i, "sort_order": int(s or 0), "caption": c or ""}
        for (d, i, s, c) in demo_image_rows
    ]
    dataset = {
        "version": version,
        "updated_at": time.strftime("%Y-%m-%dT%H:%M:%S%z"),
        "repos": repos,
        "demos": demos,
        "models": models,
        "knowledge": knowledge,
        "images": images,
        "demo_images": demo_images,
    }
    return dataset, pending, blobs


def upload_images(site, token, pending, blobs, batch_size=40, sleep_s=0.0):
    uploaded = 0
    failed = []
    for i in range(0, len(pending), batch_size):
        chunk = pending[i:i + batch_size]
        items = []
        for entry in chunk:
            iid = entry["id"]
            data = blobs.get(iid, b"")
            if not data:
                failed.append({"id": iid, "error": "empty blob"})
                continue
            ext = ".jpg"
            mime = (entry.get("mime") or "").lower()
            if "png" in mime:
                ext = ".png"
            elif "webp" in mime:
                ext = ".webp"
            elif "gif" in mime:
                ext = ".gif"
            items.append({
                "id": iid,
                "ext": ext.lstrip("."),
                "data_base64": base64.b64encode(data).decode("ascii"),
            })
        if not items:
            continue
        st, resp = http_json(site + "/forum/api/ops/zstudio", token, {"action": "image_batch", "images": items})
        if st != 200 or not resp.get("ok"):
            failed.append({"batch": i, "error": resp.get("error") or ("HTTP %s" % st)})
            continue
        uploaded += int(resp.get("saved") or 0)
        urls = resp.get("urls") or {}
        for entry in chunk:
            u = urls.get(entry["id"])
            if u:
                entry["url"] = u
            else:
                failed.append({"id": entry["id"], "error": "no url returned"})
        for f in resp.get("failed") or []:
            failed.append(f)
        print("  images %d/%d uploaded" % (uploaded, len(pending)), flush=True)
        if sleep_s > 0:
            time.sleep(sleep_s)
    return uploaded, failed


def main():
    here = Path(__file__).resolve()
    repo = here.parents[1]
    ap = argparse.ArgumentParser(description="Push Z-Studio runtime dataset to zpascal.net")
    ap.add_argument("--seed-dir", default=str(repo / "data" / "seed"))
    ap.add_argument("--db", default=str(repo / "data" / "zstudio.db"))
    ap.add_argument("--rules-json", default=str(repo / "data" / "runtime_rules.json"))
    ap.add_argument("--site-base", default=DEFAULT_SITE)
    ap.add_argument("--token", default="")
    ap.add_argument("--token-file", default="")
    ap.add_argument("--version", default=time.strftime("%Y-%m-%d"))
    ap.add_argument("--skip-images", action="store_true")
    ap.add_argument("--all-images", action="store_true",
                    help="Upload every preview image to /assets/zstudio/demo/ and serve all URLs from there")
    ap.add_argument("--dataset-only", action="store_true", help="Do not upload images; keep dataset URLs as-is")
    ap.add_argument("--max-images", type=int, default=0)
    ap.add_argument("--out-dir", default="", help="Optional directory to write local dataset.json / rules.json snapshots")
    ap.add_argument("--batch-size", type=int, default=40)
    ap.add_argument("--dry-run", action="store_true")
    args = ap.parse_args()

    token, site = resolve_token(args)
    seed_dir = Path(args.seed_dir)
    db_path = Path(args.db)
    dataset, pending, blobs = build_dataset(seed_dir, db_path, args.version, max_images=args.max_images, all_images=args.all_images)
    print("dataset: repos=%d demos=%d models=%d knowledge=%d images=%d demo_images=%d pending_images=%d" % (
        len(dataset["repos"]), len(dataset["demos"]), len(dataset["models"]), len(dataset["knowledge"]),
        len(dataset["images"]), len(dataset["demo_images"]), len(pending)), flush=True)
    rules_path = Path(args.rules_json)
    rules = load_json(rules_path) if rules_path.exists() else None
    if args.out_dir:
        od = Path(args.out_dir)
        od.mkdir(parents=True, exist_ok=True)
        (od / "dataset.json").write_text(json.dumps(dataset, ensure_ascii=False), encoding="utf-8")
        if rules is not None:
            (od / "rules.json").write_text(json.dumps(rules, ensure_ascii=False), encoding="utf-8")
    if args.dry_run:
        print(json.dumps({"ok": True, "dry_run": True, "pending_images": len(pending),
                          "rules": (len(rules.get("download_packages", [])), len(rules.get("dependency_assets", []))) if rules else None},
                         ensure_ascii=False))
        return 0

    uploaded = 0
    failed = []
    if not args.skip_images and not args.dataset_only:
        uploaded, failed = upload_images(site, token, pending, blobs, batch_size=args.batch_size)
        print("images uploaded=%d failed=%d" % (uploaded, len(failed)), flush=True)
        for f in failed[:10]:
            print("  failed:", f, flush=True)

    # Fill any remaining url for images that were uploaded in a previous run.
    for entry in dataset["images"]:
        if not entry.get("url"):
            entry["url"] = IMAGE_PREFIX + entry["id"] + ".jpg"

    st, resp = http_json(site + "/forum/api/ops/zstudio", token, {"action": "dataset", "dataset": dataset})
    print("dataset push:", st, json.dumps(resp, ensure_ascii=False)[:400], flush=True)
    if st != 200 or not resp.get("ok"):
        return 1
    if rules is not None:
        st2, resp2 = http_json(site + "/forum/api/ops/zstudio", token, {"action": "rules", "rules": rules})
        print("rules push:", st2, json.dumps(resp2, ensure_ascii=False)[:300], flush=True)
        if st2 != 200 or not resp2.get("ok"):
            return 1
    # Public read-back
    try:
        with urllib.request.urlopen(site + "/api/zstudio/status", timeout=30) as r:
            st3 = json.loads(r.read().decode("utf-8"))
            print("public status:", json.dumps({"ok": st3.get("ok"), "dataset_version": st3.get("dataset_version"),
                                                "counts": st3.get("counts"), "image_files": st3.get("image_files")},
                                               ensure_ascii=False))
    except Exception as e:
        print("public status check failed:", e)
    print(json.dumps({"ok": True, "uploaded": uploaded, "failed": len(failed)}, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())