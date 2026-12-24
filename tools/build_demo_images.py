#!/usr/bin/env python3
"""Build the embedded Demo preview image catalog for Z-Studio.

The website gallery (zpascal.net/assets/gallery/...) and local repository
screenshots are normalized to compact JPEG previews and stored as BLOBs in
SQLite (images + demo_images).  Every demo gets at least two previews:
real screenshots when available, repository-level previews as fallback,
and clearly labelled generated preview cards for demos without screenshots.

Usage:
  python tools/build_demo_images.py \
      --db data/zstudio.db --seed-dir data/seed --repos-root <repos-root> \
      --site-base https://zpascal.net --cache <cache-dir>
"""
from __future__ import annotations

import argparse
import collections
import concurrent.futures
import hashlib
import io
import json
import os
import re
import sqlite3
import sys
import time
import urllib.request
from datetime import datetime, timezone, timedelta
from pathlib import Path

try:
    from PIL import Image, ImageDraw, ImageFont
except Exception as exc:  # pragma: no cover
    raise SystemExit(f"Pillow is required: {exc}")

MAX_W, MAX_H = 640, 400
JPEG_QUALITY = 72
MAX_EXACT_PER_DEMO = 12
MIN_PREVIEWS_PER_DEMO = 4
MAX_TOTAL_PER_DEMO = 12
IMAGE_VERSION = "20261225-v1"
USER_AGENT = "Z-Studio-DemoImages/1.0 (+https://zpascal.net)"

FOLDER_REPO_FALLBACK = {
    "aac_demo": "Z-AAC", "CaptionPascal_Demo": "zCaption-LF", "Chart_Demo": "Z-Chart",
    "CrossScoket_Demo": "zNetV2", "CTranslate2Pascal_Demo": "CTranslate2-LF",
    "CVTool_Demo": "Z-CVTool", "FFMPEG_Demo": "FFMPEG-9.0.2-ForPascal",
    "flac_demo": "Z-Flac", "h264_demo": "Z-H264", "h265_demo": "Z-H265",
    "Industry_Demo": "zAnalysis", "LayaPascal_Demo": "LayaForPascal",
    "Learn_Demo": "zAnalysis", "mediakit_Demo": "Z-MediaKit",
    "MiniAudio_Demo": "MiniAudioPortPascal", "MP3_Demo": "Z-MP3",
    "MQTT_Demo": "Z-MQTT", "Nav_Demo": "zAnalysis", "NLP_Demo": "Z-NLP",
    "Opus_demo": "Z-Opus", "PascalScript_Demo": "Z-Script",
    "player_Demo": "Z-MediaKit", "Render_Demo": "zVision",
    "Sam3Pascal_Demo": "SAM3.Pascal", "TTSPascal_Demo": "TTS-LF",
    "zChinese_Demo": "zChinese", "ZDB2_Demo": "ZDB2.0", "ZNet_Demo": "zNetV2",
}

CURATED_ASSET_IMAGES = {
    "tts-studio": ("assets/tts_studio.png", "TTS-LF Voice Studio 实机界面"),
    "asr-sensevoice": ("assets/asr_sensevoice.png", "zASR-SenseVoice 实机界面"),
    "caption-studio": ("assets/caption_studio.png", "zCaption Studio 实机界面"),
    "chart-overview": ("assets/chart_overview.png", "Z-Chart Overview 实机界面"),
    "vision-gauge": ("assets/vision_gauge.png", "zAnalysis Vision Gauge 实机界面"),
    "mediakit-streamlab": ("assets/mediakit_streamlab.png", "Z-MediaKit Stream Lab 实机界面"),
}


def norm_text(s: str) -> str:
    s = (s or "").lower().replace("· delphi", "").replace("· lazarus", "")
    s = re.sub(r"^delphi\s+\d+\s+", "", s)
    s = re.sub(r"[^a-z0-9\u4e00-\u9fff]+", "", s)
    return s


def strip_variant_tokens(s: str) -> str:
    for tok in ("delphi", "lazarus", "lcl", "vcl", "fmx", "screen", "screenshot", "large", "narrow", "wide", "chart"):
        s = s.replace(tok, "")
    return s


def humanize(stem: str) -> str:
    s = re.sub(r"^_\d{3,4}_", "", stem)
    s = re.sub(r"^\d{3,4}[_-]", "", s)
    s = re.sub(r"[_]+", " ", s).strip()
    return s or stem


def parse_demo_folder_map(collect_assets_py: Path) -> dict:
    result = {k.lower(): v for k, v in FOLDER_REPO_FALLBACK.items()}
    if collect_assets_py.exists():
        src = collect_assets_py.read_text(encoding="utf-8-sig")
        m = re.search(r"DEMO_FOLDER_REPO\s*=\s*\{(.*?)\n\}", src, re.S)
        if m:
            for a, b in re.findall(r'"([^"]+)"\s*:\s*"([^"]+)"', m.group(1)):
                result[a.lower()] = b
    return result


def infer_repo(path: str, origin_repo: str, also) -> str:
    p = path.replace("\\", "/")
    for seg in p.split("/"):
        if seg.lower() in FOLDER_MAP:
            return FOLDER_MAP[seg.lower()]
    if origin_repo and origin_repo not in ("zAnalysis", "zVision", "Z-Studio"):
        return origin_repo
    if isinstance(also, list):
        for a in also:
            if a and a != "zStudio":
                return a
    return origin_repo or ""


def image_num(text: str) -> str:
    m = re.search(r"_(\d{3,4})_", text)
    if m:
        return m.group(1)
    m = re.search(r"(?:^|[\\/])(\d{3,4})[_-]", text.replace("\\", "/"))
    if m:
        return m.group(1)
    return ""


def fetch_url(url: str, cache_dir: Path, retries: int = 3) -> bytes:
    key = hashlib.sha1(url.encode("utf-8")).hexdigest()
    cache = cache_dir / key
    if cache.exists() and cache.stat().st_size > 100:
        return cache.read_bytes()
    last = None
    for attempt in range(retries):
        try:
            req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
            with urllib.request.urlopen(req, timeout=30) as r:
                data = r.read()
            if len(data) < 100:
                raise RuntimeError("empty image")
            cache.parent.mkdir(parents=True, exist_ok=True)
            tmp = cache.with_suffix(".tmp")
            tmp.write_bytes(data)
            tmp.replace(cache)
            return data
        except Exception as exc:
            last = exc
            time.sleep(0.6 * (attempt + 1))
    raise RuntimeError(f"download failed {url}: {last}")


def load_font(size: int, bold: bool = False):
    font_dir = Path(os.environ.get("WINDIR", "")) / "Fonts"
    candidates = [
        font_dir / ("msyhbd.ttc" if bold else "msyh.ttc"),
        font_dir / "msyh.ttf",
        font_dir / "simhei.ttf",
    ]
    for c in candidates:
        if c.exists():
            try:
                return ImageFont.truetype(str(c), size)
            except Exception:
                pass
    return ImageFont.load_default()


def wrap_text(draw: ImageDraw.ImageDraw, text: str, font, max_w: int, max_lines: int) -> list:
    text = re.sub(r"\s+", " ", (text or "").strip())
    if not text:
        return []
    lines, cur = [], ""
    for ch in text:
        trial = cur + ch
        if draw.textlength(trial, font=font) <= max_w:
            cur = trial
        else:
            if cur:
                lines.append(cur)
            cur = ch
            if len(lines) >= max_lines:
                break
    if cur and len(lines) < max_lines:
        lines.append(cur)
    if len(lines) == max_lines and len("".join(lines)) < len(text):
        last = lines[-1]
        while last and draw.textlength(last + "…", font=font) > max_w:
            last = last[:-1]
        lines[-1] = last.rstrip() + "…"
    return lines


def make_card(demo: dict, kind: str) -> bytes:
    W, H = 640, 400
    bg = (246, 249, 253)
    ink = (20, 32, 51)
    muted = (86, 101, 124)
    accent = (37, 99, 235)
    accent2 = (14, 165, 233)
    im = Image.new("RGB", (W, H), bg)
    d = ImageDraw.Draw(im)

    # soft decorative shapes
    d.ellipse((455, -120, 760, 185), fill=(219, 234, 254))
    d.ellipse((540, 190, 740, 390), fill=(224, 242, 254))
    d.rectangle((0, 0, W, 10), fill=accent)
    d.rounded_rectangle((34, 32, 152, 66), radius=17, fill=accent)
    f_badge = load_font(17, True)
    d.text((48, 39), "Z-Studio", font=f_badge, fill=(255, 255, 255))
    cat = (demo.get("category") or demo.get("product") or "Demo")[:18]
    f_cat = load_font(16, False)
    d.rounded_rectangle((164, 32, 164 + int(d.textlength(cat, font=f_cat)) + 28, 66), radius=17,
                        fill=(255, 255, 255), outline=(191, 219, 254), width=1)
    d.text((178, 39), cat, font=f_cat, fill=accent)

    if kind == "overview":
        title = demo.get("name", "Demo")
        f_title = load_font(34, True)
        y = 92
        for line in wrap_text(d, title, f_title, 540, 2):
            d.text((36, y), line, font=f_title, fill=ink)
            y += 44
        summary = demo.get("summary") or demo.get("problem") or ""
        f_body = load_font(18, False)
        y = max(y + 10, 184)
        for line in wrap_text(d, summary, f_body, 540, 4):
            d.text((38, y), line, font=f_body, fill=muted)
            y += 28
        footer = "Demo 预览卡 · 暂无实机截图"
    else:
        title = "一键运行路径"
        f_title = load_font(32, True)
        d.text((38, 96), title, font=f_title, fill=ink)
        steps = []
        raw = (demo.get("click_path") or "").replace("；", "。").replace(";", "。")
        for part in re.split(r"[。\n]+", raw):
            part = part.strip()
            if part:
                steps.append(part)
        if not steps:
            steps = ["在 Z-Studio 选中该 Demo，点击“一键运行”。", "首次运行会下载仓库并定位可执行文件。"]
        f_step = load_font(19, False)
        y = 158
        for i, step in enumerate(steps[:4], 1):
            d.ellipse((38, y + 2, 68, y + 32), fill=accent)
            f_num = load_font(16, True)
            d.text((48, y + 6), str(i), font=f_num, fill=(255, 255, 255))
            lines = wrap_text(d, step, f_step, 500, 2)
            for line in lines:
                d.text((82, y), line, font=f_step, fill=ink)
                y += 27
            y += 14
            if y > 310:
                break
        footer = "Demo 预览卡 · 使用指引"

    # bottom metadata strip
    d.rounded_rectangle((28, 342, W - 28, 386), radius=12, fill=(255, 255, 255), outline=(226, 232, 240), width=1)
    f_meta = load_font(15, False)
    meta = f"{demo.get('repo_id','')}  ·  {demo.get('exe_name','')}"
    d.text((44, 354), meta[:64], font=f_meta, fill=muted)
    f_foot = load_font(13, False)
    fw = int(d.textlength(footer, font=f_foot))
    d.rounded_rectangle((W - 42 - fw - 16, 26, W - 28, 58), radius=16, fill=(255, 255, 255), outline=(226, 232, 240), width=1)
    d.text((W - 42 - fw - 8, 35), footer, font=f_foot, fill=(100, 116, 139))
    # repaint top bar after footer box? keep accent top bar
    d.rectangle((0, 0, W, 10), fill=accent)
    buf = io.BytesIO()
    im.save(buf, "JPEG", quality=80, optimize=True)
    return buf.getvalue()


def convert_image(data: bytes) -> tuple:
    im = Image.open(io.BytesIO(data))
    if getattr(im, "is_animated", False):
        im.seek(0)
    im = im.convert("RGB")
    im.thumbnail((MAX_W, MAX_H), Image.LANCZOS)
    buf = io.BytesIO()
    im.save(buf, "JPEG", quality=JPEG_QUALITY, optimize=True)
    return buf.getvalue(), im.width, im.height


def pick_repo_extras(repo: str, exact_image_ids: set, repo_candidates: list, limit: int) -> list:
    chosen, seen = [], set(exact_image_ids)
    for cand in repo_candidates:
        if len(chosen) >= limit:
            break
        key = cand["descriptor"]
        if key in seen:
            continue
        seen.add(key)
        chosen.append(cand)
    return chosen


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--db", required=True)
    ap.add_argument("--seed-dir", default="data/seed")
    ap.add_argument("--gallery", default="")
    ap.add_argument("--repos-root", default=str(Path(__file__).resolve().parents[2]))
    ap.add_argument("--site-base", default="https://zpascal.net")
    ap.add_argument("--cache", default="")
    args = ap.parse_args()

    db_path = Path(args.db)
    seed_dir = Path(args.seed_dir)
    repo_root = Path(args.repos_root)
    cache_dir = Path(args.cache) if args.cache else Path(os.environ.get("TEMP", ".")) / "zstudio_img_cache"
    site_base = args.site_base.rstrip("/")

    if not db_path.exists():
        raise SystemExit(f"database not found: {db_path}")
    gallery_path = Path(args.gallery) if args.gallery else seed_dir / "gallery.json"
    if not gallery_path.exists():
        print("downloading gallery.json ...")
        gallery_path.parent.mkdir(parents=True, exist_ok=True)
        gallery_path.write_bytes(fetch_url(f"{site_base}/assets/gallery.json", cache_dir, retries=5))
    gallery = json.loads(gallery_path.read_text(encoding="utf-8-sig"))
    gallery_items = gallery.get("items", gallery) if isinstance(gallery, dict) else gallery
    demos = json.loads((seed_dir / "demos.json").read_text(encoding="utf-8-sig"))

    global FOLDER_MAP
    FOLDER_MAP = parse_demo_folder_map(Path(__file__).resolve().parent / "collect_assets.py")

    by_repo = collections.defaultdict(list)
    by_repo_num = collections.defaultdict(list)
    by_repo_key = collections.defaultdict(list)
    demo_by_id = {}
    for d in demos:
        rid = d["repo_id"]
        d["_num"] = image_num(d.get("exe_name", ""))
        d["_stem_norm"] = strip_variant_tokens(norm_text(os.path.splitext(d.get("exe_name", ""))[0]))
        d["_name_norm"] = strip_variant_tokens(norm_text(d.get("name", "")))
        by_repo[rid].append(d)
        if d["_num"]:
            by_repo_num[(rid, d["_num"])].append(d)
        for k in (d["_stem_norm"], d["_name_norm"]):
            if k:
                by_repo_key[(rid, k)].append(d)
        demo_by_id[d["id"]] = d

    candidates = []
    seen_desc = {}
    skipped = 0

    def add_candidate(repo, origin_repo, rel_path, title, src_url, local_path, priority, kind):
        nonlocal skipped
        if not repo or repo not in by_repo:
            skipped += 1
            return
        # descriptor for de-duplicating copies of the same screenshot
        base = os.path.basename(rel_path)
        stem = os.path.splitext(base)[0]
        num = image_num(rel_path)
        desc = f"{num}:{stem.lower()}" if num else f"{stem.lower()}:{title.lower()[:40]}"
        desc_key = (repo, desc)
        cand = {
            "repo": repo, "origin_repo": origin_repo, "path": rel_path, "title": title,
            "src_url": src_url, "local_path": str(local_path) if local_path else "",
            "priority": priority, "kind": kind, "descriptor": desc,
        }
        old = seen_desc.get(desc_key)
        if old is None or (priority, kind != "gallery") < (old["priority"], old["kind"] != "gallery"):
            seen_desc[desc_key] = cand

    # 1) website gallery candidates
    for x in gallery_items:
        if x.get("repo") == "Z-Studio":
            continue
        rel = x.get("path", "")
        origin = x.get("repo", "")
        repo = infer_repo(rel, origin, x.get("also"))
        base = os.path.basename(rel)
        local = None
        if origin and repo_root.exists():
            for cand_repo in (origin, repo):
                p = repo_root / cand_repo / rel.replace("/", os.sep)
                if p.exists() and p.is_file():
                    local = p
                    break
        url = f"{site_base}/{x.get('src','').lstrip('/')}" if x.get("src") else ""
        if not url and local is None:
            continue
        priority = 0 if origin == repo else 1
        title = (x.get("title") or "").replace("· Delphi", "（Delphi）").replace("· Lazarus", "（Lazarus）").strip()
        add_candidate(repo, origin, rel, title, url, local, priority, "gallery")

    # 2) local screenshot-like files not present in gallery
    repomap_repos = set(FOLDER_MAP.values())
    skip_scan_repos = {"Z-Studio", ".git", "_old_archive_20261223_222129", "_zbundles"}
    for repo_dir in sorted(repo_root.iterdir()) if repo_root.exists() else []:
        if not repo_dir.is_dir() or repo_dir.name in skip_scan_repos:
            continue
        origin = repo_dir.name
        for root, dirs, files in os.walk(repo_dir):
            dirs[:] = [d for d in dirs if d not in (".git", "node_modules", "__pycache__", "third_party", "Temp", "temp", "obj") and not d.startswith(".")]
            for fn in files:
                ext = os.path.splitext(fn)[1].lower()
                if ext not in (".jpg", ".jpeg", ".png", ".webp", ".bmp"):
                    continue
                p = Path(root) / fn
                try:
                    if p.stat().st_size < 5000:
                        continue
                except Exception:
                    continue
                rel = str(p.relative_to(repo_dir)).replace("\\", "/")
                low = rel.lower()
                if "/third_party/" in "/" + low or low.startswith("engines/") or "/cutlass/" in low:
                    continue
                is_shot = ("screenshot" in low or "/screenshots/" in low or "_screen" in low
                           or bool(re.search(r"/_\d{3,4}_[^/]+/", "/" + low))
                           or bool(re.search(r"(?:^|/)_\d{3,4}_", low)))
                if not is_shot:
                    continue
                repo = infer_repo(rel, origin, None)
                # if copy from monorepo points at another repo that has no demos, fall back to origin
                if repo not in by_repo and origin in by_repo:
                    repo = origin
                stem = os.path.splitext(fn)[0]
                title = humanize(stem)
                add_candidate(repo, origin, rel, title, "", p, 0, "local")

    candidates = list(seen_desc.values())

    # 3) curated Z-Studio asset screenshots
    for demo_id, (asset_rel, caption) in CURATED_ASSET_IMAGES.items():
        d = demo_by_id.get(demo_id)
        if not d:
            continue
        p = Path(__file__).resolve().parent.parent / asset_rel
        if p.exists():
            add_candidate(d["repo_id"], "Z-Studio", asset_rel, caption, "", p, 0, "asset")
    # append curated candidates manually (they were added after candidates snapshot)
    extra_curated = [c for c in seen_desc.values() if c["kind"] == "asset"]
    for c in extra_curated:
        if c not in candidates:
            candidates.append(c)

    # ---- exact matching ----
    exact = collections.defaultdict(list)
    repo_candidates = collections.defaultdict(list)
    for cand in candidates:
        repo = cand["repo"]
        repo_candidates[repo].append(cand)
        num = image_num(cand["path"])
        matched = []
        if num:
            matched = list(by_repo_num.get((repo, num), []))
        if not matched:
            keys = set()
            base = os.path.splitext(os.path.basename(cand["path"]))[0]
            for s in (cand["title"], base):
                k = strip_variant_tokens(norm_text(s))
                if k:
                    keys.add(k)
            for k in keys:
                matched.extend(by_repo_key.get((repo, k), []))
        if len(matched) > 1 and num:
            # disambiguate by normalized title against demo name
            t = strip_variant_tokens(norm_text(cand["title"]))
            narrow = [d for d in matched if d["_name_norm"] == t or d["_stem_norm"] == t]
            if narrow:
                matched = narrow
        # de-dup demos
        seen_ids = set()
        for d in matched:
            if d["id"] not in seen_ids:
                seen_ids.add(d["id"])
                exact[d["id"]].append(cand)

    def cand_score(c: dict) -> tuple:
        s = 100
        low = (c["path"] + " " + c["title"]).lower()
        if "lcl" in low or "lazarus" in low: s -= 10
        if "screen" in low or "screenshot" in low: s -= 8
        if "delphi" in low: s -= 3
        if "wide" in low: s -= 2
        if "narrow" in low: s += 2
        if "large" in low: s += 4
        if "chart" in low: s += 6
        return (c["priority"], s, c["path"])

    # Map curated Z-Studio screenshots directly to their curated demo IDs
    for demo_id, (asset_rel, caption) in CURATED_ASSET_IMAGES.items():
        d = demo_by_id.get(demo_id)
        if not d:
            continue
        asset_cands = [c for c in candidates if c.get("kind") == "asset" and c["path"] == asset_rel]
        if not asset_cands:
            continue
        ac = asset_cands[0]
        cur = [c for c in exact.get(demo_id, []) if c["descriptor"] != ac["descriptor"]]
        exact[demo_id] = [ac] + cur

    # Sort and cap exact matches
    for did in list(exact.keys()):
        arr = sorted(exact[did], key=cand_score)
        # remove duplicate descriptors just in case
        uniq, seen = [], set()
        for c in arr:
            if c["descriptor"] in seen:
                continue
            seen.add(c["descriptor"])
            uniq.append(c)
        exact[did] = uniq[:MAX_EXACT_PER_DEMO]

    # Sort repo-level candidate pools (prefer screen/lcl)
    for repo in repo_candidates:
        repo_candidates[repo] = sorted(repo_candidates[repo], key=lambda c: (c["priority"], cand_score(c), c["path"]))

    # Build final per-demo list: exact + repo fallback up to MIN_PREVIEWS_PER_DEMO (or 4 when zero)
    final = collections.defaultdict(list)
    for d in demos:
        did, repo = d["id"], d["repo_id"]
        arr = list(exact.get(did, []))
        used_desc = {c["descriptor"] for c in arr}
        target = MIN_PREVIEWS_PER_DEMO if arr else 4
        extras = pick_repo_extras(repo, used_desc, repo_candidates.get(repo, []), max(0, target - len(arr)))
        for c in extras:
            cc = dict(c)
            cc["fallback"] = True
            cc["title"] = f"项目公共预览 · {cc['title']}"
            arr.append(cc)
        arr = arr[:MAX_TOTAL_PER_DEMO]
        final[did] = arr

    # ---- download + convert unique candidate images in parallel ----
    unique_cands = {}
    for did, arr in final.items():
        for c in arr:
            k = c["src_url"] or c["local_path"]
            unique_cands[k] = c
    print(f"candidates={len(candidates)} unique_to_fetch={len(unique_cands)} skipped={skipped}")

    def process_one(item):
        key, c = item
        try:
            if c["local_path"] and os.path.exists(c["local_path"]):
                raw = Path(c["local_path"]).read_bytes()
            elif c["src_url"]:
                raw = fetch_url(c["src_url"], cache_dir)
            else:
                return key, None, "no source"
            jpg, w, h = convert_image(raw)
            return key, (jpg, w, h), None
        except Exception as exc:
            return key, None, str(exc)

    processed = {}
    errors = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=12) as pool:
        futs = [pool.submit(process_one, it) for it in unique_cands.items()]
        for i, fut in enumerate(concurrent.futures.as_completed(futs), 1):
            key, val, err = fut.result()
            if val:
                processed[key] = val
            else:
                errors.append((key, err))
            if i % 250 == 0 or i == len(futs):
                print(f"  processed {i}/{len(futs)} ok={len(processed)} errors={len(errors)}")

    if errors:
        print(f"warnings: {len(errors)} image(s) failed; examples:")
        for k, e in errors[:10]:
            print("  ", k, "=>", e)

    # ---- write DB ----
    con = sqlite3.connect(db_path)
    try:
        con.executescript("""
        CREATE TABLE IF NOT EXISTS images (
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
        CREATE TABLE IF NOT EXISTS demo_images (
          demo_id TEXT NOT NULL,
          image_id TEXT NOT NULL,
          sort_order INTEGER DEFAULT 0,
          caption TEXT DEFAULT '',
          PRIMARY KEY (demo_id, image_id)
        );
        CREATE INDEX IF NOT EXISTS idx_demo_images_demo ON demo_images(demo_id, sort_order);
        DELETE FROM demo_images;
        DELETE FROM images;
        """)

        sha_to_id = {}
        image_meta = {}

        def store_bytes(jpg: bytes, repo: str, caption: str, source_path: str, source_url: str,
                        w: int, h: int, kind: str) -> str:
            sha = hashlib.sha256(jpg).hexdigest()
            iid = "img-" + sha[:16]
            if sha not in sha_to_id:
                sha_to_id[sha] = iid
                image_meta[iid] = {
                    "id": iid, "repo": repo, "caption": caption, "source_path": source_path,
                    "source_url": source_url, "w": w, "h": h, "bytes": len(jpg), "kind": kind,
                }
                con.execute(
                    "INSERT INTO images(id,repo_id,source_path,source_url,caption,mime,width,height,bytes,sha256,data) "
                    "VALUES(?,?,?,?,?,?,?,?,?,?,?)",
                    (iid, repo, source_path, source_url, caption, "image/jpeg", w, h, len(jpg), sha, sqlite3.Binary(jpg)),
                )
            return sha_to_id[sha]

        manifest = {"version": IMAGE_VERSION, "site_base": site_base, "demos": {}, "stats": {}}
        demo_ids_with_images = 0
        total_rows = 0
        generated_count = 0

        for d in demos:
            did, repo = d["id"], d["repo_id"]
            arr = final.get(did, [])
            entries = []
            used_image_ids = set()
            for c in arr:
                key = c["src_url"] or c["local_path"]
                val = processed.get(key)
                if not val:
                    continue
                jpg, w, h = val
                caption = c["title"] or "Demo 预览"
                iid = store_bytes(jpg, repo, caption, c["path"], c["src_url"], w, h,
                                  "fallback" if c.get("fallback") else c["kind"])
                if iid in used_image_ids:
                    continue
                used_image_ids.add(iid)
                entries.append({"image_id": iid, "caption": caption,
                                "kind": "fallback" if c.get("fallback") else c["kind"]})

            # guaranteed preview cards when fewer than 2 real previews exist
            if len(entries) < 2:
                need = 2 - len(entries)
                for kind in ("overview", "usage")[:need]:
                    jpg = make_card(d, kind)
                    caption = "Demo 预览卡 · 功能概览" if kind == "overview" else "Demo 预览卡 · 一键运行路径"
                    w, h = 640, 400
                    iid = store_bytes(jpg, repo, caption, f"generated://{did}/{kind}.jpg", "", w, h, "card")
                    if iid in used_image_ids:
                        continue
                    used_image_ids.add(iid)
                    entries.append({"image_id": iid, "caption": caption, "kind": "card"})
                    generated_count += 1

            for idx, e in enumerate(entries):
                con.execute("INSERT OR REPLACE INTO demo_images(demo_id,image_id,sort_order,caption) VALUES(?,?,?,?)",
                            (did, e["image_id"], idx, e["caption"]))
                total_rows += 1
            if entries:
                demo_ids_with_images += 1
            manifest["demos"][did] = [dict(e, **{k: image_meta[e["image_id"]][k] for k in ("w", "h", "bytes", "source_path", "source_url")}) for e in entries]

        # remove orphan images (failed/duplicate)
        con.execute("DELETE FROM images WHERE id NOT IN (SELECT DISTINCT image_id FROM demo_images)")
        img_count, img_bytes = con.execute("SELECT COUNT(*), COALESCE(SUM(bytes),0) FROM images").fetchone()
        demo_img_rows = con.execute("SELECT COUNT(*) FROM demo_images").fetchone()[0]
        zero_demos = con.execute("SELECT COUNT(*) FROM demos d WHERE NOT EXISTS (SELECT 1 FROM demo_images di WHERE di.demo_id=d.id)").fetchone()[0]
        avg = round(demo_img_rows / max(1, len(demos)), 2)
        stats = {
            "version": IMAGE_VERSION, "demos": len(demos), "demos_with_images": demo_ids_with_images,
            "demos_without_images": zero_demos, "image_count": img_count, "demo_image_rows": demo_img_rows,
            "avg_images_per_demo": avg, "image_bytes": img_bytes, "card_images": generated_count,
            "built_at": datetime.now(timezone(timedelta(hours=8))).isoformat(timespec="seconds"),
        }
        manifest["stats"] = stats
        meta_updates = {
            "schema_version": "5",
            "app_version": "2.10.0",
            "demo_images_version": IMAGE_VERSION,
            "image_count": str(img_count),
            "demo_image_rows": str(demo_img_rows),
            "demos_with_images": str(demo_ids_with_images),
            "demo_images_built_at": stats["built_at"],
            "updated_at": "2026-12-25",
        }
        for k, v in meta_updates.items():
            con.execute("INSERT INTO meta(key,value) VALUES(?,?) ON CONFLICT(key) DO UPDATE SET value=excluded.value", (k, v))
        con.commit()
        con.execute("VACUUM")
        (seed_dir / "demo_images_manifest.json").write_text(
            json.dumps(manifest, ensure_ascii=False, indent=1), encoding="utf-8")
    finally:
        con.close()

    print("demo image catalog built:")
    for k in ("demos", "demos_with_images", "demos_without_images", "image_count", "demo_image_rows",
              "avg_images_per_demo", "card_images"):
        print(f"  {k}={stats[k]}")
    print(f"  image_bytes={stats['image_bytes']:,} ({stats['image_bytes']/1024/1024:.1f} MB)")
    print(f"  db_size={db_path.stat().st_size:,} ({db_path.stat().st_size/1024/1024:.1f} MB)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
