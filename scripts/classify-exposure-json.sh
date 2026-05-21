#!/usr/bin/env bash
set -euo pipefail

python3 - <<'PY'
import json, re, subprocess
from pathlib import Path

SENSITIVE_PORTS = {22, 5000, 5678, 7000, 9090, 9443}
ALLOWLIST_PATH = Path("inventory/allowed-listeners.yaml")

def load_allowlist():
    items = []
    current = None
    if not ALLOWLIST_PATH.exists():
        return items
    for raw in ALLOWLIST_PATH.read_text().splitlines():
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

def get_lines():
    try:
        out = subprocess.check_output(["lsof", "-nP", "-iTCP", "-sTCP:LISTEN"], stderr=subprocess.DEVNULL, text=True)
        return out.splitlines()[1:]
    except Exception:
        try:
            out = subprocess.check_output(["ss", "-tulpen"], stderr=subprocess.DEVNULL, text=True)
            return out.splitlines()[1:]
        except Exception:
            return []

def parse(raw):
    parts = raw.split()
    process = parts[0] if parts else "unknown"
    pid = parts[1] if len(parts) > 1 else "unknown"
    m = re.search(r":(\d+)\s+\(LISTEN\)", raw) or re.search(r":(\d+)\b", raw)
    port = int(m.group(1)) if m else None
    loopback = "127.0.0.1:" in raw or "[::1]:" in raw or "localhost:" in raw
    wildcard = "TCP *:" in raw or "TCP [::]:" in raw or "0.0.0.0:" in raw or "*:" in raw
    bind = "loopback" if loopback else "wildcard" if wildcard else "specific"
    return {"process": process, "pid": pid, "port": port, "bind": bind, "raw": raw}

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

for raw in get_lines():
    if not raw.strip():
        continue
    listener = parse(raw)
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

print(json.dumps({"summary": summary, "findings": findings}, indent=2))
PY
