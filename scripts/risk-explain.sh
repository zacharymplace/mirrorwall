#!/usr/bin/env bash
set -euo pipefail

python3 - <<'PY'
import json
import subprocess
from pathlib import Path

def run_json(cmd):
    try:
        out = subprocess.check_output(cmd, stderr=subprocess.DEVNULL, text=True)
        return json.loads(out)
    except Exception:
        return {}

exposure = run_json(["./bin/mirrorwall", "exposure:json"])
risk = run_json(["./bin/mirrorwall", "risk"])

findings = exposure.get("findings", [])
drivers = risk.get("drivers", {})

items = []

for finding in findings:
    if finding.get("risk") == "HIGH":
        items.append({
            "priority": 1,
            "category": "high_exposure",
            "title": "Review sensitive wildcard listener",
            "reason": finding.get("reason", "high exposure"),
            "evidence": finding.get("raw", ""),
            "recommended_action": "Confirm whether this listener must bind to all interfaces. Prefer loopback, Tailscale-only, or firewall-restricted access."
        })

for finding in findings:
    if finding.get("risk") == "REVIEW":
        items.append({
            "priority": 2,
            "category": "review_exposure",
            "title": "Review wildcard listener",
            "reason": finding.get("reason", "review exposure"),
            "evidence": finding.get("raw", ""),
            "recommended_action": "Identify the owning app and decide whether LAN-wide exposure is expected."
        })

if int(drivers.get("canary_placeholders", 0)) > 0:
    items.append({
        "priority": 3,
        "category": "canary_placeholders",
        "title": "Replace placeholder canary values",
        "reason": f"{drivers.get('canary_placeholders')} honey file(s) still contain placeholder values.",
        "evidence": "deception/honey-files/",
        "recommended_action": "Replace placeholders with real canary tokens before treating the deception layer as armed."
    })

if int(drivers.get("recent_incidents", 0)) > 0:
    items.append({
        "priority": 4,
        "category": "incident_review",
        "title": "Review recent incident folders",
        "reason": f"{drivers.get('recent_incidents')} incident folder(s) exist.",
        "evidence": "incidents/",
        "recommended_action": "Review snapshots, document lessons, and close or escalate each incident."
    })

items = sorted(items, key=lambda x: x["priority"])

payload = {
    "risk": risk,
    "review_order": items,
    "top_recommended_action": items[0]["recommended_action"] if items else "No immediate review items found."
}

print(json.dumps(payload, indent=2))
PY
