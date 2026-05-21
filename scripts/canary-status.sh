#!/usr/bin/env bash
set -euo pipefail

python3 - <<'PY'
import json
from pathlib import Path

targets = [
    {
        "id": "fake-prod-env",
        "template_path": Path("deception/honey-files/prod_backup_access.env"),
        "overlay_path": Path(".mirrorwall.local/prod_backup_access.env"),
    },
    {
        "id": "fake-ssh-key",
        "template_path": Path("deception/honey-files/id_rsa_prod_backup"),
        "overlay_path": Path(".mirrorwall.local/id_rsa_prod_backup"),
    },
    {
        "id": "fake-admin-doc",
        "template_path": Path("deception/fake-docs/prod-recovery-plan.md"),
        "overlay_path": None,
    },
]

items = []

for target in targets:
    template = target["template_path"]
    overlay = target["overlay_path"]

    template_exists = template.exists()
    template_text = template.read_text(errors="ignore") if template_exists else ""
    template_placeholder = "CANARY_TOKEN_PLACEHOLDER" in template_text

    overlay_exists = overlay.exists() if overlay else False
    overlay_text = overlay.read_text(errors="ignore") if overlay_exists else ""
    overlay_placeholder = "CANARY_TOKEN_PLACEHOLDER" in overlay_text

    armed = False
    armed_source = None

    if overlay_exists and not overlay_placeholder:
        armed = True
        armed_source = "local_overlay"
    elif template_exists and not template_placeholder:
        armed = True
        armed_source = "template"

    items.append({
        "id": target["id"],
        "template_path": str(template),
        "overlay_path": str(overlay) if overlay else None,
        "template_exists": template_exists,
        "template_placeholder": template_placeholder,
        "overlay_exists": overlay_exists,
        "overlay_placeholder": overlay_placeholder if overlay else None,
        "armed": armed,
        "armed_source": armed_source,
    })

payload = {
    "summary": {
        "total": len(items),
        "armed": sum(1 for item in items if item["armed"]),
        "template_placeholders": sum(1 for item in items if item["template_placeholder"]),
        "overlay_placeholders": sum(1 for item in items if item["overlay_placeholder"]),
        "missing_templates": sum(1 for item in items if not item["template_exists"]),
        "missing_overlays": sum(1 for item in items if item["overlay_path"] and not item["overlay_exists"]),
    },
    "canaries": items,
}

print(json.dumps(payload, indent=2))
PY
