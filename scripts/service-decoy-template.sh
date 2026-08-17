#!/usr/bin/env bash
set -euo pipefail

cat <<'TEMPLATE'
== Mirrorwall Service Decoy Artifact Layout ==

Unlike deception/honey-files/, there is no placeholder-to-real-secret arming
step here. The service decoy artifact is deployable as committed -- nothing
needs to be pasted into a local overlay before deploying.

deception/honey-services/
  Dockerfile              Shared image, python:3.12-alpine, stdlib only
  server.py               Shared decoy HTTP server (reads DECOY_ID/DECOY_TITLE/
                           DECOY_PORT/DECOY_LOG_PATH from env)
  docker-compose.yml       Instantiates all 4 decoys from the shared image
  pages/
    fake-grafana.html
    fake-prometheus.html
    fake-portainer.html
    fake-n8n.html

Each decoy in docker-compose.yml maps to one of inventory/services.yaml's
mirror_asset ids:

  grafana    -> fake-grafana    (container port 3000, host 13000)
  prometheus -> fake-prometheus (container port 9090, host 19090)
  portainer  -> fake-portainer  (container port 9443, host 19443)
  n8n        -> fake-n8n        (container port 5678, host 15678)

Host ports are placeholders offset from the real ports in
inventory/ports.yaml. Reconcile them against actual sentra-core port usage
before deploying.

Each decoy logs one JSON line per request (timestamp, method, path, source
IP, user agent, and any submitted form fields) to /data/access.jsonl inside
its container, bind-mounted to ./logs/<id>/ next to the compose file.

Next: ./bin/mirrorwall service-decoy:deploy:guide
TEMPLATE
