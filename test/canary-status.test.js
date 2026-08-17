const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");

const { createFixtureRepo, writeFile, runMirrorwall } = require("./helpers/repo");

function seedTemplates(cwd) {
  writeFile(cwd, "deception/honey-files/prod_backup_access.env", "CANARY_TOKEN_PLACEHOLDER\n");
  writeFile(cwd, "deception/honey-files/id_rsa_prod_backup", "CANARY_TOKEN_PLACEHOLDER\n");
  writeFile(cwd, "deception/fake-docs/prod-recovery-plan.md", "# Recovery\nCANARY_TOKEN_PLACEHOLDER\n");
}

test("canary:status reports nothing armed when only unarmed placeholder templates exist", () => {
  const cwd = createFixtureRepo();
  seedTemplates(cwd);

  const payload = JSON.parse(runMirrorwall(cwd, ["canary:status"]));

  assert.equal(payload.summary.total, 3);
  assert.equal(payload.summary.armed, 0);
  assert.equal(payload.summary.template_placeholders, 3);
  assert.equal(payload.summary.missing_overlays, 2);

  fs.rmSync(cwd, { recursive: true, force: true });
});

test("canary:status counts a canary armed once its local overlay replaces the placeholder", () => {
  const cwd = createFixtureRepo();
  seedTemplates(cwd);

  writeFile(cwd, ".mirrorwall.local/prod_backup_access.env", "REAL_LOOKING_SECRET=abc123\n");
  writeFile(cwd, ".mirrorwall.local/id_rsa_prod_backup", "-----BEGIN OPENSSH PRIVATE KEY-----\nfake\n-----END OPENSSH PRIVATE KEY-----\n");

  const payload = JSON.parse(runMirrorwall(cwd, ["canary:status"]));

  assert.equal(payload.summary.armed, 2);
  const armedIds = payload.canaries.filter((c) => c.armed).map((c) => c.id).sort();
  assert.deepEqual(armedIds, ["fake-prod-env", "fake-ssh-key"]);

  const adminDoc = payload.canaries.find((c) => c.id === "fake-admin-doc");
  assert.equal(adminDoc.armed, false, "fake-admin-doc has no overlay and its template is still a placeholder");

  fs.rmSync(cwd, { recursive: true, force: true });
});
