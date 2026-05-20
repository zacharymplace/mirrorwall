#!/usr/bin/env bash
set -euo pipefail

python3 - <<'PY'
import json
from pathlib import Path

targets = [
    {
        "id": "fake-prod-env",
        "path": Path("deception/honey-files/prod_backup_access.env"),
    },
    {
        "id": "fake-ssh-key",
        "path": Path("deception/honey-files/id_rsa_prod_backup"),
    },
    {
        "id": "fake-admin-doc",
        "path": Path("deception/fake-docs/prod-recovery-plan.md"),
    },
]

items = []

for target in targets:
    path = target["path"]
    exists = path.exists()
    text = path.read_text(errors="ignore") if exists else ""
    placeholder = "CANARY_TOKEN_PLACEHOLDER" in text
    armed = exists and not placeholder

    items.append({
        "id": target["id"],
        "path": str(path),
        "exists": exists,
        "placeholder": placeholder,
        "armed": armed,
    })

payload = {
    "summary": {
        "total": len(items),
        "armed": sum(1 for item in items if item["armed"]),
        "placeholders": sum(1 for item in items if item["placeholder"]),
        "missing": sum(1 for item in items if not item["exists"]),
    },
    "canaries": items,
}

print(json.dumps(payload, indent=2))
PY
