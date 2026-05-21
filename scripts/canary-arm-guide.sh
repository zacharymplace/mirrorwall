#!/usr/bin/env bash
set -euo pipefail

cat <<'GUIDE'
== Mirrorwall Canary Arm Guide ==

Goal:
Arm local canary overlays without committing real token values.

1. Confirm local overlays exist:
   ./bin/mirrorwall canary:overlay:check

2. Open the local production env overlay:
   $EDITOR .mirrorwall.local/prod_backup_access.env

3. Replace every CANARY_TOKEN_PLACEHOLDER value with real generated canary token values.

4. Open the local fake SSH key overlay:
   $EDITOR .mirrorwall.local/id_rsa_prod_backup

5. Replace CANARY_TOKEN_PLACEHOLDER_FAKE_KEY_DO_NOT_USE with a real generated canary marker/key body.

6. Confirm overlays are armed:
   ./bin/mirrorwall canary:status
   ./bin/mirrorwall canary:overlay:check
   ./bin/mirrorwall risk:summary

Safety:
- Do not paste real canary tokens into committed files.
- Keep real tokens only under .mirrorwall.local/.
- .mirrorwall.local/ is ignored by Git.
GUIDE
