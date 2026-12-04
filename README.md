# Mirrorwall

Ethical active-defense and deception control plane for a self-hosted network.

Mirrorwall is designed to:

- inventory assets
- map exposures
- place canaries
- route suspicious behavior toward harmless decoys
- preserve evidence
- support safe containment and recovery

Mirrorwall does not retaliate, deanonymize people, hack back, or deploy harmful payloads.

## CLI

Run from the repo root:

```bash
./bin/mirrorwall status
./bin/mirrorwall status --json
./bin/mirrorwall audit
./bin/mirrorwall audit:files
./bin/mirrorwall canary:status
./bin/mirrorwall canary:template
./bin/mirrorwall canary:overlay:init
./bin/mirrorwall canary:overlay:check
./bin/mirrorwall canary:arm:guide
./bin/mirrorwall service-decoy:template
./bin/mirrorwall service-decoy:deploy:guide
./bin/mirrorwall service-decoy:status
./bin/mirrorwall audit:all
./bin/mirrorwall exposure:classify
./bin/mirrorwall exposure:json
./bin/mirrorwall listener:owner <port>
./bin/mirrorwall allowlist:expired
./bin/mirrorwall risk
./bin/mirrorwall risk:explain
./bin/mirrorwall risk:summary
./bin/mirrorwall risk:top
./bin/mirrorwall risk:gate [MAX_SCORE]
./bin/mirrorwall risk:gate-json [MAX_SCORE]
./bin/mirrorwall review:log
./bin/mirrorwall review:open
./bin/mirrorwall review:clear
./bin/mirrorwall incident new
./bin/mirrorwall lockdown
./bin/mirrorwall validate
./bin/mirrorwall release:checkpoint
./bin/mirrorwall release:ready
./bin/mirrorwall release:summary
./bin/mirrorwall ci:artifacts:check [RUN_ID]
./bin/mirrorwall doctor
./bin/mirrorwall doctor:json
./bin/mirrorwall baseline:local
./bin/mirrorwall baseline:save
./bin/mirrorwall baseline:latest
./bin/mirrorwall baseline:json
./bin/mirrorwall baseline:save-json
./bin/mirrorwall baseline:diff
./bin/mirrorwall baseline:diff-json
./bin/mirrorwall baseline:health
./bin/mirrorwall baseline:health-json
./bin/mirrorwall baseline:health-gate
```

The CLI is intentionally local-first in v0.2. It reads inventory files, runs audit scripts, creates incident snapshots, and avoids automated destructive actions.

## Allowlisted Exposure

Reviewed listeners can be recorded in:

```bash
inventory/allowed-listeners.yaml
```

Entries that describe only your own machine go in the gitignored
`.mirrorwall.local/allowed-listeners.yaml` instead (see [Allowed Listeners](docs/allowed-listeners.md)).

Mirrorwall distinguishes allowed exposure from unreviewed exposure. Allowed listeners are still visible, but risk scoring focuses on unreviewed findings.

## Listener Coverage

The exposure scan merges two views, neither of which needs sudo: `lsof` for your
own processes, and `netstat` (macOS) or `ss` (Linux) for every listening TCP
socket, including those owned by root and other accounts. `exposure:json` reports
this under `coverage`. If `complete` is `false`, treat a low score with suspicion:
some listeners were not visible. On macOS, run the scan through `bin/mirrorwall`:
calling a script directly can put `netstat` underneath a Homebrew shell or Python,
where it returns nothing. On Linux, `ss` does not name other users'
processes without elevated rights, so they appear as `unknown`.

## Stability Notes

- [v0.6 Stability Note](docs/v0.6-stability.md)
- [v0.7 Planning](docs/v0.7-planning.md)
