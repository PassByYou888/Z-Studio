# -*- coding: utf-8 -*-
"""Patch zasr_studio.py: auto-fetch Whisper model on first --serve startup (idempotent)."""
import sys
from pathlib import Path

p = Path(sys.argv[1])
text = p.read_text(encoding="utf-8")
MARK = "[zASR-auto-fetch]"
if MARK in text:
    print("already patched:", p)
    raise SystemExit(0)
anchor = "    if args.mcp_stdio:\n"
insert = '''    # [zASR-auto-fetch] suite installer: fetch the Whisper CT2 model on first serve when missing.
    if not (args.mcp_stdio or args.selftest or args.process_text or args.transcribe):
        try:
            if not config.whisper_ready():
                print("[zASR] 检测到 Whisper 模型缺失，首次启动自动下载（约 780 MiB）...", flush=True)
                from zasr_studio.model_fetch import fetch_model as _fetch_model
                _res = _fetch_model(log=lambda m: print(m, flush=True))
                print("[zASR] 模型就绪: " + str(_res.get("target", "")), flush=True)
        except Exception as _exc:
            print("[zASR] 模型自动下载失败: %s" % _exc, flush=True)
'''
if anchor not in text:
    raise SystemExit("anchor not found: " + str(p))
p.write_text(text.replace(anchor, insert + anchor, 1), encoding="utf-8")
print("patched", p)
