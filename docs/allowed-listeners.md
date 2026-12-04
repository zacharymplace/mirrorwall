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

## CI-Only Entries

`inventory/allowed-listeners.ci.yaml` covers listeners that belong to GitHub's hosted
runner image, such as its SSH service. It is read only when `GITHUB_ACTIONS` is `true`
and `RUNNER_ENVIRONMENT` is `github-hosted`, so it never approves anything on your own
machines or on a self-hosted runner. Its entries expire and need review like any other.

## Local-Only Entries

`.mirrorwall.local/allowed-listeners.yaml` holds reviewed listeners that describe only
your own machine, such as the software you chose to install. It is gitignored, so those
entries are never published. It uses the same `allowed_listeners:` format, is read on top
of the committed allowlist, and its entries expire and need review like any other. A
fresh clone or CI checkout does not have it, and scoring there ignores nothing it lists.

## Local Canary Overlays

Use `./bin/mirrorwall canary:overlay:init` to create ignored local files under `.mirrorwall.local/`.

These files can contain real canary token values without committing them to Git.
