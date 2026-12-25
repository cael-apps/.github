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
- **Organization secrets:** Store shared release secrets (such as `WINGET_TOKEN`, a fine-grained/classic PAT with minimal scope) at the org level with explicit **Selected repositories** access.

---

## 2. Per-Repository GitHub Baseline

Settings that GitHub does not inherit automatically are applied via [`scripts/bootstrap-repo.ps1`](scripts/bootstrap-repo.ps1):

- **Merge rules:** Squash merge only; merge commits and rebase merges disabled; delete head branch on merge; auto-merge disabled.
- **Features:** Issues enabled; wiki, projects, and discussions disabled.
- **Security & analysis:** Vulnerability alerts, Dependabot security updates, secret scanning, push protection, and CodeQL default setup enabled.
- **Rulesets:**
  - **`Protect main` (`~DEFAULT_BRANCH`):** Block deletion and non-fast-forward updates; require linear history and CI status checks (`check-and-test`, `check-and-test-linux`, `security-audit`); admin bypass enabled.
  - **`Protect release tags` (`refs/tags/v*`):** Block deletion, updates, and non-fast-forward pushes; admin bypass enabled.

---

## 3. App Identity & Runtime Paths

| Item | Convention | Example (`CaelMark`) |
| --- | --- | --- |
| Display name | `Cael<Tool>` | `CaelMark` |
| Binary / crate / repo name | `cael<tool>` | `caelmark` |
| Winget identifier | `Cael.Cael<Tool>` | `Cael.CaelMark` |
| Windows config dir | `%APPDATA%\Cael\Cael<Tool>\` | `%APPDATA%\Cael\CaelMark\` |
| Windows cache / WebView2 dir | `%LOCALAPPDATA%\Cael\Cael<Tool>\WebView2` | `%LOCALAPPDATA%\Cael\CaelMark\WebView2` |
| Linux config dir | `~/.config/cael/cael<tool>/` | `~/.config/cael/caelmark/` |
| Linux data / WebKit dir | `~/.local/share/cael/cael<tool>/WebKit` | `~/.local/share/cael/caelmark/WebKit` |
| Linux desktop entry | `cael<tool>.desktop` | `caelmark.desktop` |

---

## 4. Architecture & Security Baseline

- **Stack:** Pure Rust + vanilla HTML/CSS/JS (zero Node.js / zero Electron runtime; `tao` + `wry` preferred for minimal single-binary desktop apps, with Tauri v2 using vanilla JS/CSS or native Rust GUIs permitted where appropriate). Lint frontend assets with standalone [Biome](https://biomejs.dev/).
- **Zero telemetry:** No analytics, crash reporters, or background/startup network requests. Any update check must be opt-in and user-triggered.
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
  - Use the reusable hooks in [`templates/githooks/`](templates/githooks/).
- **Shared starter assets:** Copyable themes (`templates/themes/`), base CSS tokens & accessibility rules (`templates/base-tokens.css`), PowerShell icon generator (`templates/generate-icon.ps1`), and `std`-only WCAG 2.1 AA contrast test (`templates/theme_contrast_test.rs`) live alongside these templates.

---

## 5. CI & Release Pipeline Standard

- **CI (`ci.yml`):**
  - Windows (`check-and-test`): `cargo fmt --all -- --check`, `cargo clippy --all-targets -- -D warnings`, `cargo test`, `biome lint`, `winget validate`.
  - Linux (`check-and-test-linux`): `cargo fmt --all -- --check`, `cargo clippy --all-targets -- -D warnings`, `cargo test`, `cargo build --release`.
  - Security (`security-audit`): `cargo audit`.
- **Releases (`release.yml`):**
  - Windows `x64` / `ARM64` portable `.exe` (with MSVC `rc.exe` icon & version metadata and `windows_subsystem = "windows"` in release builds).
  - Linux `x64` / `ARM64` built on Debian 12 (`bookworm`, `glibc 2.36`) packaged as `.tar.gz`, `.deb`, and `.rpm`.
  - Strip host paths (`--remap-path-prefix`), verify binary contains no host path strings, emit `.sha256` checksums, attach SLSA build-provenance attestations (`actions/attest-build-provenance`), and publish stable `v*` tags to Winget via `winget-releaser`.
- **Dependencies (`dependabot.yml`):** Weekly grouped `cargo` (`minor`/`patch`) and `github-actions` updates with a 7-day cooldown. Copy from [`templates/dependabot.yml`](templates/dependabot.yml).

---

## 6. Bootstrapping a New Repository

From a shell with `gh` authenticated as an org owner:

```powershell
Set-Location C:\workspace\cael-apps\.github
powershell -ExecutionPolicy Bypass -File scripts\bootstrap-repo.ps1 `
  -Repo "cael<tool>" `
  -Description "Fast, single-binary offline <tool> for Windows and Linux written in Rust" `
  -Topics "rust,windows,linux,offline" `
  -CreateRepo
```
