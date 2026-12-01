#!/usr/bin/env python3
"""From an Evidence Lab clone: python3 tools/recover_registry.py COMMIT NEW_DIRECTORY."""
import argparse
import json
import subprocess
import tempfile
from pathlib import Path

parser = argparse.ArgumentParser(description="Export a historical registry snapshot from local Git history.")
parser.add_argument("commit", help="full commit SHA")
parser.add_argument("directory", type=Path, help="new directory for the historical export")
args = parser.parse_args()
import re
if not re.fullmatch(r"[a-f0-9]{40}", args.commit):
    parser.error("supply a full lowercase Git commit SHA")
paths = ("registry_stats", "merkle_proof", "recent_observations")
records = {}
with tempfile.TemporaryDirectory(dir=args.directory.parent) as tmp:
    stage = Path(tmp)
    for name in paths:
        path = f"snapshots/{name}.json"
        obj = f"{args.commit}:{path}"
        raw = subprocess.check_output(["git", "show", obj])
        value = json.loads(raw)
        if not isinstance(value, (dict, list)) or not value:
            parser.error(f"{path} lacks populated JSON")
        (stage / f"{name}.json").write_bytes(raw)
        records[path] = subprocess.check_output(["git", "rev-parse", obj], text=True).strip()
    receipt = {"historical_commit": args.commit, "git_blobs": records}
    (stage / "receipt.json").write_text(json.dumps(receipt, indent=2) + "\n")
    args.directory.mkdir()
    for file in stage.iterdir():
        file.rename(args.directory / file.name)
