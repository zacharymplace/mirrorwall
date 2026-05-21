# Allowed Listeners

`inventory/allowed-listeners.yaml` records reviewed listeners that are expected to bind to a specific port and interface pattern.

Allowed does not mean safe forever. It means reviewed.

Unknown wildcard listeners remain review/high. Allowed listeners remain visible, but risk scoring focuses on unreviewed findings.

## Wildcard Ports

Use `port: "*"` only for reviewed system processes whose listener port changes across sessions.

Example:

```yaml
- id: macos-rapportd-continuity
  process: rapportd
  port: "*"
  bind: wildcard
  risk_override: REVIEW
  reason: "Reviewed macOS continuity listener with variable port."
  expires: "2026-08-20"
```

Wildcard port allowlists should have short expirations and clear reasons.

## Local Canary Overlays

Use `./bin/mirrorwall canary:overlay:init` to create ignored local files under `.mirrorwall.local/`.

These files can contain real canary token values without committing them to Git.
