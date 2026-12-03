#!/usr/bin/env bash
set -euo pipefail

echo "== Mirrorwall Exposure Classification =="
echo

tmp_json="$(mktemp)"
trap 'rm -f "$tmp_json"' EXIT

./bin/mirrorwall exposure:json > "$tmp_json"

python3 - "$tmp_json" <<'PY'
import json, sys
from pathlib import Path

data = json.loads(Path(sys.argv[1]).read_text())

for warning in data.get("coverage", {}).get("warnings", []):
    print(f"WARNING: {warning}")

for item in data.get("findings", []):
    marker = " ALLOWED" if item.get("allowed") else ""
    allowlist = f" [{item.get('allowlist_id')}]" if item.get("allowlist_id") else ""
    print(f"[{item.get('risk')}{marker}] {item.get('reason')}{allowlist}")
    print(f"      process={item.get('process')} pid={item.get('pid')} port={item.get('port')} bind={item.get('bind')}")
    print(f"      {item.get('raw')}")
PY
