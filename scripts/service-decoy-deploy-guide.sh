#!/usr/bin/env bash
set -euo pipefail

cat <<'GUIDE'
== Mirrorwall Service Decoy Deploy Guide ==

Goal:
Deploy the 4 service decoys on sentra-core, next to the real services they
mirror. Mirrorwall has no remote-exec capability -- every step below is
manual, run by you on your own machines.

1. Confirm the local artifact is complete:
   ./bin/mirrorwall service-decoy:status

2. Reconcile ports before deploying:
   Compare deception/honey-services/docker-compose.yml's host port mappings
   (13000/19090/19443/15678) against inventory/ports.yaml and
   inventory/services.yaml's real listener ports (3000/9090/9443/5678) plus
   whatever else is already bound on sentra-core. Edit the compose file if
   any of the placeholder ports collide.

3. Copy the artifact to sentra-core:
   rsync -a deception/honey-services/ sentra-core:/path/to/honey-services/
   (or scp -r, or however you already move files to that host)

4. Restrict exposure BEFORE bringing the stack up:
   docker-compose.yml's `ports:` mappings publish to all interfaces
   (0.0.0.0) by default. That is NOT Tailscale-only, and is exactly the kind
   of exposure this whole tool exists to avoid. Before `docker compose up`,
   either:
     - bind published ports to sentra-core's tailscale0 interface
       (e.g. "100.x.y.z:13000:3000" instead of "13000:3000"), or
     - restrict the host ports via ufw/iptables to the Tailscale subnet only.
   Do not skip this step.

5. Build and start:
   cd /path/to/honey-services
   docker compose up -d --build

6. Verify manually on sentra-core:
   docker compose ps
   curl -s -o /dev/null -w '%{http_code}\n' http://localhost:13000/
   tail -f logs/fake-grafana/access.jsonl   (repeat per decoy)

7. Ongoing review:
   These logs live only on sentra-core. Mirrorwall cannot fetch them back --
   there is no remote-exec anywhere in this CLI, and none is planned here.
   ./bin/mirrorwall service-decoy:status only ever reflects whether the local
   artifact in this repo is complete; it never confirms the decoys are
   actually running or reachable. Periodic manual checks on sentra-core are
   the operator's responsibility -- treat this the same as any other
   external service you run.

If a decoy fires:
   Follow playbooks/canary-fired.md, same as any other canary.
GUIDE
