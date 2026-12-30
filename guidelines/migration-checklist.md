# Migration & Compliance Checklist

Use these checklists when auditing a **new** Cael app or **migrating** an existing application into the CaelApps ecosystem. Check off only the tiers that apply to your app type (defined in [`guidelines/README.md`](README.md#compliance-tiers)).

---

## Tier 1 — Universal Core (`MUST`, Every Cael App)

### Identity, Docs & Repo Baseline ([`STANDARDS.md`](../STANDARDS.md), [`brand-and-voice.md`](brand-and-voice.md))
- [ ] Naming matches `Cael<Tool>` (display), `cael<tool>` (binary/crate/repo), `Cael.Cael<Tool>` (Winget ID).
- [ ] Runtime paths nested under `%APPDATA%\Cael\Cael<Tool>\` / `%LOCALAPPDATA%\Cael\Cael<Tool>\` (Windows) and `~/.config/cael/cael<tool>/` / `~/.local/share/cael/cael<tool>/` (Linux).
- [ ] New desktop GUI apps start from `cael-apps/cael-app-template` (`scripts\init-template.ps1` + `scripts\setup-local.ps1`).
- [ ] Git hooks (`.githooks/pre-commit` and Python-only `.githooks/pre-push` running `scripts/tidy_builds.py`), local path remapping (`--remap-path-prefix`), CI (`rust-desktop-ci.yml@v1` or `check-and-test`, `check-and-test-linux`, `security-audit`), and `bootstrap-repo.ps1` applied per [`STANDARDS.md`](../STANDARDS.md).
- [ ] `SECURITY.md` lists `Latest release | Yes` in Supported Versions.
- [ ] No local `.github/ISSUE_TEMPLATE/` or `.github/FUNDING.yml` override (so org templates and funding links are inherited automatically).
- [ ] `README.md` (with Privacy Policy & Code Signing Policy), `CHANGELOG.md` (Keep a Changelog + SemVer), `LICENSE`, and `THIRD_PARTY_LICENSES.md` (when bundling assets) present.
- [ ] Zero PII, local paths, credentials, or private hostnames in tracked files or release binaries.

### Trust, Voice & Safe I/O ([`brand-and-voice.md`](brand-and-voice.md), [`function-performance-and-trust.md`](function-performance-and-trust.md))
- [ ] Zero telemetry, analytics, crash reporters, or background/startup network requests.
- [ ] Plain-English, calm, direct copy (human message first; technical path/code in monospaced detail or indented line).
- [ ] Explicit action verbs on confirmations (no vague `OK`/`Yes`/`No` for destructive actions); trailing `…` on dialog-opening items.
- [ ] Atomic file writes (same-directory temp file + `sync_all()` + rename + error cleanup guard) for documents and `config.toml`.
- [ ] Original line endings (`CRLF`/`LF`) and UTF-8 BOM preserved when saving text files.
- [ ] UNC network shares, raw device paths, reserved device names, NTFS ADS colons, and disallowed symlinks/reparse tags validated **before** `canonicalize()` or file open.

---

## Tier 2A — Desktop GUI Core (`MUST`, Every GUI App)

### Branding & Visual System ([`brand-and-voice.md`](brand-and-voice.md), [`design-tokens-and-theming.md`](design-tokens-and-theming.md))
- [ ] Dark rounded-squircle icon (`~22%` radius, neutral metallic rim) with distinct per-app signature glyph/color legible at `16×16` px; `assets/icon-source.png` (`512×512` min, `1024×1024` recommended).
- [ ] Generated `icon.ico` (`16`–`256` px), `icon_64.rgba`, and Linux PNGs via [`templates/generate-icon.ps1`](../templates/generate-icon.ps1).
- [ ] Listed alphabetically in `cael-apps/.github/profile/README.md` with its `48×48` px `icon-128.png` squircle stacked above the app name in the `App` column.
- [ ] `System` (default), crisp `Light` (`#ffffff`), and True-Black `Dark` (`#000000`) modes synced to OS frame/titlebar (`--bg-toolbar` / `--text`).
- [ ] Zero white flash on startup (native window fill + initial `data-theme` set before first paint).
- [ ] Zero hardcoded semantic hex colors in app stylesheets (use CSS variables / palette struct).
- [ ] Modal backdrop blur defaults to **off**.

### Stack-Specific Tier 2A Checks
- [ ] **`tao` + `wry` (WebView):** 27-token contract + [`templates/theme_contrast_test.rs`](../templates/theme_contrast_test.rs) in CI; fresh 128-bit per-render CSP nonce (`default-src 'none'`; no `'unsafe-inline'` scripts); GPU-off by default; ephemeral/incognito profile by default; trimmed browser feature/cache flags; Linux `WEBKIT_DISABLE_COMPOSITING_MODE=1` set before thread spawn & scrubbed from child processes.
- [ ] **Tauri v2 (Vanilla JS/CSS):** Same 27-token contract + contrast test + GPU-off + incognito + trimmed flags; strict static `tauri.conf.json` CSP (no `'unsafe-inline'` scripts, no `'unsafe-eval'`, no remote origins); zero Node.js runtime.
- [ ] **Native Rust GUI:** 6-group semantic palette struct + Rust unit test asserting WCAG 2.1 AA (`>= 4.5:1`); exposes OS accessibility tree (Windows UIA / Linux AT-SPI2 via native widgets or AccessKit); full keyboard nav, high-contrast/system theme sync, reduced-motion honoring.

### Chrome, Dialogs & Accessibility ([`form-and-interaction.md`](form-and-interaction.md), [`accessibility.md`](accessibility.md))
- [ ] `High Contrast` theme and/or Boost UI Contrast (`data-contrast="high"`).
- [ ] WebView: `@media (forced-colors: active)` and `@media (prefers-reduced-motion: reduce)`.
- [ ] Non-color redundancy on all status indicators (icons, text labels, `●` dirty dot).
- [ ] Keyboard operable with zero focus traps (escape hatches `Esc`→`Tab`, `Ctrl+M`, `F6`/`Shift+F6` for rich editors/grids); `:focus-visible` (`2px solid var(--accent)`); modal focus trap + `inert` + focus restore; roving `tabindex`; `>= 24×24px` targets; no nested interactive elements.
- [ ] WebView: `#skip-link` as first focusable element (including empty state), single visible `role="main"` / `<main>`, polite `#sr-announcer`, decorative `aria-hidden="true"` / `alt=""`, unique accessible names.
- [ ] Native OS message boxes replaced with themed in-app dialogs (`info`/`warning`/`error`, explicit verbs, danger styling, monospaced detail block, `(version, tab_id)` continuation binding).
- [ ] Preferences modal (`Ctrl+,`) using alphabetical locale-aware category and picker ordering (`Intl.Collator`); About modal with icon, name, version, description, user-triggered **Check for Updates…** (throttled, timed out, size-capped), and repo/license links with URL hover tooltips and Option A confirmation dialog (**Open in Browser** / **Copy Link** / **Cancel**).
- [ ] Reserved global shortcuts respected (no hijacking `Ctrl+,`, `Ctrl+F`, `Ctrl+Shift+T`, `F11`, `Esc`, or standard text-editing keys).
- [ ] Toolbar uses `CaelUI.renderStandardToolbar` with `standardActions` (`reload` → `sidebar` → `find`, icon-only), `secondaryActions` after a divider, zero toolbar `#btn-save`, Zoom controls (`.zoom-group`), centered `min-width: 84px` `#btn-theme`, and `assert_standard_toolbar` conformance test; repo uses SHA-pinned third-party Actions, `@v1` reusable workflow stubs (`sync-cael-kit.yml`, `enforce-issue-template.yml`, `rust-desktop-release.yml` / `rust-desktop-ci.yml`), and keeps test-only crates in `[dev-dependencies]`.
- [ ] Context menus (if any) have full visible button/menu and `Shift+F10` keyboard parity.
- [ ] Editable apps: unsaved drafts in memory only, `●` dirty title prefix, self-save watcher suppression, non-destructive external-change conflict banner, close/reload discard confirmation.
- [ ] Untrusted URLs/paths displayed in previews or dialogs neutralize Unicode BiDi control characters; frontend state JSON is privacy-minimized and placed inside `<head>` (WebView).
- [ ] Localization (if adopted; see [`localization.md`](localization.md)): catalogs follow canonical `_meta` + `strings` schema (`common.*` / `<app>.*`), render exclusively via `textContent` / `setAttribute` (never `innerHTML`), enforce drop-in safety caps and BiDi stripping, use logical CSS properties with `dir="ltr"` on structured technical panes, and pass [`templates/ci/check_locales.py`](../templates/ci/check_locales.py) (`--strict` on full-pack releases).

---

## Tier 2B — CLI / TUI Core (`MUST`, Every CLI / TUI App)

- [ ] `-h` / `--help` and `-V` / `--version` implemented cleanly (exit `0`).
- [ ] `NO_COLOR` and `--no-color` honored; ANSI auto-disabled when not a TTY.
- [ ] Data on `stdout`, diagnostics/warnings/prompts/progress on `stderr`.
- [ ] Exit codes follow `0` (success), `1` (runtime/I/O), `2` (usage), `130` (`SIGINT`).
- [ ] Non-interactive/pipe safe (never hangs on piped `stdin`; no spinner redraws on `!isatty` / `--plain` / `--json`).
- [ ] Plain-text diagnostic prefixes (`error:`, `warning:`, `note:`, `[OK]`, `[FAIL]`).
- [ ] Conditional contracts match exact names if supported: `--json` (pure `stdout`), `-o`/`--output`, `-q`/`--quiet`, `-v`/`--verbose`, `--offline`, `--plain`, `--register`/`--unregister`/`--new-window`, precedence `CLI > CAEL<TOOL>_* > config.toml > defaults`.
- [ ] **TUI only:** Terminal state restored on normal exit, `Ctrl+C`, and panic hook; `?` help overlay; high-contrast focus cue; 16-color/monochrome fallback; graceful small-terminal resize notice.

---

## Tier 3 — Full Suite & Archetype-Conditional (`SHOULD` / `MAY`)

- [ ] Full 12-theme pack copied from [`templates/themes/`](../templates/themes/) + user `<config_dir>/themes/*.css` (`/* @name: ... */`, 2 MB cap) + `custom.css` (`MAY` add 1 optional signature theme).
- [ ] Configurable Light & Dark accent colors (`accent_light` / `accent_dark`, default `"default"`) powered by `cael_core::themes` (`sanitize_accent_pref`, `render_accent_override_css` / `render_theme_style_payload`) and `window.CaelUI.buildAccentPrefsSection` (8 WCAG AA presets + custom color picker/`#rrggbb`, strict `theme → accent → custom.css` order, non-blocking `< 4.5:1` warning).
- [ ] Both `High Contrast` theme **and** Boost UI Contrast (`data-contrast="high"`).
- [ ] `Ctrl+K` Command Palette (for apps with ≥ ~10 commands/views) with `>`/`@`/`#` prefixes and `<button role="option">`.
- [ ] Tab bar (`role="tablist"`, non-nested tab/close buttons, drag + `Alt+Shift+Left`/`Right` reorder) + owner-only single-instance IPC + `--new-window`.
- [ ] Unified pane-aligned bottom status bar + opt-in RAM metrics (zero polling when off).
- [ ] Runtime GPU hardware acceleration toggle + separate WebView2 User Data Folders + Win32 COM `ICoreWebView2_19::SetMemoryUsageTargetLevel(LOW)`.
- [ ] Inactive tab render eviction (`Off`/`Auto`/`Aggressive`), keeping active/dirty/untitled tabs resident.
- [ ] Debounced (~300 ms) off-UI-thread `config.toml` writes with synchronous exit flush (`MUST` if high-frequency UI mutates config).
- [ ] Opt-in Strict Offline Mode (with per-tab one-time allow banner) and External Link Confirmation (for hyperlink-rendering apps).
- [ ] Independent session restore / scroll memory toggles + one-click Clear History under **Preferences → Security**.
- [ ] No-admin per-user desktop association (`HKCU\Software\Classes` / XDG `.desktop` + `xdg-mime`) + `--register`/`--unregister`.
- [ ] Always-on-Top (`Ctrl+Shift+P`), monitor-clamped geometry restore, drag-and-drop open, Focus/Zen mode (`Ctrl+Alt+Z`).
- [ ] Light + Dark README screenshots captured with current branding and synthetic fixtures.
- [ ] Full 66-locale built-in pack (59 full base + 7 sparse regional deltas, 3 RTL: `ar`, `fa`, `ur`; excluding `ru` and `he`) validated with `scripts/ci/check_locales.py --strict`, plus Preferences → Language drop-in actions and live switching per [`localization.md`](localization.md).

---

## 6-Stage Incremental Migration Playbook

When migrating an existing application into CaelApps without a risky big-bang rewrite, execute one stage per commit/PR:

1. **Stage 1 — Identity, Paths & Repo Baseline:** Rename to `Cael<Tool>` / `cael<tool>`, nest runtime dirs under `Cael/` (`cael/`), set up git hooks + local path remapping, run `bootstrap-repo.ps1`, add standard README/CHANGELOG/license headers, generate rounded-squircle icons via [`templates/generate-icon.ps1`](../templates/generate-icon.ps1).
2. **Stage 2 — Privacy, Safe I/O & Launch Defaults:** Audit zero-telemetry posture, convert saves to atomic writes + pre-open path validation, apply WebView GPU-off + ephemeral/incognito defaults + strict CSP (or CLI Tier 2B stream/exit-code baseline).
3. **Stage 3 — Semantic Tokens & Zero-Flash Theme Sync:** Drop in [`templates/base-tokens.css`](../templates/base-tokens.css) and `default.css` + `high-contrast.css` (or map Native GUI 6-group palette structs). Replace hardcoded hex colors, add `System`/`Light`/True-Black `Dark` + OS titlebar sync, eliminate startup white flash.
4. **Stage 4 — Accessibility & Themed Dialogs:** Add `#skip-link`, landmarks, `#sr-announcer`, `:focus-visible`, modal focus traps, roving `tabindex`, `forced-colors`, `prefers-reduced-motion` (or UIA/AT-SPI2 on Native GUIs). Replace OS message boxes with themed in-app dialogs bound to `(version, tab_id)`.
5. **Stage 5 — Chrome, Modals, Shortcuts & Microcopy:** Align Preferences category order and About modal, reserve global shortcuts, ensure context-menu/button/keyboard parity, and do a plain-English microcopy + ellipsis + explicit-verb pass.
6. **Stage 6 — Theme Pack, CI Gate & Tier 3 Polish:** Add remaining themes from [`templates/themes/`](../templates/themes/), enable [`templates/theme_contrast_test.rs`](../templates/theme_contrast_test.rs) in CI, then add applicable Tier 3 features (Command Palette, user CSS, single-instance IPC, opt-in RAM metrics, GPU toggle, Zen mode, Light/Dark screenshots).
