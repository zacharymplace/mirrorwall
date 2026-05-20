#!/usr/bin/env bash
set -euo pipefail

cat <<'MSG'
Mirrorwall lockdown is intentionally manual in v0.1.

Recommended safe actions:

1. Disconnect or isolate affected host.
2. Preserve logs before wiping anything.
3. Rotate adjacent credentials.
4. Stop exposed services.
5. Restore only from known-good baseline.
6. Create an incident record.

Do not retaliate or interact with attacker infrastructure.
MSG
