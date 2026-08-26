const fs = require("fs");
const path = require("path");

const atlasRoot = process.env.ATLAS_ROOT || "../atlas";
const exportDir = path.join(atlasRoot, "dist/atlas");
const outputDir = "atlas";

const required = [
  "index.json",
  "status.json",
  "repos.json",
  "timeline.json",
  "relationships.json",
  "relationships.md",
  "reason.json",
  "reason.md",
  "manifest.json"
];

if (!fs.existsSync(exportDir)) {
  throw new Error(`Missing Atlas export directory: ${exportDir}. Run npm run atlas:export in ${atlasRoot} first.`);
}

fs.mkdirSync(outputDir, { recursive: true });

for (const file of required) {
  const source = path.join(exportDir, file);
  if (!fs.existsSync(source)) {
    throw new Error(`Missing Atlas export file: ${source}`);
  }
  fs.copyFileSync(source, path.join(outputDir, file));
}

const imported = {
  imported_at: new Date().toISOString(),
  atlas_root: path.resolve(atlasRoot),
  files: required.map((file) => path.join(outputDir, file))
};

fs.writeFileSync(path.join(outputDir, "import.json"), JSON.stringify(imported, null, 2) + "\n");

console.log(JSON.stringify({ ok: true, imported }, null, 2));
