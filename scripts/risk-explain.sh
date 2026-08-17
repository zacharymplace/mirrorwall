#!/usr/bin/env bash
set -euo pipefail

python3 - <<'PY'
import json
import re
import subprocess
from pathlib import Path

def run_json(cmd):
    try:
        out = subprocess.check_output(cmd, stderr=subprocess.DEVNULL, text=True)
        return json.loads(out)
    except Exception:
        return {}

def listener_key(raw):
    # lsof-ish shape:
    # COMMAND PID USER ... TCP *:7000 (LISTEN)
    parts = raw.split()
    command = parts[0] if len(parts) > 0 else "unknown"
    pid = parts[1] if len(parts) > 1 else "unknown"

    port_match = re.search(r":(\d+)\s+\(LISTEN\)", raw)
    port = port_match.group(1) if port_match else "unknown"

    # Group IPv4/IPv6 entries for same command/pid/port.
    return f"{command}:{pid}:{port}"

def summarize_evidence(group):
    raws = [item.get("raw", "") for item in group]
    first = raws[0] if raws else ""
    families = []
    if any("IPv4" in raw for raw in raws):
        families.append("IPv4")
    if any("IPv6" in raw for raw in raws):
        families.append("IPv6")

    return {
        "primary": first,
        "listener_count": len(raws),
        "address_families": families,
        "raw_entries": raws,
    }

exposure = run_json(["./bin/mirrorwall", "exposure:json"])
risk = run_json(["./bin/mirrorwall", "risk"])

findings = exposure.get("findings", [])
drivers = risk.get("drivers", {})

def active_incident_count():
    root = Path("incidents")
    ignored = {"archive", "closed"}
    if not root.exists():
        return 0
    return sum(1 for p in root.iterdir() if p.is_dir() and p.name not in ignored)


groups = {}
for finding in findings:
    if finding.get("risk") not in {"HIGH", "REVIEW"}:
        continue
    if finding.get("allowed"):
        continue
    key = listener_key(finding.get("raw", ""))
    groups.setdefault(key, []).append(finding)

items = []

for key, group in groups.items():
    highest = "HIGH" if any(item.get("risk") == "HIGH" for item in group) else "REVIEW"
    example = group[0]
    evidence = summarize_evidence(group)

    if highest == "HIGH":
        items.append({
            "priority": 1,
            "category": "high_exposure",
            "title": "Review sensitive wildcard listener",
            "reason": example.get("reason", "high exposure"),
            "group_key": key,
            "evidence": evidence,
            "recommended_action": "Confirm whether this listener must bind to all interfaces. Prefer loopback, Tailscale-only, or firewall-restricted access."
        })
    else:
        items.append({
            "priority": 2,
            "category": "review_exposure",
            "title": "Review wildcard listener",
            "reason": example.get("reason", "review exposure"),
            "group_key": key,
            "evidence": evidence,
            "recommended_action": "Identify the owning app and decide whether LAN-wide exposure is expected."
        })

allowlist_expiry = run_json(["./bin/mirrorwall", "allowlist:expired"])
expired_listeners = allowlist_expiry.get("expired", [])
expiring_listeners = allowlist_expiry.get("expiring_soon", [])

if expired_listeners:
    ids = [item.get("id", "unknown") for item in expired_listeners]
    items.append({
        "priority": 3,
        "category": "expired_allowlist",
        "title": "Re-review expired allowlist entries",
        "reason": f"{len(expired_listeners)} allowlisted listener(s) passed their review expiry date.",
        "group_key": "expired_allowlist",
        "evidence": {
            "primary": ", ".join(ids),
            "listener_count": len(ids),
            "address_families": [],
            "raw_entries": ids
        },
        "recommended_action": "Re-review each listener in inventory/allowed-listeners.yaml and update its expires date, or remove the entry if it's no longer allowed."
    })

unarmed_canaries = int(drivers.get("unarmed_canaries", drivers.get("canary_placeholders", 0)))

if unarmed_canaries > 0:
    items.append({
        "priority": 4,
        "category": "unarmed_canaries",
        "title": "Arm local canary overlays",
        "reason": f"{unarmed_canaries} canary file(s) are not armed yet.",
        "group_key": "unarmed_canaries",
        "evidence": {
            "primary": ".mirrorwall.local/",
            "listener_count": 0,
            "address_families": [],
            "raw_entries": []
        },
        "recommended_action": "Paste real canary token values into the local ignored overlays, then run ./bin/mirrorwall canary:status."
    })

if expiring_listeners:
    ids = [item.get("id", "unknown") for item in expiring_listeners]
    items.append({
        "priority": 5,
        "category": "expiring_allowlist",
        "title": "Allowlist entries expiring soon",
        "reason": f"{len(expiring_listeners)} allowlisted listener(s) expire within 14 days.",
        "group_key": "expiring_allowlist",
        "evidence": {
            "primary": ", ".join(ids),
            "listener_count": len(ids),
            "address_families": [],
            "raw_entries": ids
        },
        "recommended_action": "Re-review before the expiry date so the listener doesn't silently fall out of the allowlist."
    })

recent_incidents = active_incident_count()

if recent_incidents > 0:
    items.append({
        "priority": 6,
        "category": "incident_review",
        "title": "Review recent incident folders",
        "reason": f"{recent_incidents} active incident folder(s) exist.",
        "group_key": "recent_incidents",
        "evidence": {
            "primary": "incidents/",
            "listener_count": 0,
            "address_families": [],
            "raw_entries": []
        },
        "recommended_action": "Review snapshots, document lessons, and close or escalate each incident."
    })

items = sorted(items, key=lambda x: (x["priority"], x["group_key"]))

payload = {
    "risk": risk,
    "review_order": items,
    "review_item_count": len(items),
    "top_recommended_action": items[0]["recommended_action"] if items else "No immediate review items found."
}

print(json.dumps(payload, indent=2))
PY
