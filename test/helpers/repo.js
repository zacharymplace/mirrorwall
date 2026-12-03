const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");
const { execFileSync } = require("node:child_process");

const REPO_ROOT = path.resolve(__dirname, "..", "..");

function createFixtureRepo() {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "mirrorwall-test-"));
  fs.symlinkSync(path.join(REPO_ROOT, "bin"), path.join(dir, "bin"));
  fs.symlinkSync(path.join(REPO_ROOT, "scripts"), path.join(dir, "scripts"));
  return dir;
}

function writeFile(cwd, relativePath, contents) {
  const target = path.join(cwd, relativePath);
  fs.mkdirSync(path.dirname(target), { recursive: true });
  fs.writeFileSync(target, contents);
}

function runMirrorwall(cwd, args, env = {}) {
  return execFileSync(path.join(cwd, "bin", "mirrorwall"), args, {
    cwd,
    encoding: "utf8",
    env: { ...process.env, ...env },
  });
}

function isoDatePlusDays(days) {
  const d = new Date();
  d.setUTCDate(d.getUTCDate() + days);
  return d.toISOString().slice(0, 10);
}

module.exports = { REPO_ROOT, createFixtureRepo, writeFile, runMirrorwall, isoDatePlusDays };
