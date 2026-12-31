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

// A new file: macOS kills a binary that was overwritten while a process, such as an MCP server, runs it
fs.rmSync(binPath, { force: true });
fs.copyFileSync(macAppBinary, binPath);
fs.chmodSync(binPath, 0o755);
fs.chmodSync(macAppBinary, 0o755);

// The compiled icon is in the repository, so only a changed Icon/AppIcon.icon needs Xcode
const iconDir = path.join(appRoot, "Icon", "AppIcon.icon");
const compiledIcon = path.join(appRoot, "SiteForge.app", "Contents", "Resources", "Assets.car");
const iconChanged = fs
  .readdirSync(iconDir, { recursive: true })
  .some((name) => !fs.existsSync(compiledIcon) || fs.statSync(path.join(iconDir, name)).mtimeMs > fs.statSync(compiledIcon).mtimeMs);
if (iconChanged) {
  try {
    execSync(`"${path.join(appRoot, "tools", "make_icon.sh")}"`, { stdio: "inherit" });
  } catch {
    console.warn("Could not compile the icon (it needs Xcode 26); the app keeps the one it has");
  }
}

console.log("Built native macOS app bundle: SiteForge.app");
console.log("Built CLI & MCP server binary: bin/siteforge");
