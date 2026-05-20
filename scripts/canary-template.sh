#!/usr/bin/env bash
set -euo pipefail

cat <<'TEMPLATE'
== Mirrorwall Canary Token Placement Template ==

Do not paste real canary tokens into Git-tracked files unless you intentionally want them versioned.

Recommended safe flow:
1. Generate real canary tokens externally.
2. Copy the target honey file to a local ignored overlay.
3. Paste real tokens into the local ignored overlay.
4. Keep committed files as placeholders/templates.

Recommended local ignored files:
- .mirrorwall.local/prod_backup_access.env
- .mirrorwall.local/id_rsa_prod_backup

Token placement map:

1. Fake production environment file
   Template:
   deception/honey-files/prod_backup_access.env

   Local armed copy:
   .mirrorwall.local/prod_backup_access.env

   Replace these fields:
   PROD_DB_PASSWORD=CANARY_TOKEN_PLACEHOLDER
   AWS_ACCESS_KEY_ID=CANARY_TOKEN_PLACEHOLDER
   AWS_SECRET_ACCESS_KEY=CANARY_TOKEN_PLACEHOLDER

2. Fake SSH private key
   Template:
   deception/honey-files/id_rsa_prod_backup

   Local armed copy:
   .mirrorwall.local/id_rsa_prod_backup

   Replace this body:
   CANARY_TOKEN_PLACEHOLDER_FAKE_KEY_DO_NOT_USE

3. Fake admin document
   Template:
   deception/fake-docs/prod-recovery-plan.md

   Status:
   Already considered armed if it contains no placeholder string.
TEMPLATE
