# SiteForge — Native macOS Containerized Site Manager (Blood + Metal GPU + MCP)

SiteForge is a native **macOS arm64** desktop application built in **Blood** (`blood-lang.org` v0.0.26) using Blood's native GPU UI (`ui`, `ui.app`), native macOS desktop integration (`ui.desktop`), algebraic effects (`needs`/`provide`), and structured parallel concurrency (`std.tasks.PoolTasks`, `par_map`, `scope`, `fork`, `Channel`, `all`).

## Launch the Native macOS App

```bash
open app/SiteForge.app
```

Or run the binary directly:

```bash
./app/SiteForge.app/Contents/MacOS/SiteForge
```

## Build & Test from Source

```bash
cd app
npm run build
npm run test:blood
```

Or build directly with Blood:

```bash
cd app/blood-engine
blood test
blood check
blood lint
blood build -o ../SiteForge.app/Contents/MacOS/SiteForge
```

## Native macOS & Blood Features

- **Metal GPU Graphics & Liquid Glass:** Native macOS window rendered with Blood `ui.Glass.Surface` / `ui.Glass.Pill`, squircle geometry, 2-stop GPU gradients, and a real-time 2D GPU canvas (`v.canvas`) drawing animated Bezier pulses, container health rings, and worker bars.
- **Full macOS Integration (`ui.desktop.Host.Live`):** Live macOS Dock badge showing running container counts, native Notification Center alerts, open site/Mailpit in default macOS browser, reveal in Finder, and native macOS Save dialog for exporting `docker-compose.yml`.
- **Parallel Blood Engine:** Parallel health checks (`std.tasks.par_map`), concurrent batch provisioning (`scope(max_concurrency = 4)` + `fork` + `Channel`), and 4-way parallel site automation (`all { ... }`).
- **Built-in MCP Server:** Run `./app/bin/siteforge mcp` for a native JSON-RPC 2.0 stdio MCP server exposing 7 tools to AI assistants.
