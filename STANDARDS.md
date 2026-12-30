# CaelApps Organization Standards

This document defines the shared engineering, security, privacy, CI/release, and repository baseline for all repositories under `cael-apps`.

For branding, visual design tokens, desktop HIG, WCAG 2.1 AA accessibility, CLI/TUI conventions, and migration checklists, see the [CaelApps Ecosystem Guidelines](guidelines/README.md).

---

## 1. GitHub Organization Baseline

- **2FA required** for all organization members.
- **Base repository permission:** `none` (explicit grants only).
- **Repository creation:** Organization owners only.
- **Default `GITHUB_TOKEN` workflow permissions:** `read`-only; disallow Actions from creating or approving pull requests.
- **Security configuration (`Cael Standard`):** Default for new repositories — Dependency graph, Dependabot alerts, Dependabot security updates, Malware alerts, CodeQL default setup (`default` query suite), Secret scanning + Push protection, Private vulnerability reporting. Automatic dependency submission remains disabled for Cargo repos that commit `Cargo.lock`.
- **Organization secrets:** Store shared release secrets (such as `WINGET_TOKEN` for manual Winget publishing, and the org-owned `cael-kit-sync` GitHub App secrets `CAEL_KIT_SYNC_APP_CLIENT_ID` / `CAEL_KIT_SYNC_APP_PRIVATE_KEY` with **All repositories** access) at the org level so new repositories are covered automatically without reissuing tokens.

---

## 2. Per-Repository GitHub Baseline

Settings that GitHub does not inherit automatically are applied via [`scripts/bootstrap-repo.ps1`](scripts/bootstrap-repo.ps1):

- **Merge rules:** Squash merge only; merge commits and rebase merges disabled; delete head branch on merge; auto-merge disabled.
- **Features:** Issues and Sponsorships enabled (`hasSponsorshipsEnabled: true` via `bootstrap-repo.ps1`); wiki, projects, and discussions disabled.
- **Issue templates & labels:** Repositories **MUST NOT** define a local `.github/ISSUE_TEMPLATE/` directory so they automatically inherit `cael-apps/.github/.github/ISSUE_TEMPLATE/` (`config.yml` with `blank_issues_enabled: false` plus `bug_report.yml`, `localization.yml`, `theme_request.yml`, `font_request.yml`, and `feature_request.yml`). Standard labels `bug`, `enhancement`, `localization`, `theme`, `font`, and `needs-template` are provisioned by `scripts/bootstrap-repo.ps1` (or `scripts/sync-issue-labels.ps1`).
- **Funding (`FUNDING.yml`):** Repositories **MUST NOT** define a local `.github/FUNDING.yml` file so every current and future repository automatically inherits `cael-apps/.github/.github/FUNDING.yml` (org-wide Sponsor button links: GitHub Sponsors `vrabant`, Patreon `avrabel`, Ko-fi `avrabel`, Buy Me a Coffee `avrabel`). `scripts/bootstrap-repo.ps1` enables the repository **Sponsorships** feature (`hasSponsorshipsEnabled: true`) so the inherited Sponsor button renders immediately, and `fleet-health.yml` audits both `hasSponsorshipsEnabled` and zero local `.github/FUNDING.yml` overrides.
- **Standard reusable workflows:** Every CaelApp repository **MUST** include `templates/workflows/enforce-issue-template.yml` and (for all apps depending on `cael-kit`) `templates/workflows/sync-cael-kit.yml` in `.github/workflows/`. Downstream `cael-kit` sync discovery is fully automatic via the org-owned `cael-kit-sync` GitHub App (installed on **All repositories**) and `scripts/sync-cael-kit.ps1` — no per-repo allowlist or token rotation is needed.
- **Security & analysis:** Vulnerability alerts, Dependabot security updates, secret scanning, push protection, and CodeQL default setup enabled.
- **Rulesets:**
  - **`Protect main` (`~DEFAULT_BRANCH`):** Block deletion and non-fast-forward updates; require linear history and CI status checks (`ci / check-and-test`, `ci / check-and-test-linux`, `ci / security-audit` for repos using `rust-desktop-ci.yml@v1`; `check-and-test`, `check-and-test-linux`, `security-audit` for custom `ci.yml` repos); admin bypass enabled.
  - **`Protect release tags` (`refs/tags/v*`):** Block deletion, updates, and non-fast-forward pushes; admin bypass enabled.
  - *(Note: On GitHub Team/Enterprise, promote these to **Organization-level Rulesets** so every newly created repo inherits them automatically on day 0; on Free orgs, `bootstrap-repo.ps1` applies them per repo.)*

---

## 3. App Identity & Runtime Paths

| Item | Convention | Example (`CaelMark`) |
| --- | --- | --- |
| Display name | `Cael<Tool>` | `CaelMark` |
| Binary / crate / repo name | `cael<tool>` | `caelmark` |
| Winget identifier | `Cael.Cael<Tool>` | `Cael.CaelMark` |
| Windows config dir | `%APPDATA%\Cael\Cael<Tool>\` | `%APPDATA%\Cael\CaelMark\` |
| Windows drop-in locales (app / shared) | `%APPDATA%\Cael\Cael<Tool>\locales\` / `%APPDATA%\Cael\locales\` | `%APPDATA%\Cael\CaelMark\locales\` |
| Windows drop-in fonts (app / shared) | `%APPDATA%\Cael\Cael<Tool>\fonts\` / `%APPDATA%\Cael\fonts\` | `%APPDATA%\Cael\CaelMark\fonts\` |
| Windows drop-in themes (app / shared) | `%APPDATA%\Cael\Cael<Tool>\themes\` / `%APPDATA%\Cael\themes\` | `%APPDATA%\Cael\CaelMark\themes\` |
| Windows cache / WebView2 dir | `%LOCALAPPDATA%\Cael\Cael<Tool>\WebView2` | `%LOCALAPPDATA%\Cael\CaelMark\WebView2` |
| Linux config dir | `~/.config/cael/cael<tool>/` | `~/.config/cael/caelmark/` |
| Linux drop-in locales (app / shared) | `~/.config/cael/cael<tool>/locales/` / `~/.config/cael/locales/` | `~/.config/cael/caelmark/locales/` |
| Linux drop-in fonts (app / shared) | `~/.config/cael/cael<tool>/fonts/` / `~/.config/cael/fonts/` | `~/.config/cael/caelmark/fonts/` |
| Linux drop-in themes (app / shared) | `~/.config/cael/cael<tool>/themes/` / `~/.config/cael/themes/` | `~/.config/cael/caelmark/themes/` |
| Linux data / WebKit dir | `~/.local/share/cael/cael<tool>/WebKit` | `~/.local/share/cael/caelmark/WebKit` |
| Linux desktop entry | `cael<tool>.desktop` | `caelmark.desktop` |

- **Alphabetical org catalogs:** Organization-wide application lists (including `profile/README.md` and handbook tables/lists) **MUST** be kept alphabetized by display name (`CaelBit`, `CaelCSV`, `CaelDIR`, `CaelJSON`, `CaelMark`, …). Preferences sidebar categories and alphabetizable Preferences pickers (languages, color themes, fonts) **MUST** be sorted alphabetically for the active locale via `Intl.Collator`.
- **Org profile catalog icons (`profile/README.md`):** Every GUI application row in `.github/profile/README.md`'s `## Applications` table **MUST** display its `48×48` px squircle icon (`alt=""`) stacked above the bold linked app name inside the centered `App` column (`| :---: |`, `[<img src="..." width="48" height="48" alt=""><br>**Cael<Tool>**](...)`), referencing the tracked `icon-128.png` on the repository's `main` branch (`https://raw.githubusercontent.com/cael-apps/<repo>/main/assets/icon-128.png`, or `app/icons/icon-128.png` for Tauri apps). CLI/TUI tools without an app icon omit the image and `<br>`.

---

## 4. Architecture & Security Baseline

- **Stack:** Pure Rust + vanilla HTML/CSS/JS (zero Node.js / zero Electron runtime; `tao` + `wry` preferred for minimal single-binary desktop apps, with Tauri v2 using vanilla JS/CSS or native Rust GUIs permitted where appropriate). Lint frontend assets with standalone [Biome](https://biomejs.dev/).
- **Zero telemetry & strictly offline default:** Apps **MUST NOT** perform any non-user-authorized, non-local network access (no analytics, crash reporters, or background/startup requests). Every Desktop GUI CaelApp **MUST** expose explicit user-authorized **Check for Updates…** and **GitHub Repository** actions in the About dialog (preferring `cael_core::updater` / OS HTTP stack so offline apps avoid third-party HTTP/socket crates). External About links **MUST** show URL hover tooltips (`title`) and open a uniform confirmation dialog displaying the exact BiDi-stripped URL with **Open in Browser** (primary), **Copy Link** (secondary + toast), and **Cancel**.
- **Untrusted input hardening:**
  - Strict allowlist sanitization and DOM-clobbering protection (`user-content-` ID prefixing where user HTML is rendered).
  - Strict per-render CSP nonce (`default-src 'none'`; no `'unsafe-inline'` scripts).
  - Block UNC network shares and raw device paths before filesystem calls.
  - Enforce explicit file/media read size caps and symlink/canonical-path confinement.
  - Owner-only single-instance IPC (Windows named pipe with `PIPE_REJECT_REMOTE_CLIENTS` + owner SID; Linux `$XDG_RUNTIME_DIR` Unix socket with `0600` permissions).
  - Keep CodeQL clean (no untrusted `.innerHTML` flows, no URL substring checks, strict numeric coercion and HTML escaping).
- **Privacy hygiene:**
  - Zero local paths, usernames, credentials, or private hostnames in commits or release binaries.
  - Remap local build paths via `--remap-path-prefix` (`scripts/setup-local.ps1` locally and CI `RUSTFLAGS` on release builds).
  - Use the reusable `.githooks/pre-commit` hook in [`templates/githooks/`](templates/githooks/) together with the shared generic pattern list (`scripts/ci/privacy-patterns.txt`, copied from [`templates/ci/`](templates/ci/)) for fast local privacy and formatting checks (`cargo fmt --all -- --check`, local-path/private-IP/private-hostname leak guard, Biome).
  - Public repositories also run the full-history `scripts/ci/privacy_check.py` scanner in Forgejo CI against `scripts/ci/privacy-patterns.txt`, an optional SHA-256 line-level `scripts/ci/privacy-allowlist.json` (generic patterns only), and the `PRIVACY_DENYLIST` organization secret.
- **Shared starter assets:** Copyable themes (`templates/themes/`), base CSS tokens & accessibility rules (`templates/base-tokens.css`), PowerShell icon generator (`templates/generate-icon.ps1`), `std`-only WCAG 2.1 AA contrast test (`templates/theme_contrast_test.rs`), localization catalog validator (`templates/ci/check_locales.py`), shared Playwright UI conformance suite (`templates/ci/cael_ui_conformance.py`), manual Winget publishing workflow (`templates/winget.yml`), `locales/README.md` AI-translation disclosure template (`templates/locales-README.md`; see [`guidelines/localization.md`](guidelines/localization.md)), and reusable `@v1` workflow caller stubs (`templates/workflows/ci.yml`, `release.yml`, `enforce-issue-template.yml`, `sync-cael-kit.yml`) live alongside these templates.
- **Lean, feature-gated `cael-kit` & test-only deps:** Keep `cael-kit` split into lean, feature-gated crates (`cael-core`, `cael-i18n`, `cael-shell`, `cael-ui`) so CLI/TUI and native-GUI apps never pay compile time or binary size for `tao`/`wry`. Place test-only dependencies (such as `cael-ui` in Tauri apps that only assert byte-for-byte asset sync in unit tests) under `[dev-dependencies]` to eliminate unused-dependency warnings and shorten release builds.

---

## 5. Dual-Remote Git & Local Tooling Workflow

For repositories backed up to a private primary Git server (`origin`) and published to public GitHub (`github`), use the **Option B unified dual-remote standard**:

- **Workspace-scoped Git identity:** Configure a conditional include in `~/.gitconfig` pointing to a workspace config file (e.g., `~/.gitconfig-cael`) that sets the pseudonymous commit identity (`vrabant <3385399+vrabant@users.noreply.github.com>`) and `init.defaultBranch = main` across all repositories in the workspace.
- **Identical `main` history on both remotes:** Never maintain divergent branches (`master` vs `main`) or rewrite commits between remotes. Both `origin` (private primary server) and `github` (public GitHub) share the exact same `main` commits and release tags.
- **Standard day-to-day commands:**
  - Private backup (anytime): `git push origin main`
  - Publish to GitHub (when ready): `git push github main`
  - Publish a release: `git push github vX.Y.Z`
  - Sync a Dependabot or GitHub PR merge back down: `git pull github main` then `git push origin main`
- **Local Rust toolchain & hooks (`scripts/setup-local.ps1`):**
  - Run `scripts/setup-local.ps1` after cloning to configure `core.hooksPath = .githooks` and generate gitignored `.cargo/config.toml` with `--remap-path-prefix` rules (do not override `linker` in `.cargo/config.toml`, so `rustc` preserves native MSVC and Windows SDK `LIB` auto-discovery).
  - Keep `.githooks/pre-commit` fast and focused on privacy/formatting.
  - Install [`templates/githooks/pre-push`](templates/githooks/pre-push) as `.githooks/pre-push`: it is pure POSIX `sh` + Python (never invokes `cargo` under Git Bash, so `/usr/bin/link.exe` can never shadow MSVC) and automatically runs `scripts/tidy_builds.py` on every push — passing `--release` whenever a `refs/tags/v*` release tag is pushed.
- **Keeping `target/` tidy & dev debug info:**
  - Copy [`templates/tidy_builds.py`](templates/tidy_builds.py) to `scripts/tidy_builds.py` in each Rust repository (enforced automatically by `.githooks/pre-push` and audited for drift by `fleet-health.yml`; use `--look` to preview, `--release` to clear release intermediates while keeping top-level release binaries, and `--test` for the built-in self-tests). Standard pushes keep the newest **2** dev builds and incremental caches per package and **1** release build per package; `v*` release tag pushes clear **all** release intermediates (`build/` and `incremental/`) and keep only **1** dev build per package while leaving trial folders (`target/try-*`), `target/tmp`, and top-level release binaries untouched; never run it during an active build on Linux.
  - Sweep the entire local workspace on demand with `powershell -ExecutionPolicy Bypass -File C:\workspace\cael-apps\.github\scripts\tidy-workspace.ps1` (supports `-Release` and `-Look`).
  - Use `[profile.dev]` with `debug = "line-tables-only"` and `[profile.dev.package."*"]` with `debug = false` in root `Cargo.toml` so backtraces still show file and line numbers in our code without multi-GB dependency debug symbols (release builds are unaffected), and keep local incremental compilation enabled.
  - **Single integration-test binary per crate:** Place each crate's integration tests in one harness (`tests/integration/main.rs` with submodules, or a single `tests/<name>.rs`) rather than many top-level `tests/*.rs` files so Cargo links one test executable and one incremental cache per crate.
  - **Documentation & changelog hygiene:** Whenever user-facing features, keyboard shortcuts, security behavior, or CLI/config options change, update `README.md` and `CHANGELOG.md` (`[Unreleased]` section in Keep a Changelog format) in the same work unit before committing and pushing.
  - **Version bumping & releases:** Once per work session or feature wave with user-facing changes in any CaelApp, bump the minor version (`0.X.0` → `0.(X+1).0`, or patch `0.X.Y` → `0.X.(Y+1)` for bugfix-only passes) in `Cargo.toml` and keep mirrored fallback/manifest version strings (`build.rs`, `assets/*.js`, and `app/tauri.conf.json` for Tauri apps) aligned so the **About** screen and Windows `.exe` metadata always identify the running build. Keep entries under `## [Unreleased]` in `CHANGELOG.md`, and do not touch `packaging/winget/` manifests or cut/push `vX.Y.Z` release tags unless explicitly publishing a release.
  - **Opt-in WSL2 Linux debugging:** Routine Linux verification runs in Forgejo CI rather than local WSL2. Keep WSL2 strictly as an opt-in debugging bench for Linux-only failures, and always set `CARGO_TARGET_DIR=$HOME/workspace/<repo>/target` inside WSL (never build into `/mnt/c/.../target`).

---

## 6. CI & Release Pipeline Standard

- **Forgejo CI (`.forgejo/workflows/ci.yml`):**
  - Once `.forgejo/workflows/` exists in a repository, Forgejo ignores `.github/workflows/` so pushes run only the Linux-runner jobs while GitHub retains real Windows MSVC, ARM64, Biome, Winget validation, and signed releases.
  - Two runner labels: the heavy jobs (`linux`, `windows-wine`, `ui`, `window`) use `runs-on: cael-ci`, whose image already has the toolchains and shares a Rust build cache between jobs. `privacy` and `audit` stay on `ubuntu-24.04`, so a long build can't hold them up.
  - Install steps check first and only fetch what is missing (`dpkg -s`, `command -v`, `python3 -c 'import playwright'`), so every job also works on a plain Ubuntu 24.04.
  - `cael-ci` is for code pushed by the maintainers: never run pull requests from others or build releases on it (GitHub builds the releases).
  - Standard four jobs using full action URLs (e.g. `https://data.forgejo.org/actions/checkout@v4`) and latest stable Rust:
    - `privacy` (`fetch-depth: 0`, always runs): runs `scripts/ci/privacy_check.py --self-test`, `scripts/ci/already_passed.py --self-test`, and scans tracked files, filenames, image metadata, commit history, commit/tag emails (`@users.noreply.github.com` or `noreply@github.com`), and tags against `scripts/ci/privacy-patterns.txt` and the `PRIVACY_DENYLIST` org secret (fails closed if missing; never prints matched text).
    - `linux` (deduplicated via `scripts/ci/already_passed.py`): baseline/asset checks where present, GTK/WebKitGTK deps (plus pinned checksum-verified PowerShell if `scripts/generate-fixtures.ps1` is used), `cargo fmt --all -- --check`, `cargo clippy --all-targets -- -D warnings`, `cargo test`, and release/workspace build.
    - `windows-wine` (deduplicated via `scripts/ci/already_passed.py`): `mingw-w64` + `wine64` cross-compilation (`x86_64-pc-windows-gnu`, `LANG=C.UTF-8`, `WINEPATH` set to the built `x64/WebView2Loader.dll` directory), `cargo clippy`, and `cargo test` (skipping only explicitly documented symlink/deep-path tests that behave differently under Wine and pass on real Windows on GitHub).
    - `audit` (always runs): installs a pinned checksum-verified `cargo-audit` release (`x86_64-unknown-linux-musl`) and runs `cargo-audit audit`.
    - `ui` *(optional, recommended for `cael-kit` and WebView apps)* (deduplicated via `scripts/ci/already_passed.py ui`): installs Python Playwright + Chromium, runs `python3 -I ui-test/run_ui_test.py` using the shared `scripts/ci/cael_ui_conformance.py` module, and uploads `/tmp/<app>-ui-shots` on failure.
  - Heavy jobs (`linux`, `windows-wine`, `ui`, and optional app-specific jobs such as `window`) call `scripts/ci/already_passed.py <job>` (copied from [`templates/ci/`](templates/ci/)) so fast-forwarding `main` to a green branch commit skips redundant work in seconds while `privacy` and `audit` always run fresh; `workflow_dispatch` always runs full jobs. Use [`templates/ci/pipeline_result.py`](templates/ci/pipeline_result.py) to inspect runs and failed step logs from the CLI.

- **GitHub CI (`ci.yml`):**
  - Localization (repos shipping `locales/`): `python3 -I scripts/ci/check_locales.py --self-test` and `python3 -I scripts/ci/check_locales.py locales/` (or `--strict` for wave/release gates).
  - Windows (`check-and-test`): `cargo fmt --all -- --check`, `cargo clippy --all-targets -- -D warnings`, `cargo test`, `biome lint`, and `winget validate` (when `packaging/winget/` is present).
  - Linux (`check-and-test-linux`): `cargo fmt --all -- --check`, `cargo clippy --all-targets -- -D warnings`, `cargo test`, `cargo build --release`.
  - Security (`security-audit`): `cargo audit`.
- **Releases (`release.yml`):**
  - Windows `x64` / `ARM64` portable `.exe` for single-binary apps, or `.zip` when companion binaries/bundles ship alongside the app such as `CaelBit` (with MSVC `rc.exe` icon & version metadata and `windows_subsystem = "windows"` in release builds).
  - Linux `x64` / `ARM64` built on Debian 12 (`bookworm`, `glibc 2.36`) packaged as `.tar.gz`, `.deb`, and `.rpm`.
  - Strip host paths (`--remap-path-prefix`), verify binary contains no host path strings, emit `.sha256` checksums, and attach SLSA build-provenance attestations (`actions/attest-build-provenance`).
- **Winget publishing (`winget.yml` — manual only):** Copy [`templates/winget.yml`](templates/winget.yml) to `.github/workflows/winget.yml`. Pushing `v*` release tags and creating GitHub Releases **MUST NOT** automatically submit Winget PRs; invoke `winget.yml` strictly via explicit manual `workflow_dispatch` with a stable `vX.Y.Z` tag.
- **Standard Release Process:**
  1. Confirm `main` CI is green on both Forgejo and GitHub, and verify `origin/main` ↔ `github/main` have `0 0` parity.
  2. Verify `Cargo.toml` and mirrored JS/Tauri versions match `X.Y.Z`, promote `## [Unreleased]` → `## [X.Y.Z] - YYYY-MM-DD` in `CHANGELOG.md` (keeping an empty `## [Unreleased]` above), commit, and push `main` to both `origin` and `github`.
  3. Create an annotated tag `vX.Y.Z` on that release commit and push `vX.Y.Z` to both `github` (triggers GitHub Release + signed artifacts) and `origin` (keeps Forgejo tags in sync). Watch release runs whenever `release.yml`, packaging metadata, or CI runners changed; for routine releases, simply verify the GitHub Release published cleanly before step 4.
  4. Once the GitHub Release is live, `notify-org-profile` dispatches `app-release` to `cael-apps/.github`, which automatically regenerates `profile/README.md` via `scripts/render_org_profile.py` and commits directly to `main` (no manual row additions or PR merges). Run `.github/workflows/winget.yml` strictly manually (`workflow_dispatch`) only when publishing to Winget.
- **Dependencies (`dependabot.yml`):** Weekly grouped `cargo` (`minor`/`patch`) and `github-actions` updates with a 7-day cooldown. Copy from [`templates/dependabot.yml`](templates/dependabot.yml).
- **GitHub Actions supply-chain pinning & `@v1` reusable workflows:**
  - Every third-party `uses:` reference in `.github/workflows/*.yml` **MUST** be pinned to a full 40-character commit SHA with a trailing `# vX.Y.Z` / `# stable` comment so Dependabot maintains updates safely while neutralizing tag-hijacking attacks.
  - Internal reusable workflows in `cael-apps/.github` are consumed at the moving major tag **`@v1`** (not `@main`) so in-progress `.github` changes never break downstream repos prematurely.
  - Single-binary `tao`+`wry` apps adopt the centralized [`rust-desktop-release.yml`](.github/workflows/rust-desktop-release.yml) and [`rust-desktop-ci.yml`](.github/workflows/rust-desktop-ci.yml) reusable workflows via thin caller stubs in [`templates/workflows/`](templates/workflows/).
  - The release caller can opt into `windows_static_crt: true` for static MSVC runtime linkage. The flag applies to the explicit Windows release target and preserves path remapping.
  - Set `use_package_action: true` when an app needs custom packaging or smoke checks before attestation. Both options default to false. The shared workflow runs locked workspace tests for opted-in packages and calls the app's checked-in `.github/actions/package-release/action.yml` with `target` (Rust triple), `arch` (`x64` or `arm64`) and `tag`. Pass input values through environment variables. Keep the action local to packaging and testing.
  - The action installs its packaging tools, stages the compiled binary unchanged from `target/<target>/release` and tests the final files. Write `dist/<binary_name>-windows-<arch>.exe` or `dist/<binary_name>-linux-<arch>.{tar.gz,deb,rpm}`. Put the executable at the tar root as `<binary_name>`. Include the license, notices and dependency inventory. Emit a sibling `.sha256` for each file with the hex digest, two spaces and the exact basename. Any failed check must stop the job.
  - The shared workflow checks the staged executable and digests before attestation, then verifies all eight artifacts and sidecars again before publication. Run `python -I tests/test_desktop_release.py` with PyYAML in the shared repository when changing this contract. Make the updated shared workflow available at `@v1` before enabling new inputs downstream.
- **Issue template enforcement (`enforce-issue-template.yml`):** Copy [`templates/workflows/enforce-issue-template.yml`](templates/workflows/enforce-issue-template.yml) into `.github/workflows/` to invoke `cael-apps/.github/.github/workflows/enforce-issue-template.yml@v1` on `issues: [opened, edited]`. The central workflow skips bots and maintainers, validates required YAML form headings with linear parsing, labels off-template issues `needs-template`, posts a single guard comment, closes them as `not_planned`, and automatically reopens them on `edited` once the required sections are filled in.
- **Downstream `cael-kit` sync (`sync-cael-kit.yml` & `scripts/sync-cael-kit.ps1`):** Pushing a `v*` tag in `cael-kit` triggers `notify-downstream.yml` using the org-owned `cael-kit-sync` GitHub App (`CAEL_KIT_SYNC_APP_CLIENT_ID` / `CAEL_KIT_SYNC_APP_PRIVATE_KEY` installed on **All repositories**) to dynamically discover every non-archived `cael-apps` repo containing `.github/workflows/sync-cael-kit.yml` and dispatch `cael-kit-release` — zero repo-list maintenance or PAT rotation when adding new apps. Every CaelApp depending on `cael-kit` **MUST** copy [`templates/workflows/sync-cael-kit.yml`](templates/workflows/sync-cael-kit.yml) into `.github/workflows/` to invoke `.github/workflows/sync-cael-kit.yml@v1` (with `concurrency: cancel-in-progress: true`), which bumps `Cargo.toml` git tags, refreshes `Cargo.lock`, syncs `scripts/ci/cael_ui_conformance.py` and vendored `cael-ui` assets, and opens/updates PR `chore/cael-kit-<tag>`. Maintainers can also run [`scripts/sync-cael-kit.ps1`](scripts/sync-cael-kit.ps1) locally (auto-discovers all sibling `cael-kit` consumers; `-Check` to verify zero drift, `-Tag vX.Y.Z` to sync).
- **Automated org profile updates (`update-org-profile.yml`):** Tag releases dispatch `app-release` to `cael-apps/.github` (alongside a daily schedule and `workflow_dispatch`), which runs under a serialized `concurrency` group (`update-org-profile`, `cancel-in-progress: false`), regenerates the entire `<!-- BEGIN:AUTO-APPS -->` table in `profile/README.md` from live GitHub Releases via `scripts/render_org_profile.py` (automatically adding newly released apps and keeping versions current while excluding unreleased/archived/template repos), and commits directly to `main` using the `cael-kit-sync` GitHub App.
- **Weekly fleet health audit (`fleet-health.yml`):** Runs Mondays (and via `workflow_dispatch`) to check every active org repo for `cael-kit` tag lag, missing `sync-cael-kit.yml` / `enforce-issue-template.yml`, disabled Sponsorships, stray local `.github/FUNDING.yml` overrides, hash drift in `scripts/ci/*` / `scripts/tidy_builds.py` / `.github/dependabot.yml` / `.githooks/pre-push`, duplicate `profile/README.md` rows, `profile/README.md` version drift (excluding `cael-app-template`), and unpinned third-party Actions. Stays silent when green, manages one `[Fleet Health] Drift Report` issue on drift, and auto-closes it once resolved.
- **`.github` self-verification (`ci.yml` & `dependabot.yml`):** `cael-apps/.github` runs its own CI (`tests/test_desktop_release.py`, `templates/tidy_builds.py --test`, `templates/ci/*.py` self-tests, workflow YAML/SHA-pin validation, and `profile/README.md` uniqueness) and weekly Dependabot updates for GitHub Actions.
- **Security policies (`SECURITY.md`):** Each repository keeps an app-specific `SECURITY.md` whose Supported Versions table lists `Latest release | Yes` so it never goes stale between releases.

---

## 7. Bootstrapping a New Repository

New desktop GUI CaelApps **MUST** start from the canonical template repository [`cael-apps/cael-app-template`](https://github.com/cael-apps/cael-app-template) (pre-wired with `cael-kit`, `@v1` reusable workflow stubs, SHA-pinned Actions, `sync-cael-kit.yml` so it stays current automatically, zero hardcoded hex colors, strict CSP, and a self-deleting `scripts\init-template.ps1`):

```powershell
Set-Location C:\workspace\cael-apps
gh repo create cael-apps/cael<tool> --template cael-apps/cael-app-template --public --clone
Set-Location C:\workspace\cael-apps\cael<tool>
powershell -ExecutionPolicy Bypass -File scripts\init-template.ps1 `
  -Tool "<Tool>" `
  -Description "Fast, single-binary offline <tool> for Windows and Linux written in Rust"
powershell -ExecutionPolicy Bypass -File scripts\setup-local.ps1
Set-Location C:\workspace\cael-apps\.github
powershell -ExecutionPolicy Bypass -File scripts\bootstrap-repo.ps1 `
  -Repo "cael<tool>" `
  -Description "Fast, single-binary offline <tool> for Windows and Linux written in Rust" `
  -Topics "rust,windows,linux,offline"
```

*(For non-GUI CLI/TUI tools or when configuring an existing repository from scratch, pass `-CreateRepo` to `bootstrap-repo.ps1` and omit local `.github/ISSUE_TEMPLATE/` and `.github/FUNDING.yml` so org defaults are inherited.)*

### Local-First Prototyping

To scaffold a new CaelApp locally or offline before creating a GitHub repository — while keeping [`cael-apps/cael-app-template`](https://github.com/cael-apps/cael-app-template) as the single source of truth — run `scripts\new-local-app.ps1`:

```powershell
Set-Location C:\workspace\cael-apps\.github
powershell -ExecutionPolicy Bypass -File scripts\new-local-app.ps1 `
  -Tool "<Tool>" `
  -Description "Fast, single-binary offline <tool> for Windows and Linux written in Rust"
```

- Pass `-ScaffoldOnly` for non-`tao`/`wry` apps that only need the shared hooks, CI workflows, privacy/conformance scripts, build tidier, and docs.
- Pass `-SkipPull` to scaffold offline from the existing local `cael-app-template` copy without running `git pull`.
- Pass `-DryRun` to preview the source, destination, mode, and file count without writing anything.
- When ready to publish, create and configure the public repository with `scripts\bootstrap-repo.ps1 -CreateRepo -Repo cael<tool> -Description "..." -Topics "rust,windows,linux,offline"`.
