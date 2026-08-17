const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");

const { createFixtureRepo, writeFile, runMirrorwall } = require("./helpers/repo");

function baseline(overrides = {}) {
  return JSON.stringify({
    generated_at: "2026-08-01T00:00:00Z",
    risk: { score: 0, level: "low" },
    exposure: {
      summary: { high: 0, review: 0, allowed: 0, unreviewed_high: 0, unreviewed_review: 0 },
    },
    canary_status: { summary: { armed: 2, overlay_placeholders: 1 } },
    allowlist_expiry: { summary: { expired: 0, expiring_soon: 0 } },
    ...overrides,
  });
}

test("baseline:diff-json reports only the fields that changed between the two most recent baselines", () => {
  const cwd = createFixtureRepo();

  writeFile(cwd, "baselines/local-baseline-20260101-000000.json", baseline());
  writeFile(
    cwd,
    "baselines/local-baseline-20260102-000000.json",
    baseline({
      risk: { score: 25, level: "guarded" },
      exposure: {
        summary: { high: 1, review: 0, allowed: 0, unreviewed_high: 1, unreviewed_review: 0 },
      },
      canary_status: { summary: { armed: 3, overlay_placeholders: 1 } },
    })
  );

  const payload = JSON.parse(runMirrorwall(cwd, ["baseline:diff-json"]));

  assert.equal(payload.change_count, 5);
  const byField = Object.fromEntries(payload.changes.map((c) => [c.field, c]));

  assert.deepEqual(byField.risk_score, { field: "risk_score", old: 0, new: 25 });
  assert.deepEqual(byField.risk_level, { field: "risk_level", old: "low", new: "guarded" });
  assert.deepEqual(byField.exposure_high, { field: "exposure_high", old: 0, new: 1 });
  assert.deepEqual(byField.unreviewed_high, { field: "unreviewed_high", old: 0, new: 1 });
  assert.deepEqual(byField.canaries_armed, { field: "canaries_armed", old: 2, new: 3 });

  fs.rmSync(cwd, { recursive: true, force: true });
});

test("baseline:diff-json asks for a second baseline when only one exists", () => {
  const cwd = createFixtureRepo();
  writeFile(cwd, "baselines/local-baseline-20260101-000000.json", baseline());

  const payload = JSON.parse(runMirrorwall(cwd, ["baseline:diff-json"]));

  assert.match(payload.error, /Need at least two/);

  fs.rmSync(cwd, { recursive: true, force: true });
});

test("baseline:diff-json reports no tracked changes when nothing moved", () => {
  const cwd = createFixtureRepo();

  writeFile(cwd, "baselines/local-baseline-20260101-000000.json", baseline());
  writeFile(cwd, "baselines/local-baseline-20260102-000000.json", baseline());

  const payload = JSON.parse(runMirrorwall(cwd, ["baseline:diff-json"]));

  assert.equal(payload.change_count, 0);
  assert.deepEqual(payload.changes, []);

  fs.rmSync(cwd, { recursive: true, force: true });
});
