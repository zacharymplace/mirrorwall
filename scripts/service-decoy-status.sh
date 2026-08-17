#!/usr/bin/env bash
set -euo pipefail

python3 - <<'PY'
import json
import re
from pathlib import Path

base = Path("deception/honey-services")
shared_files = [
    base / "Dockerfile",
    base / "server.py",
    base / "docker-compose.yml",
]

ids = ["fake-grafana", "fake-prometheus", "fake-portainer", "fake-n8n"]

compose_text = ""
compose_path = base / "docker-compose.yml"
if compose_path.exists():
    compose_text = compose_path.read_text(errors="ignore")

shared_missing = [str(p) for p in shared_files if not p.exists()]

items = []
for decoy_id in ids:
    page_path = base / "pages" / f"{decoy_id}.html"
    page_exists = page_path.exists()
    compose_defined = bool(re.search(rf"^  {re.escape(decoy_id)}:\s*$", compose_text, re.MULTILINE))

    artifact_ready = page_exists and compose_defined and not shared_missing

    items.append({
        "id": decoy_id,
        "page_path": str(page_path),
        "page_exists": page_exists,
        "compose_service_defined": compose_defined,
        "artifact_ready": artifact_ready,
    })

payload = {
    "shared_files": [str(p) for p in shared_files],
    "shared_files_missing": shared_missing,
    "summary": {
        "total": len(items),
        "artifact_ready": sum(1 for item in items if item["artifact_ready"]),
        "missing_pages": sum(1 for item in items if not item["page_exists"]),
        "missing_compose_service": sum(1 for item in items if not item["compose_service_defined"]),
    },
    "decoys": items,
    "remote_deployment_verified": False,
    "note": "This reflects local artifact completeness only. Mirrorwall has no remote-exec capability and cannot confirm these decoys are actually deployed or running on sentra-core.",
}

print(json.dumps(payload, indent=2))
PY
