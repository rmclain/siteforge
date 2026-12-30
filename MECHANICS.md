# Local.app Mechanics, Values, Formulas & Rules

This document records the real values, formulas, and rules extracted from `/Applications/Local.app` (version `10.2.0+7022`, macOS `arm64`, Electron).

> **Tooling Note:** The `craft-anything` MCP server (`core_target_open`, `native_strings_find`, `native_function_pseudocode`) was not attached in this session. Instead, the native Mach-O launcher was disassembled directly with `otool`/`nm`, and the application's actual logic was extracted read-only from `/Applications/Local.app/Contents/Resources/app.asar` and `Contents/Resources/extraResources/lightning-services/`.

---

## 1. Native Mach-O Entry & Launcher (`/Applications/Local.app/Contents/MacOS/Local`)

- **Format:** `MH_MAGIC_64`, `ARM64`, `EXECUTE`, `PIE`
- **Entry point (`0x100000460`):**
  1. Calls `0x1000004c0` (validates `stdin`/`stdout`/`stderr` file descriptors via `_fstat` at `0x1000004ec` and reopens missing descriptors via `_freopen`).
  2. Calls `electron::fuses::IsRunAsNodeEnabled()` (`0x100000478` -> stub `0x1000005e0`).
  3. If enabled, checks `getenv("ELECTRON_RUN_AS_NODE")` (`0x100000480` literal pool `"ELECTRON_RUN_AS_NODE"`, `0x100000488` -> stub `0x1000005d4`).
  4. If set and non-empty, tail-calls `_ElectronInitializeICUandStartNode` (`0x1000004bc` -> stub `0x1000005bc`); otherwise tail-calls `_ElectronMain` (`0x1000004a0` -> stub `0x1000005c8`).
- All domain logic (site lifecycle, port allocation, router, SSL, blueprints) lives inside `Contents/Resources/app.asar`.

---

## 2. Port Allocation Rules (`main/sites/PortsService.js`, `calculatePortRequests.js`, `shared/constants/defaultPortBlacklist.js`)

| Rule / Constant | Exact Value / Formula | Source |
|---|---|---|
| Base scan port (`portMin`) | `10000` (default when `specifiedPort` is unset) | `PortsService.getAvailablePort` |
| Max scan port (`portMax`) | `65535` (exclusive upper bound, step `+1`) | `PortsService.getAvailablePort` |
| Port blacklist | `[10080]` (blocked by Chrome to prevent NAT Slipstreaming) | `defaultPortBlacklist.js` |
| Port lock timeout | `3000` ms (`AsyncLock({ maxExecutionTime: 3000 })`) | `PortsService` constructor |
| Allocation algorithm | First-available scan `for (port = portMin; port < portMax; port += 1)` skipping `incomingBlacklistedPorts ∪ getAllocatedSitePorts() ∪ [10080]` | `PortsService.getAvailablePort` |
| Conflict detection | Count occurrences of every port across all services; if any port has `count > 1` or any required port pool is empty, re-request ports for every service with `requiredPorts` | `calculatePortRequests.js` |

---

## 3. Bundled Lightning Service Versions (`extraResources/lightning-services/`)

| Service | Exact Bundled Version |
|---|---|
| Nginx | `1.26.1+3` |
| PHP | `8.2.29+0` |
| MySQL | `8.4.0+2` |
| MariaDB | `10.11.18+0` |
| Mailpit | `1.24.1+0` |

---

## 4. Default Site & Router Settings (`shared/constants/defaultLocalSettings.js`, `main/router/X509CertService.js`)

- **Default TLD:** `.local`
- **Default Site Language:** `en_US`
- **Router Modes:**
  - `standard` (default): reverse-proxy domain routing (`https://<domain>` via `/etc/hosts` + router).
  - `localhost`: direct port routing (`http://localhost:<HTTP_port>`). When an unavailable HTTP port is replaced in `localhost` mode, site domain updates from `localhost:<oldPort>` to `localhost:<newPort>` (`PortsService.checkAndReplaceUnavailablePorts`).
- **SSL Certificate Path Rule:** `<RouterService.certPaths>/<site.domain>.crt` (`X509CertService.getSiteCertPath`), trusted via IPC `trustSiteCert` / `siteCertTrustStatus`.
- **Export Filter Default:** `*.zip, *.tar.gz, *.bz2, *.tgz`
- **Default Theme on macOS (`darwin`):** `auto` (`theme--light` on other platforms).
- **Main Window Dimensions (`main/main.js`):** minimum/default window size `width: 1000`, `height: 650`, with platform-specific `titleBarStyle` on macOS.

---

## 5. How SiteForge Native macOS App (`app/SiteForge.app`) Implements These Mechanics

- **Native macOS Metal UI (`app/blood-engine/mac_app.blood`):**
  - Opens a native macOS arm64 window at Local's exact `1000 × 650` dimensions via `ui.app.run` with Blood `ui.Glass.Surface` / `ui.Glass.Pill` Liquid Glass surfaces, 2-stop GPU gradients, and a real-time 2D GPU canvas (`v.canvas`).
  - Integrates with macOS via Blood algebraic effects (`ui.desktop.Host.Live`): live Dock badge count (`ui.desktop.set_dock_badge`), Notification Center alerts (`ui.desktop.notify`), default browser URL opening (`ui.desktop.open_url`), Finder reveal (`ui.desktop.reveal_file`), and native macOS Save dialog (`ui.desktop.save_file`).
- **Blood Parallel Engine (`app/blood-engine/models.blood`, `containers.blood`, `parallel.blood`):**
  - Implements `allocate_next_port(used_ports: [u64], start_port: u64) -> u64` starting at `10000`, capping at `65535`, and strictly skipping `10080` and all already-allocated ports (tested in `blood test`).
  - Implements `detect_port_conflicts(sites: [Site]) -> Vec<u64>` mirroring `calculatePortRequests.js`.
  - Uses Local's exact bundled default service versions (`Nginx 1.26.1`, `PHP 8.2.29`, `MySQL 8.4.0`, `MariaDB 10.11.18`, `Mailpit 1.24.1`) for WordPress stacks while extending SiteForge with Laravel (`FrankenPHP / PHP 8.4.2 + PostgreSQL 16.6 + Redis`), Next.js (`Node 22.12`), and Static (`Caddy 2.9`) containers.
  - Supports `router_mode` (`"standard"` vs `"localhost"`) in both the Blood registry state and native macOS Preferences.
