const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");

const { createFixtureRepo, writeFile, runMirrorwall, isoDatePlusDays } = require("./helpers/repo");

test("allowlist:expired classifies expired, expiring-soon, valid, and missing-expiry entries", () => {
  const cwd = createFixtureRepo();

  writeFile(
    cwd,
    "inventory/allowed-listeners.yaml",
    `allowed_listeners:
  - id: expired-listener
    process: foo
    port: "1111"
    bind: wildcard
    risk_override: REVIEW
    reason: "past due"
    expires: "2000-01-01"

  - id: expiring-soon-listener
    process: bar
    port: "2222"
    bind: wildcard
    risk_override: REVIEW
    reason: "due soon"
    expires: "${isoDatePlusDays(5)}"

  - id: valid-listener
    process: baz
    port: "3333"
    bind: wildcard
    risk_override: REVIEW
    reason: "fine for a long time"
    expires: "2999-01-01"

  - id: no-expiry-listener
    process: qux
    port: "4444"
    bind: wildcard
    risk_override: REVIEW
    reason: "never reviewed with an expiry"
`
  );

  const output = runMirrorwall(cwd, ["allowlist:expired"]);
  const payload = JSON.parse(output);

  assert.equal(payload.summary.total_allowlisted, 4);
  assert.equal(payload.summary.expired, 1);
  assert.equal(payload.summary.expiring_soon, 1);
  assert.equal(payload.summary.missing_expiry, 1);

  assert.equal(payload.expired[0].id, "expired-listener");
  assert.ok(payload.expired[0].days_remaining < 0);

  assert.equal(payload.expiring_soon[0].id, "expiring-soon-listener");
  assert.ok(payload.expiring_soon[0].days_remaining >= 0 && payload.expiring_soon[0].days_remaining <= 14);

  assert.equal(payload.missing_expiry[0].id, "no-expiry-listener");

  fs.rmSync(cwd, { recursive: true, force: true });
});

test("allowlist:expired reports zeroes when the allowlist file is absent", () => {
  const cwd = createFixtureRepo();

  const output = runMirrorwall(cwd, ["allowlist:expired"]);
  const payload = JSON.parse(output);

  assert.deepEqual(payload.summary, {
    total_allowlisted: 0,
    expired: 0,
    expiring_soon: 0,
    missing_expiry: 0,
  });

  fs.rmSync(cwd, { recursive: true, force: true });
});
