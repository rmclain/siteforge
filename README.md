# SiteForge

SiteForge is a macOS (Apple silicon) app that runs local development sites in Docker. Each site is a folder in `~/SiteForge` with its own Docker Compose project. The app, a command line tool and an MCP server are one program, written in [Blood](https://blood-lang.org) 0.0.26.

## Open the app

```bash
npm run build
open SiteForge.app
```

You need Docker Desktop; the app can start it for you. The sidebar lists the sites with a search field, New Site and Settings. The top bar shows whether Docker runs, what the app did last, and the jobs: click them for the list. The app follows the appearance of macOS, or stays light or dark if you say so in Settings. New Site starts from a blueprint, a bare stack or any Docker image (which it saves as a blueprint), then asks for the name, domain, versions and services.

The Terminal tab of a running site is a shell in the site's container, opened in the folder of its code, so `artisan`, `npm` or `ls` act on the site itself. For WordPress it is the WP-CLI container, which shares the site's files, database and network and has the `wp` command. The shell goes on while you look at another tab or site, and ends with the site or the app. Cmd-C, Cmd-V and Cmd-F copy, paste and search.

## Build and test

Run these in the root of the repository. They expect Blood in `~/.blood/bin`.

```bash
npm run build        # builds SiteForge.app and bin/siteforge
npm run test:blood   # blood test, blood check and blood lint
```

Run both before you call a change done: `blood build` skips the `*_tests.blood` files, so the tests can pass while the build is broken.

To try something without touching your own sites, set `SITEFORGE_HOME` to another folder. The router is shared, so also put `{"router_mode":"localhost"}` in `settings.json` there.

## Updates and releases

SiteForge.app updates itself from the newest GitHub release of the repository named by `SiteForgeUpdateRepository` in its Info.plist, as ForgeDeck does. It looks once a day (Settings has a switch for that, and Check for Updates), sends nothing about this Mac, and asks before it installs. An update is installed only when its signature is valid and from the same developer team as the running app; the old app goes to the Trash and the new one opens. Running sites are not touched. A copy made by `npm run build` is not signed by a team, so it says when there is an update but does not install it.

To publish a version:

1. Raise it in `SiteForge.app/Contents/Info.plist`, `APP_VERSION` in `blood-engine/update.blood`, `blood-engine/package.blood` and `package.json`, then commit and push.
2. Run `scripts/release.sh`. For notarization it needs `NOTARY_KEY`, `NOTARY_KEY_ID` and `NOTARY_ISSUER` (an App Store Connect API key) or `NOTARY_PROFILE` (a notarytool keychain profile) in the environment. It runs `scripts/package.sh`, which builds, signs with the Developer ID, notarizes and zips the app into `dist/`, and publishes `v<version>`. With `--draft`, installed copies do not see it.

The repository has to be public, because the app asks GitHub without a login. Releases are for Apple silicon only.

## Stacks

| Stack | Versions | Served by | Database | Also |
|---|---|---|---|---|
| WordPress | 6.7, 6.6, 6.5 or latest; PHP 8.1 to 8.4 (8.4 not with 6.6 and 6.5) | Nginx or Apache | MySQL or MariaDB | WP-CLI, installed on first start |
| Laravel | 12; PHP 8.2 to 8.4 | FrankenPHP | MySQL or PostgreSQL | Redis, Artisan, queue worker |
| Symfony | 7; PHP 8.2 to 8.4 | FrankenPHP | MySQL or PostgreSQL | Redis, console |
| Ghost | 5 | its own server | MySQL | |
| Next.js | 15; Node 20 or 22 | its dev server | PostgreSQL, MySQL, MongoDB or none | Redis |
| Vite | Node 20 or 22 | its dev server | PostgreSQL, MySQL, MongoDB or none | Redis |
| Express | Node 20 or 22 | Node with nodemon | PostgreSQL, MySQL, MongoDB or none | Redis |
| Node.js | Node 20 or 22; only from a blueprint, as it needs project files | the project's own dev command | PostgreSQL, MySQL, MongoDB or none | Redis |
| Static | | Caddy | none | |
| Custom | any Docker image | its own command | PostgreSQL, MySQL, MariaDB, MongoDB or none | Redis |

Every site also gets Mailpit, which catches the mail it sends, and one with a database gets Adminer (Mongo Express for MongoDB).

`blood-engine/stacks.blood` is the source of this table. Blueprints preset a stack; a framework that is not listed can be added as a blueprint of the Custom stack, without changing SiteForge.

## What else it does

- **Your own blueprints:** JSON files in `~/SiteForge/blueprints/` (its README.md lists the fields, with examples). `siteforge blueprints` lists them all, the site action `save-as-blueprint` writes one, and `siteforge delete-blueprint <id>` removes one.
- **Real domains and local HTTPS:** A shared Caddy container (`siteforge-router`, files in `~/SiteForge/.siteforge/router/`) serves every site on its domain, on ports 80 and 443 of this Mac only. New sites get `<name>.localhost`, which needs no `/etc/hosts` entry and so no password; other domains, such as `.local`, need Sync DNS once each. `siteforge router` starts it, `siteforge trust-ca` has macOS trust its certificates, and the site actions `set-domain` and `toggle-ssl` change a site's address, also inside WordPress. If another program has port 80 or 443, SiteForge names it; quit it, or run `siteforge router localhost` to use `http://127.0.0.1:<port>` instead (`siteforge router standard` goes back).
- **GitHub:** `siteforge github` shows who is logged in, `siteforge github connect` logs in with a one-time code, and `siteforge github repos` lists your repositories as JSON. All three use the GitHub CLI (`brew install gh`), which keeps the login in the macOS Keychain; SiteForge never reads the token. The login is the one `gh` has in the terminal, so `gh auth logout` signs out of both.
- **Project detection:** `siteforge detect <folder>` says as JSON what a cloned repository is (a WordPress plugin, theme or wp-content folder, Laravel, Symfony, Next.js, Vite, another Node framework or server, Django, FastAPI, Flask or static HTML, also in the folders of a monorepo, or a repository with its own Dockerfile), why, and the blueprint a site for it would use. It only reads: it runs no code from the folder and follows no symbolic links.
- **Sites from a repository:** `siteforge import-folder <folder> <owner/repo>` makes a site of a repository that is already cloned on this Mac, and moves the clone into the site's folder. WordPress plugins, themes and wp-content folders are mounted into a WordPress that stays outside the repository. SiteForge writes no files of its own into the clone.
- **Built-in MCP Server:** `bin/siteforge mcp` is an MCP server on stdio. Add it to Claude Code with `claude mcp add siteforge -- <absolute path>/bin/siteforge mcp`; Settings shows the command with the path filled in. Its tools create, start, open and delete sites, run every action a site has (`list_site_actions`, `run_site_action`), and save blueprints for frameworks SiteForge does not know (`get_blueprint_schema`, `create_blueprint`). They also import from GitHub: `list_github_repos` lists your repositories, `inspect_github_repo` clones one and says what is in it, and `create_site_from_github` makes the site. They use the login the GitHub CLI has and never start one themselves. Deleting a site and other destructive actions need `confirm: true`. A tool waits up to 10 minutes for its job; `wait_for_job` goes on from there, and `inspect_github_repo` with the `import_id` it gave does so for a clone. Sites with the MCP switch off are out of its reach. The open app picks up sites and blueprints that MCP or the CLI changed within 2 seconds. It also shows the jobs they run, and starts no other job on that site until they end.

## Import from GitHub

In the app, choose New Site, then From GitHub. Type `owner/repo` or an address copied from GitHub, or press Connect GitHub to choose from your own repositories: type the code it shows at GitHub, and the list loads by itself. SiteForge clones the repository and opens the New Site form, already filled in with what it found and why; everything in it can be changed before you press Create and Start. When a repository holds several projects, you choose one first. When SiteForge does not recognise any, Describe It Yourself asks which Docker image and command run it. The site's page shows its repository and branch.

In the terminal, `siteforge import <owner/repo>` does the same without the form. An address works too. It clones the repository, says what it found and why, makes a site of the first project it found, starts it and prints the address.

```sh
siteforge import heroku/node-js-getting-started
siteforge import acme/shop name="Shop" branch=develop   # another name, another branch
siteforge import acme/monorepo detect=only              # only say what is in it
siteforge import acme/monorepo project=2                # the second project of that list
siteforge import acme/tool blueprint=my-blueprint       # when SiteForge does not recognise it
```

- **Login:** public repositories need none. For private ones, press Connect GitHub or run `siteforge github connect` first. Git asks the GitHub CLI for the login during the clone only; SiteForge changes no git settings and stores no token.
- **Your working copy:** the clone has its full history and its submodules, and lives in the site's folder, in `app/` or, for WordPress and static sites, in `repo/`. Commit and push from there. Deleting the site deletes the clone too, with every commit you did not push.
- **Pull and switch branch:** the GitHub group on the site's Services tab opens the branch on GitHub, compares the clone with it, pulls, and switches branch. The CLI does the same with `siteforge action <site> repo-status`, `repo-pull` and `repo-branch branch=<name>`. Pulling only fast-forwards. Both stop when a file that git tracks is changed, and name it; they never stash, reset, merge or force. A running site then restarts and gets its packages, migrations and build; a stopped one gets them at its next start. Submodules are not updated: SiteForge says so when they changed. Hooks of the clone do not run, and SiteForge does not use git on a clone whose own `.git/config` can run programs, such as one with a `filter`.
- **What runs:** the repository's code runs only in containers, never on the Mac itself.
- **Repositories with a Dockerfile:** a `Dockerfile` in the root is offered after everything else that was found, so it comes first only when nothing else was. SiteForge builds it and runs the image as it is, on the first port its last stage exposes (8080 when it names none), and gives that port to the app in `PORT`. The code is inside the image, so a change shows only after Rebuild (a restart builds too). The other services of a `compose.yaml` do not run; add a database or Redis with the site action `add-service`.
- **WordPress plugins and themes:** SiteForge installs their Composer packages when `vendor/` is missing, runs the `build` script of their `package.json`, installs the plugins and the parent theme they need, and activates them. In a wp-content repository it activates every plugin it can and names the others; it activates the theme only when there is exactly one. After a failed build, Install WordPress tries again.
- **Laravel and Symfony apps:** SiteForge runs `composer install` and the app's migrations, and builds the assets when `package.json` has a `build` script. With a `package.json`, both run in a one-off container that has the site's PHP and Node 22, because Composer scripts can call npm and a Vite build can call `artisan` (as in Laravel's starter kits); scripts that ask something get their defaults. A Laravel app also gets a `.env` from `.env.example`, an app key and the `public/storage` link when they are missing. It uses the site's own database whatever `.env` says. Seeders do not run: use `artisan db:seed`. After a failure, Install Laravel or Install Symfony tries again.
- A Django project with a `Procfile` and a `.env` runs with the values in that `.env`, as it would with `heroku local`.
- Git needs Apple's command line tools (`xcode-select --install`). Large files in Git LFS are only downloaded when `git-lfs` is installed.

## Where things are

- `blood-engine/`: all code. `app_state.blood` is the state of the window and what each click does, `ui_theme.blood` its colours and measures, `ui_shell.blood` its layout, and `ui_site.blood`, `ui_new_site.blood` and `ui_settings.blood` what the main pane shows. `mac_app.blood` only opens the window.
- `stacks.blood` is the catalog, `containers.blood` writes the Compose files, `jobs.blood` runs background jobs, `services*.blood` hold the actions of each stack, `router.blood` the domains, `github.blood` and the `repo_*.blood` files the import of repositories, and `mcp.blood` the MCP server.
- `scripts/build.mjs`: the build. `scripts/package.sh` and `scripts/release.sh`: a signed release.
- `update.blood` finds, checks and installs a new version of the app, and `ui_update.blood` shows it.
