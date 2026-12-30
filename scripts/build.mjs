import { execSync } from "node:child_process";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const appRoot = path.resolve(__dirname, "..");
const bloodDir = path.join(appRoot, "blood-engine");
const binDir = path.join(appRoot, "bin");
const binPath = path.join(binDir, "siteforge");
const macAppMacOsDir = path.join(appRoot, "SiteForge.app", "Contents", "MacOS");
const macAppBinary = path.join(macAppMacOsDir, "SiteForge");

fs.mkdirSync(binDir, { recursive: true });
fs.mkdirSync(macAppMacOsDir, { recursive: true });

const bloodEnv = {
  ...process.env,
  PATH: `${process.env.HOME}/.blood/bin:${process.env.PATH || ""}`,
};

console.log("Building SiteForge native macOS desktop app...");
execSync("blood build -o ../SiteForge.app/Contents/MacOS/SiteForge", {
  cwd: bloodDir,
  env: bloodEnv,
  stdio: "inherit",
});

fs.copyFileSync(macAppBinary, binPath);
fs.chmodSync(binPath, 0o755);
fs.chmodSync(macAppBinary, 0o755);

console.log("Built native macOS app bundle: app/SiteForge.app");
console.log("Built CLI & MCP server binary: app/bin/siteforge");
