#!/usr/bin/env bash
set -euo pipefail

python3 - <<'PY'
import json, os, subprocess
from pathlib import Path

SENSITIVE_PORTS = {22, 5000, 5678, 7000, 9090, 9443}

# The CI entries describe GitHub's hosted runner image, so they must never apply to a
# machine you operate, including a self-hosted runner.
def allowlist_paths():
    # The .mirrorwall.local file is gitignored: entries that describe only this machine.
    paths = [Path("inventory/allowed-listeners.yaml"), Path(".mirrorwall.local/allowed-listeners.yaml")]
    if os.environ.get("GITHUB_ACTIONS") == "true" and os.environ.get("RUNNER_ENVIRONMENT") == "github-hosted":
        paths.append(Path("inventory/allowed-listeners.ci.yaml"))
    return paths

def load_allowlist():
    items = []
    for path in allowlist_paths():
        if not path.exists():
            continue
        current = None
        for raw in path.read_text().splitlines():
            s = raw.strip()
            if not s or s.startswith("#"):
                continue
            if s.startswith("- id:"):
                if current:
                    items.append(current)
                current = {"id": s.split(":", 1)[1].strip().strip('"')}
            elif current and ":" in s:
                k, v = s.split(":", 1)
                current[k.strip()] = v.strip().strip('"')
        if current:
            items.append(current)
    return items

def collect():
    out = subprocess.check_output(["python3", "scripts/collect-listeners.py"], text=True)
    return json.loads(out)

def base(listener):
    risk = "LOW"
    reason = "local or expected listener"
    if listener["bind"] == "wildcard":
        risk = "REVIEW"
        reason = "wildcard listener"
    if listener["port"] in SENSITIVE_PORTS:
        risk = "HIGH" if listener["bind"] == "wildcard" else "REVIEW"
        reason = "sensitive wildcard listener" if listener["bind"] == "wildcard" else "sensitive service port"
    if listener["bind"] == "loopback":
        risk = "LOW"
        reason = "loopback-only listener"
    return risk, reason

def match(listener, allowlist):
    for item in allowlist:
        process_ok = item.get("process") in {listener["process"], "*"}
        item_port = str(item.get("port", "")).strip()
        if item_port == "*":
            port_ok = True
        else:
            try:
                port_ok = int(item_port) == listener["port"]
            except ValueError:
                port_ok = False
        bind_ok = item.get("bind", listener["bind"]) in {listener["bind"], "*"}
        if process_ok and port_ok and bind_ok:
            return item
    return None

allowlist = load_allowlist()
findings = []

collected = collect()

for listener in collected["listeners"]:
    risk, reason = base(listener)
    allowed = False
    allowlist_id = None
    item = match(listener, allowlist)
    if item:
        allowed = True
        allowlist_id = item.get("id")
        risk = item.get("risk_override", risk)
        reason = "allowlisted: " + item.get("reason", "reviewed listener")

    findings.append({
        "risk": risk,
        "reason": reason,
        "allowed": allowed,
        "allowlist_id": allowlist_id,
        "process": listener["process"],
        "pid": listener["pid"],
        "port": listener["port"],
        "bind": listener["bind"],
        "raw": listener["raw"],
    })

summary = {
    "high": sum(1 for x in findings if x["risk"] == "HIGH"),
    "review": sum(1 for x in findings if x["risk"] == "REVIEW"),
    "low": sum(1 for x in findings if x["risk"] == "LOW"),
    "allowed": sum(1 for x in findings if x["allowed"]),
    "unreviewed_high": sum(1 for x in findings if x["risk"] == "HIGH" and not x["allowed"]),
    "unreviewed_review": sum(1 for x in findings if x["risk"] == "REVIEW" and not x["allowed"]),
    "total": len(findings),
}

print(json.dumps({"summary": summary, "coverage": collected["coverage"], "findings": findings}, indent=2))
PY
