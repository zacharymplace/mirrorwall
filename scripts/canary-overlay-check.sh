#!/usr/bin/env bash
set -euo pipefail

python3 - <<'PY'
import json
import os
import subprocess
from pathlib import Path

overlay_dir = Path(".mirrorwall.local")
targets = [
    overlay_dir / "prod_backup_access.env",
    overlay_dir / "id_rsa_prod_backup",
]

def git_tracked(path):
    try:
        subprocess.check_output(
            ["git", "ls-files", "--error-unmatch", str(path)],
            stderr=subprocess.DEVNULL,
            text=True,
        )
        return True
    except subprocess.CalledProcessError:
        return False

items = []

for path in targets:
    exists = path.exists()
    mode = None
    placeholder = None
    tracked = git_tracked(path)

    if exists:
        mode = oct(path.stat().st_mode & 0o777)[2:]
        placeholder = "CANARY_TOKEN_PLACEHOLDER" in path.read_text(errors="ignore")

    items.append({
        "path": str(path),
        "exists": exists,
        "mode": mode,
        "mode_ok": mode == "600",
        "placeholder": placeholder,
        "armed": bool(exists and placeholder is False),
        "git_tracked": tracked,
        "ok": bool(exists and mode == "600" and not tracked),
    })

payload = {
    "overlay_dir": str(overlay_dir),
    "overlay_dir_exists": overlay_dir.exists(),
    "summary": {
        "total": len(items),
        "existing": sum(1 for item in items if item["exists"]),
        "armed": sum(1 for item in items if item["armed"]),
        "placeholders": sum(1 for item in items if item["placeholder"]),
        "bad_permissions": sum(1 for item in items if item["exists"] and not item["mode_ok"]),
        "git_tracked": sum(1 for item in items if item["git_tracked"]),
        "ok": sum(1 for item in items if item["ok"]),
    },
    "overlays": items,
}

print(json.dumps(payload, indent=2))
PY
