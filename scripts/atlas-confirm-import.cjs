const fs = require("fs");
const path = require("path");
const { execFileSync } = require("child_process");

const atlasRoot = process.env.ATLAS_ROOT || "../atlas";
const importPath = "atlas/import.json";
const statusPath = "atlas/status.json";

if (!fs.existsSync(importPath)) {
  throw new Error(`Missing Atlas import manifest: ${importPath}. Run npm run atlas:import first.`);
}

if (!fs.existsSync(statusPath)) {
  throw new Error(`Missing imported Atlas status: ${statusPath}. Run npm run atlas:import first.`);
}

const atlasStatus = JSON.parse(fs.readFileSync(statusPath, "utf8"));
const atlasHead = atlasStatus.repo_health?.head ?? "unknown";
const atlasBranch = atlasStatus.repo_health?.branch ?? "unknown";
const mirrorwallHead = execFileSync("git", ["rev-parse", "HEAD"], { encoding: "utf8" }).trim();
const now = new Date().toISOString();

// Real, live exposure snapshot at confirmation time - not fixture data.
const mirrorwallStatus = JSON.parse(
  execFileSync("./bin/mirrorwall", ["status", "--json"], { encoding: "utf8" })
);

const claimsDir = path.join(atlasRoot, "atlas/claims");
fs.mkdirSync(claimsDir, { recursive: true });
const claimFile = path.join(claimsDir, "mirrorwall-import-confirmation.json");

let createdAt = now;
if (fs.existsSync(claimFile)) {
  const existing = JSON.parse(fs.readFileSync(claimFile, "utf8"));
  createdAt = existing.created_at ?? now;
}

const claim = {
  id: "claim_mirrorwall_import_confirmed",
  title: "Mirrorwall confirmed Atlas import",
  claim: `Mirrorwall imported Atlas's export (generated ${atlasStatus.generated_at}, atlas@${atlasBranch}@${atlasHead}) and verified it at mirrorwall@${mirrorwallHead} on ${now}. Live risk score at confirmation time: ${mirrorwallStatus.risk.score} (${mirrorwallStatus.risk.level}), ${mirrorwallStatus.exposure_summary.high} high-severity exposure(s).`,
  created_at: createdAt,
  updated_at: now,
  source: "mirrorwall-atlas-confirm-import",
  confidence: 1,
  status: "verified",
  tags: ["mirrorwall", "atlas", "integration", "round-trip"],
  evidence: {
    atlas_head: atlasHead,
    atlas_branch: atlasBranch,
    atlas_export_generated_at: atlasStatus.generated_at,
    mirrorwall_head: mirrorwallHead,
    mirrorwall_risk_score: mirrorwallStatus.risk.score,
    mirrorwall_risk_level: mirrorwallStatus.risk.level,
    mirrorwall_high_exposures: mirrorwallStatus.exposure_summary.high,
    confirmed_at: now
  }
};

fs.writeFileSync(claimFile, JSON.stringify(claim, null, 2) + "\n");

const sync = process.argv.includes("--sync");

if (sync) {
  execFileSync("npm", ["run", "atlas:validate"], { cwd: atlasRoot, stdio: "inherit" });
  execFileSync("npm", ["run", "atlas:index"], { cwd: atlasRoot, stdio: "inherit" });
}

console.log(JSON.stringify({ ok: true, path: claimFile, synced: sync, claim }, null, 2));
