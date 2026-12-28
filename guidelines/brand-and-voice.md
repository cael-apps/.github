# Brand, Voice & Documentation

This guide covers CaelApps identity, iconography, screenshots, UI microcopy, and standard repository documentation. For canonical naming rules, Winget IDs, and runtime directory paths, see [`STANDARDS.md` Section 3](../STANDARDS.md#3-app-identity--runtime-paths).

---

## 1. Brand Pillars

Every Cael app—whether a document viewer, data tool, focused utility, or CLI/TUI—**MUST** reflect four principles:

1. **Small & Fast:** Single portable Rust binaries with zero Electron or Node.js runtime overhead.
2. **Offline-First & Zero Telemetry:** No analytics, crash reporters, or background/startup network requests.
3. **Secure & Private by Default:** Safe untrusted-input handling, explicit consent for external actions, and local-only user state.
4. **Calm & Direct:** Quiet, content-first interfaces and plain-English copy free of hype, clutter, or dark patterns.

---

## 2. App Identity & Naming

Follow the canonical conventions in [`STANDARDS.md` Section 3](../STANDARDS.md#3-app-identity--runtime-paths):

- **Display name:** `Cael<Tool>` (e.g., `CaelMark`). Use in window titles, About modals, installers, and README headings.
- **Crate / binary / repo name:** `cael<tool>` (lowercase, e.g., `caelmark`).
- **Winget identifier:** `Cael.Cael<Tool>` (e.g., `Cael.CaelMark`).
- **Runtime paths:** Nested under `Cael\Cael<Tool>\` on Windows (`%APPDATA%` / `%LOCALAPPDATA%`) and `cael/cael<tool>/` on Linux (`~/.config` / `~/.local/share`).
- **Alphabetical org catalogs:** Organization-wide application lists (including `.github/profile/README.md` and cross-app lists in handbook docs) **MUST** be kept alphabetized by display name (`CaelBit`, `CaelCSV`, `CaelDIR`, `CaelJSON`, `CaelMark`, …).
- **Org profile catalog icons:** Every GUI application row in `.github/profile/README.md`'s `## Applications` table **MUST** display its `48×48` px squircle icon (`alt=""`) stacked above the bold linked app name inside the centered `App` column (`| :---: |`, `[<img src="..." width="48" height="48" alt=""><br>**Cael<Tool>**](...)`), pulling `icon-128.png` from the repository's `main` branch (`assets/icon-128.png`, or `app/icons/icon-128.png` for Tauri apps). CLI/TUI tools without an app icon omit the image and `<br>`.

Apps **MUST NOT** store preferences, caches, or logs directly at the root of `%APPDATA%`, `%LOCALAPPDATA%`, `~/.config`, or `~/.local/share` outside the `Cael`/`cael` publisher folder.

---

## 3. Iconography System

CaelApps uses a **shared silhouette with per-app signature color** so sibling apps read as one family in launchers while remaining immediately distinguishable on taskbars and Alt-Tab switchers.

### Organization Logo
The parent **CaelApps** mark is a geometric `CA` monogram (`C` in `#F0F3F6`, `A` in `#58A6FF` matching the unified `Default` accent) on the standard `#14171C` → `#1C2128` dark charcoal canvas. Canonical assets live in `.github/assets/`:

- `assets/caelapps-avatar.png` / `assets/caelapps-avatar.svg` — `1024×1024` full-bleed tile for GitHub and Forgejo organization avatars (avoids double-borders inside platform-clipped avatar frames).
- `assets/caelapps-icon.png` / `assets/caelapps-icon.svg` — `1024×1024` transparent-corner rounded squircle with metallic rim for READMEs, documentation, and publisher branding.

Rebuild both PNGs deterministically with:

```powershell
Set-Location C:\path\to\cael-apps\.github
powershell -ExecutionPolicy Bypass -File scripts\build-logo.ps1
```

### Visual Contract (`MUST` for Tier 2A GUI apps)
- **Silhouette:** Dark charcoal rounded squircle (`~22%` corner radius on a square master canvas) with a subtle neutral metallic inner rim.
- **Foreground mark:** One crisp, high-contrast geometric glyph or 2-letter monogram in a **per-app signature accent color** (for example, CaelMark uses cool blue/cyan on dark charcoal; sibling tools pick distinct hues such as amber, emerald, violet, or coral).
- **Legibility:** The foreground mark **MUST** stay recognizable at **`16×16` px** (taskbar/titlebar/favicon size). Avoid thin hairlines, tiny text, and photorealistic clutter.
- **Background:** Keep exterior corners outside the squircle **transparent** (32-bit RGBA PNG).

### Master Asset & Generation Pipeline
- **Master file:** Store `assets/icon-source.png` as a square 32-bit RGBA PNG: **`512×512` px minimum**, **`1024×1024` px recommended**.
- **Generator:** Run [`templates/generate-icon.ps1`](../templates/generate-icon.ps1) (Windows PowerShell 5.1 compatible) to produce derived assets without manual editing:
  - `assets/icon.ico` — multi-frame Windows icon (`16`, `24`, `32`, `48`, `64`, `256` px) embedded via `rc.exe`.
  - `assets/icon_64.rgba` — raw `64×64` RGBA window icon (`16,384` bytes).
  - Linux PNGs (`-EmitLinuxPng`) — emits `icon-512.png`, `icon-256.png`, and `icon-128.png` for hicolor packaging (e.g., `/usr/share/icons/hicolor/512x512/apps/cael<tool>.png`); `icon-128.png` is also used by About dialogs and `.github/profile/README.md`'s `## Applications` table. The script **skips** any output size larger than the source image to avoid upscaling.

```powershell
Set-Location C:\path\to\cael-app
powershell -ExecutionPolicy Bypass -File scripts\generate-icon.ps1 -EmitLinuxPng
```

---

## 4. Screenshots & Fixtures

For Desktop GUI apps (**Tier 2A `SHOULD`**):

- **Light + Dark pair:** Commit `docs/screenshots/light.png` and `docs/screenshots/dark.png` rendered with the **Default** theme at a clean window size (typically `1200×800` or `1280×860`).
- **Current branding:** Re-capture screenshots whenever app name, icon, or primary layout changes so obsolete titles or old chrome never ship in `README.md`.
- **Clean synthetic fixtures:** Populate screenshots using dedicated, PII-free fixture data under `fixtures/` (never personal files, real hostnames, user folder paths, tokens, or proprietary text).

---

## 5. Voice, Microcopy & Error Style

These rules are **Tier 1 `MUST`** across GUI chrome, dialogs, tooltips, CLI help/errors, and docs. For translating source strings into additional locales, CLDR plural forms, RTL rules, and the shared **Do-Not-Translate Technical Glossary**, see [`localization.md`](localization.md).

### Register & Clarity
- Write in **plain, calm, direct English**. Explain what happened and what the user can do next.
- **Define or avoid jargon.** Prefer user-facing descriptions over internal Rust or OS type names (for example, write "4-byte whole number" or "could not save file", not raw `u32` or `ERROR_SHARING_VIOLATION` as the primary headline).
- **Avoid** marketing hype, exclamation marks on routine actions, jokes, or blaming the user.
- **State safety limits plainly:** When an operation cannot overwrite, undo, or access a target (or is blocked for security), say why in one concise sentence.

### Capitalization & Punctuation
- **Title Case** for menus, menu items, tab labels, toolbar labels, dialog titles, and Preferences category headers (e.g., `Reading & Fonts`, `Save As…`, `Check for Updates…`).
- **Sentence case** for descriptions, helper text, banners, tooltips, empty states, and error bodies (e.g., `Keep remote images blocked to prevent tracking requests.`).
- **Trailing ellipsis (`…`, U+2026):** Append to any menu item or button that opens a file picker, dialog, or confirmation before executing (e.g., `Open…`, `Export Standalone HTML…`, `Check for Updates…`). Do not use three ASCII dots (`...`).

### Confirmations & Error Messages
- **Human message first; technical detail second:** Place the plain-English summary in the primary message body and put file paths, exit codes, or OS error strings inside a **selectable monospaced detail block** (GUI) or a secondary indented line on `stderr` (CLI).
- **Explicit action verbs:** Label dialog buttons with the concrete action—e.g., **Save** / **Don't Save** / **Cancel**, **Reload from Disk** / **Keep My Edits**, **Open Link** / **Cancel**. **MUST NOT** use ambiguous `OK` / `Yes` / `No` for destructive or consequential confirmations.
- **Danger styling:** Style irreversible/destructive buttons with the caution semantic role (`--alert-caution` / `.cael-btn-danger`), and avoid making the destructive button the default Enter action.

### About Dialog Standard
Every Desktop GUI app **MUST** present a uniform **About** dialog:
- **Header:** App icon (`28×28` px rounded square served from `/icon-128.png`) + Display Name (`Cael<Tool>`) + version pill (`vX.Y.Z`).
- **Description:** Concise, functionality-focused sentence(s) listing all supported formats and core user capabilities. **MUST NOT** mention implementation details, languages, runtimes, or internal library names (e.g., no `Rust`, `tao/wry`, `WebView2`, `comrak`, `syntect`, or `ammonia`).
- **Actions:** `Check for Updates…` (primary) and `GitHub Repository` (with `title="{url}"` hover tooltip). Both are required across all Desktop GUI CaelApps—including strictly offline apps—because they are explicit user-authorized actions; the strictly offline requirement prohibits non-user-authorized, non-local access.
- **Update check throttling:** `Check for Updates…` **MUST** enforce an in-flight guard, backend cooldown cache (5 min on valid responses, 60 s on errors), and UI button cooldown persisted across modal reopen so repeated clicks cannot spam GitHub's Releases API.
- **License footer & external link confirmation (Option A):** Identical across every Cael app: **`MIT License`** linked directly to the official OSI MIT License (`https://opensource.org/license/mit`) alongside `Fonts: Atkinson Hyperlegible (SIL OFL 1.1)`. All external About links (`GitHub Repository`, `View Release on GitHub`, `MIT License`, and `SIL OFL 1.1`) **MUST** include a `title` URL hover tooltip and open a uniform confirmation dialog showing the exact BiDi-stripped destination URL with **Open in Browser** (primary), **Copy Link** (secondary, with toast), and **Cancel**. Do not add "offline" claims to the About footer.

### Tree View Disclosure Standard
- Expandable tree views across Cael apps **MUST** use `24×24` px disclosure buttons containing `14×14` px SVG chevrons (`CaelUI.ICONS.chevronRight` / `CaelUI.ICONS.chevronDown`) with `aria-expanded` — never tiny Unicode triangles (`▸` / `▾`).

---

## 6. Standard Repository Documentation

Every Cael repository **MUST** include (Tier 1):

- **`LICENSE`** — Explicit open-source license (MIT default across CaelApps).
- **`CHANGELOG.md`** — [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) + [Semantic Versioning](https://semver.org/spec/v2.0.0.html), written so a user can quickly decide whether to update. Group changes under `Added`, `Changed`, `Fixed`, and `Security`.
- **`THIRD_PARTY_LICENSES.md`** — Attribution for any bundled assets, fonts, scripts, or notable third-party dependencies (when vendoring or redistributing assets).
- **`README.md`** containing these sections in order (omit GUI-only sections for CLI/TUI tools):
  1. **Title & one-sentence summary** (what it does, offline/single-binary value proposition, platforms)
  2. **Screenshots** *(GUI only)* — Light + Dark pair side by side
  3. **Highlights** — Concise feature bullets grounded in real capabilities
  4. **Security Model** — Concrete protections against untrusted inputs
  5. **Installation & Usage** — Windows portable `.exe`, Linux `.deb`/`.rpm`/`.tar.gz`, Winget command (when published), CLI flags / examples
  6. **Data Locations** — Exact Windows & Linux config/cache paths
  7. **Keyboard Shortcuts** *(GUI/TUI)* — Scannable table
  8. **Building from Source** — Exact Windows (MSVC) and Linux prerequisites + build/test commands
  9. **Privacy Policy** — Zero-telemetry statement + exhaustive list of any user-initiated network requests
  10. **Code Signing Policy** — Build provenance / SLSA source + maintainer role note
  11. **License** — Link to `LICENSE` and `THIRD_PARTY_LICENSES.md`
