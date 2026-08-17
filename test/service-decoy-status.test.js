const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");

const { createFixtureRepo, writeFile, runMirrorwall } = require("./helpers/repo");

// No test here attempts an actual `docker build` -- that needs Docker
// installed and is meant to run against sentra-core anyway. See the manual
// verification step in scripts/service-decoy-deploy-guide.sh.

const IDS = ["fake-grafana", "fake-prometheus", "fake-portainer", "fake-n8n"];

function seedComposeFile(cwd, ids) {
  const services = ids.map((id) => `  ${id}:\n    build: .\n`).join("");
  writeFile(cwd, "deception/honey-services/docker-compose.yml", `services:\n${services}`);
}

function seedArtifact(cwd) {
  writeFile(cwd, "deception/honey-services/Dockerfile", "FROM python:3.12-alpine\n");
  writeFile(cwd, "deception/honey-services/server.py", "# decoy server\n");
  seedComposeFile(cwd, IDS);
  for (const id of IDS) {
    writeFile(cwd, `deception/honey-services/pages/${id}.html`, `<html>${id}</html>\n`);
  }
}

test("service-decoy:status reports all 4 decoys ready when the artifact is complete", () => {
  const cwd = createFixtureRepo();
  seedArtifact(cwd);

  const payload = JSON.parse(runMirrorwall(cwd, ["service-decoy:status"]));

  assert.equal(payload.summary.total, 4);
  assert.equal(payload.summary.artifact_ready, 4);
  assert.equal(payload.summary.missing_pages, 0);
  assert.equal(payload.summary.missing_compose_service, 0);
  assert.deepEqual(payload.shared_files_missing, []);
  assert.equal(payload.remote_deployment_verified, false);

  fs.rmSync(cwd, { recursive: true, force: true });
});

test("service-decoy:status flips only the affected id when one page is missing", () => {
  const cwd = createFixtureRepo();
  seedArtifact(cwd);
  fs.rmSync(`${cwd}/deception/honey-services/pages/fake-n8n.html`);

  const payload = JSON.parse(runMirrorwall(cwd, ["service-decoy:status"]));

  assert.equal(payload.summary.artifact_ready, 3);
  assert.equal(payload.summary.missing_pages, 1);

  const byId = Object.fromEntries(payload.decoys.map((d) => [d.id, d]));
  assert.equal(byId["fake-n8n"].artifact_ready, false);
  assert.equal(byId["fake-n8n"].page_exists, false);
  assert.equal(byId["fake-grafana"].artifact_ready, true);
  assert.equal(byId["fake-prometheus"].artifact_ready, true);
  assert.equal(byId["fake-portainer"].artifact_ready, true);

  fs.rmSync(cwd, { recursive: true, force: true });
});

test("service-decoy:status flags a missing compose service block even when the page exists", () => {
  const cwd = createFixtureRepo();
  seedArtifact(cwd);
  seedComposeFile(cwd, IDS.filter((id) => id !== "fake-portainer"));

  const payload = JSON.parse(runMirrorwall(cwd, ["service-decoy:status"]));

  assert.equal(payload.summary.missing_compose_service, 1);
  const byId = Object.fromEntries(payload.decoys.map((d) => [d.id, d]));
  assert.equal(byId["fake-portainer"].compose_service_defined, false);
  assert.equal(byId["fake-portainer"].page_exists, true);
  assert.equal(byId["fake-portainer"].artifact_ready, false);

  fs.rmSync(cwd, { recursive: true, force: true });
});

test("service-decoy:status reports all missing when the artifact doesn't exist yet", () => {
  const cwd = createFixtureRepo();

  const payload = JSON.parse(runMirrorwall(cwd, ["service-decoy:status"]));

  assert.equal(payload.summary.artifact_ready, 0);
  assert.equal(payload.shared_files_missing.length, 3);

  fs.rmSync(cwd, { recursive: true, force: true });
});
