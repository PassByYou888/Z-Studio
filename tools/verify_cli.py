#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Acceptance checks for the pure console Z-Studio CLI (zstudio-cli.exe).

Run from anywhere:
    python tools/verify_cli.py
    python tools/verify_cli.py --exe bin/zstudio-cli.exe

The script is intentionally standard-library only and uses an isolated temporary
database, so it never touches the user's LOCALAPPDATA/ZStudio/zstudio.db.
"""
from __future__ import annotations

import argparse
import json
import os
import shutil
import struct
import subprocess
import sys
import tempfile
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parent.parent
EXPECTED_VERSION = "2.12.0"


def fail(message: str) -> None:
    print(f"FAIL: {message}", file=sys.stderr)
    raise SystemExit(1)


def run_cli(exe: Path, args: list[str], timeout: int = 90) -> tuple[int, str, str]:
    proc = subprocess.run(
        [str(exe), *args],
        cwd=str(ROOT),
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        timeout=timeout,
    )
    return (
        proc.returncode,
        proc.stdout.decode("utf-8-sig", errors="replace"),
        proc.stderr.decode("utf-8-sig", errors="replace"),
    )


def parse_json(stdout: str, label: str) -> dict[str, Any]:
    text = stdout.strip()
    if not text:
        fail(f"{label}: empty stdout")
    try:
        data = json.loads(text)
    except json.JSONDecodeError as exc:
        fail(f"{label}: stdout is not JSON ({exc}): {text[:240]!r}")
    if not isinstance(data, dict):
        fail(f"{label}: JSON root is not an object")
    return data


def check_pe_subsystem(exe: Path) -> None:
    if os.name != "nt":
        print("SKIP PE subsystem check (non-Windows)")
        return
    data = exe.read_bytes()[:4096]
    if len(data) < 0x40:
        fail("executable is too small to be a PE file")
    pe_offset = struct.unpack_from("<I", data, 0x3C)[0]
    if data[pe_offset : pe_offset + 4] != b"PE\x00\x00":
        fail("not a PE executable")
    optional_header = pe_offset + 24
    subsystem = struct.unpack_from("<H", data, optional_header + 68)[0]
    if subsystem != 3:
        fail(f"expected Windows console subsystem (3), got {subsystem}")
    print("OK  PE subsystem = 3 (console, no GUI)")


def check_project_files(root: Path) -> None:
    pms = (root / "pmmake.pms").read_text(encoding="utf-8-sig")
    for needle in (
        "project ZStudioCli begin",
        "kind    = console;",
        "apptype = console;",
        "requires = 'LazUtils'",
        "source  = 'src\\zstudio-cli.lpr';",
    ):
        if needle not in pms:
            fail(f"pmmake.pms missing expected console target line: {needle}")

    cli_lpr = (root / "src" / "zstudio-cli.lpr").read_text(encoding="utf-8-sig")
    uses_block = cli_lpr.split("uses", 1)[1].split(";", 1)[0]
    for forbidden in ("Interfaces", "Forms", "LCL", "ZStudio.Main"):
        if forbidden in uses_block:
            fail(f"zstudio-cli.lpr uses unexpectedly references {forbidden}")
    for required in ("SysUtils", "ZStudio.Config", "ZStudio.Cli", "RunCliMain"):
        if required not in cli_lpr:
            fail(f"zstudio-cli.lpr missing {required}")

    cli_unit = (root / "src" / "zstudio.cli.pas").read_text(encoding="utf-8-sig")
    uses_block = cli_unit.split("implementation", 1)[1].split("var", 1)[0]
    for forbidden in ("Interfaces", "Forms", "ZStudio.Main", "ZStudio.Theme"):
        if forbidden in uses_block:
            fail(f"ZStudio.Cli implementation unexpectedly uses {forbidden}")

    lpi_path = root / "src" / "zstudio-cli.lpi"
    if not lpi_path.exists():
        fail("src/zstudio-cli.lpi is missing; run pmmake pmmake.pms first")
    lpi = lpi_path.read_text(encoding="utf-8-sig")
    for forbidden in (".lfm", "Interfaces", "Forms", "LCL", "LclWidgetType"):
        if forbidden in lpi:
            fail(f"zstudio-cli.lpi unexpectedly contains {forbidden!r}")
    if 'PackageName Value="LazUtils"' not in lpi:
        fail("zstudio-cli.lpi does not require LazUtils")
    if '<GraphicApplication Value="False"/>' not in lpi:
        fail("zstudio-cli.lpi is not marked as a console application")
    if '<Filename Value="zstudio-cli.lpr"/>' not in lpi:
        fail("zstudio-cli.lpi does not reference zstudio-cli.lpr")
    print("OK  pmmake/lpi/source are console-only and contain no LCL or forms")


def json_from_command(
    exe: Path, args: list[str], label: str, expected_exit: int = 0, timeout: int = 90
) -> dict[str, Any]:
    code, stdout, stderr = run_cli(exe, args, timeout=timeout)
    if code != expected_exit:
        fail(f"{label}: expected exit {expected_exit}, got {code}; stdout={stdout[:300]!r} stderr={stderr[:300]!r}")
    return parse_json(stdout, label)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--exe", default="", help="path to zstudio-cli executable")
    args = parser.parse_args()

    exe = Path(args.exe).expanduser() if args.exe else ROOT / "bin" / ("zstudio-cli.exe" if os.name == "nt" else "zstudio-cli")
    if not exe.is_absolute():
        exe = (ROOT / exe).resolve()
    if not exe.exists():
        fail(f"CLI executable not found: {exe}")
    print(f"CLI: {exe} ({exe.stat().st_size} bytes)")

    check_project_files(ROOT)
    check_pe_subsystem(exe)

    # --version / --help
    code, stdout, _ = run_cli(exe, ["--version"])
    if code != 0 or not stdout.startswith(f"Z-Studio CLI {EXPECTED_VERSION}"):
        fail(f"--version mismatch: exit={code} stdout={stdout!r}")
    print("OK  --version")

    code, stdout, _ = run_cli(exe, ["--help"])
    if code != 0:
        fail(f"--help exited {code}")
    for switch in (
        "--check",
        "--check-env",
        "--prepare-env",
        "--probe-pip",
        "--list",
        "--search",
        "--launch",
        "--download-repo",
        "--run-repo",
        "--download-model",
        "--download-bundle",
        "--integrate-project",
        "--import-kb",
        "--sync-site",
        "--deps",
        "--download-dep",
        "--download-url",
        "--project-env",
        "--run-demo",
        "--mcp",
        "--mcp-http",
        "--version",
        "--help",
    ):
        if switch not in stdout:
            fail(f"--help missing {switch}")
    if "zstudio-cli.exe" not in stdout:
        fail("--help does not identify zstudio-cli.exe")
    print("OK  --help lists all main commands and MCP switches")

    # Argument errors and GUI-only modes must return JSON with exit 2.
    for label, cmd_args, expected_error in (
        ("unknown option", ["--definitely-not-an-option"], "invalid_arguments"),
        ("missing value", ["--download-dep"], "invalid_arguments"),
        ("--gui", ["--gui"], "unsupported_mode"),
        ("--smoke", ["--smoke"], "unsupported_mode"),
    ):
        data = json_from_command(exe, cmd_args, label, expected_exit=2)
        if data.get("ok") is not False or data.get("error") != expected_error:
            fail(f"{label}: unexpected payload {data}")
    print("OK  error and unsupported-mode JSON contracts")

    temp_dir = Path(tempfile.mkdtemp(prefix="zstudio_cli_verify_"))
    try:
        db_path = temp_dir / "zstudio.db"

        # --check on a brand-new EMPTY database: the CLI must fetch the website
        # runtime bundle (https://zpascal.net/api/zstudio/bootstrap.json),
        # build the catalog + online preview-image index + download rules.
        # No seed database ships with Z-Studio 2.11.
        out_check = temp_dir / "check.json"
        check = json_from_command(
            exe,
            [
                "--check",
                f"--db={db_path}",
                "--reset-db",
                f"--out={out_check}",
            ],
            "--check",
            timeout=180,
        )
        if check.get("ok") is not True:
            fail(f"--check returned ok={check.get('ok')}: {check}")
        if check.get("command") != "check" or check.get("version") != EXPECTED_VERSION:
            fail(f"--check identity fields wrong: {check}")
        if check.get("data_source") != "network":
            fail(f"--check data_source should be 'network' on first sync: {check}")
        if not check.get("dataset_version"):
            fail(f"--check missing dataset_version: {check}")
        if int(check.get("demo_count", 0)) <= 0 or int(check.get("repo_count", 0)) <= 0:
            fail(f"--check counts look wrong: {check}")
        for field in ("model_count", "knowledge_count", "project_count", "update_count"):
            if int(check.get(field, 0)) <= 0:
                fail(f"--check {field} should be > 0: {check}")
        for field in ("image_count", "demo_image_rows", "curated_demo_count"):
            if int(check.get(field, 0)) <= 0:
                fail(f"--check {field} should be > 0: {check}")
        if int(check.get("runtime_download_packages", 0)) <= 0 or int(check.get("runtime_dependency_assets", 0)) <= 0:
            fail(f"--check website download rules not applied: {check}")
        if check.get("schema_version") != "6":
            fail(f"--check schema_version should be 6: {check}")
        if not out_check.exists():
            fail("--out file was not written")
        if json.loads(out_check.read_text(encoding="utf-8-sig")) != check:
            fail("--out JSON differs from stdout JSON")
        print("OK  --check (empty DB synced from website, --out matches stdout)")

        # --offline must reuse the cached runtime bundle without any network.
        offline = json_from_command(
            exe, ["--check", "--offline", f"--db={db_path}"], "--check --offline"
        )
        if offline.get("ok") is not True or offline.get("data_source") != "cache":
            fail(f"--check --offline should use cache: {offline}")
        if int(offline.get("repo_count", 0)) != int(check.get("repo_count", -1)):
            fail(f"--offline counts differ from online sync: {offline}")
        print("OK  --check --offline (cached bundle reuse)")

        # --check-env is environment-dependent but must return JSON with exit 0/1.
        code, stdout, _ = run_cli(exe, ["--check-env", f"--db={db_path}"])
        env_data = parse_json(stdout, "--check-env")
        if env_data.get("command") != "check-env" or code not in (0, 1):
            fail(f"--check-env unexpected result: exit={code} data={env_data}")
        print(f"OK  --check-env (exit {code})")

        # --list
        listed = json_from_command(
            exe, ["--list", "--kind=demo", "--limit=2", f"--db={db_path}"], "--list"
        )
        if listed.get("ok") is not True or listed.get("returned") != 2 or listed.get("total", 0) <= 0:
            fail(f"--list unexpected payload: {listed}")
        items = listed.get("items", [])
        if len(items) != 2 or not all(item.get("kind") == "demo" and item.get("id") for item in items):
            fail(f"--list items unexpected: {items}")
        print("OK  --list (kind=demo, limit=2)")

        # --search
        found = json_from_command(
            exe, ["--search", "TTS", "--limit=2", f"--db={db_path}"], "--search"
        )
        if found.get("ok") is not True or found.get("query") != "TTS" or found.get("total", 0) <= 0:
            fail(f"--search unexpected payload: {found}")
        if not found.get("items"):
            fail("--search returned no items for TTS")
        print("OK  --search (query=TTS)")

        # --deps
        deps = json_from_command(exe, ["--deps", f"--db={db_path}"], "--deps")
        if deps.get("ok") is not True or int(deps.get("count", 0)) <= 0:
            fail(f"--deps unexpected payload: {deps}")
        for item in deps.get("items", []):
            channels = item.get("channels", [])
            if not item.get("id") or not item.get("platform") or len(channels) < 2:
                fail(f"--deps item missing platform/multi-channel info: {item}")
        print(f"OK  --deps ({deps.get('count')} dependency assets with multi-channel lists)")

        # Unknown dependency asset must be a structured JSON error with exit 1.
        missing = json_from_command(
            exe,
            ["--download-dep", "__missing_asset__", f"--db={db_path}"],
            "unknown dependency",
            expected_exit=1,
        )
        if missing.get("ok") is not False or missing.get("error") != "unknown_dependency":
            fail(f"unknown dependency payload wrong: {missing}")
        print("OK  --download-dep unknown id -> json error, exit 1")
    finally:
        shutil.rmtree(temp_dir, ignore_errors=True)

    print("ALL PASS: zstudio-cli pure console acceptance")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())