#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Patch zCaption-LF engine.py so a missing model is downloaded on first use."""
from __future__ import annotations
import io
import sys

HELPER = '''    def _auto_download_model(self, name: str, spec: Dict[str, Any]) -> None:
        """Download a missing model on first use (suite bundled runtime)."""
        if self._model_complete(spec):
            return
        root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
        script = os.path.join(root, "scripts", "download_models.py")
        if not os.path.isfile(script):
            return
        import subprocess
        cmd = [sys.executable, "-X", "utf8", script, "--model", str(name)]
        self._log_auto("model %s missing, downloading: %s" % (name, " ".join(cmd)))
        proc = subprocess.run(cmd, cwd=root)
        if proc.returncode != 0 or not self._model_complete(spec):
            raise proto.ProtocolError(
                proto.E_MODEL_MISSING,
                "model %s download failed (exit %s); run scripts\\\\download_models.py --model %s" % (name, proc.returncode, name),
            )

    def _log_auto(self, msg: str) -> None:
        try:
            print("[caption.auto] " + msg, flush=True)
        except Exception:
            pass

'''

CALL_INSERT = '''        if not self._model_complete(spec):
            self._auto_download_model(name, spec)
        worker = self._workers[name]
        timeout = float(spec.get("call_timeout_s") or self.cfg.get("worker_call_timeout_s") or 600)
'''


def main(path: str) -> int:
    with io.open(path, "r", encoding="utf-8-sig") as f:
        text = f.read().replace("\r\n", "\n")
    if "_auto_download_model" not in text:
        anchor = "    def _model_status(self, name: str) -> Dict[str, Any]:"
        if anchor not in text:
            print("anchor _model_status not found", file=sys.stderr)
            return 2
        text = text.replace(anchor, HELPER + anchor, 1)
    call_anchor = '''        worker = self._workers[name]
        timeout = float(spec.get("call_timeout_s") or self.cfg.get("worker_call_timeout_s") or 600)
'''
    if "self._auto_download_model(name, spec)" not in text.split("def caption(", 1)[-1]:
        if call_anchor not in text:
            print("call anchor not found", file=sys.stderr)
            return 3
        text = text.replace(call_anchor, CALL_INSERT, 1)
    with io.open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)
    print("patched", path)
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1]))