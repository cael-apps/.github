# CaelApps Ecosystem Guidelines

This handbook defines the shared **brand, visual design system, human interface guidelines (HIG), accessibility standard, trust & performance UX, CLI/TUI conventions, and migration checklists** for all applications in `cael-apps`.

It is the product and UX counterpart to [`STANDARDS.md`](../STANDARDS.md):

| Document | Scope |
| --- | --- |
| [`STANDARDS.md`](../STANDARDS.md) | GitHub org/repo rules, rulesets, app identity & runtime paths, backend Rust security hardening, privacy hygiene, CI/release pipelines |
| `guidelines/` (this handbook) | Brand & iconography, microcopy & docs, design tokens & theming, desktop chrome & interaction, WCAG 2.1 AA accessibility, trust & performance UX, CLI/TUI contracts, migration checklists |
| [`templates/`](../templates/) | Reusable starter assets: 12 WCAG-verified CSS themes, `base-tokens.css`, `generate-icon.ps1`, `theme_contrast_test.rs`, plus hooks & config templates |

Every guide uses concrete tokens, numerical thresholds, and checkable criteria so both **humans** and **AI coding agents** can implement and audit Cael apps consistently.

---

## Requirement Keywords

The key words **MUST**, **MUST NOT**, **SHOULD**, **SHOULD NOT**, and **MAY** are used as normative requirements:

- **MUST** / **MUST NOT** — Non-negotiable requirement for the stated compliance tier.
- **SHOULD** / **SHOULD NOT** — Strong default; deviations require a clear, documented reason.
- **MAY** — Optional pattern or archetype-specific enhancement.

---

## Compliance Tiers

CaelApps uses a **tiered compliance model** so minimal utilities and CLI tools stay lean without sacrificing security, accessibility, or brand consistency:

| Tier | Applies To | Summary |
| --- | --- | --- |
| **Tier 1 — Universal Core (`MUST`)** | Every Cael app (GUI, CLI, TUI) | Naming/paths, plain-English voice, zero telemetry, offline-first posture, atomic file writes, safe path validation, README/CHANGELOG/license conventions |
| **Tier 2A — Desktop GUI Core (`MUST`)** | Every GUI app | Unified `Default` palette, `System`/`Light`/True-Black `Dark`, zero startup flash, `High Contrast` and/or Boost Contrast, WCAG 2.1 AA CI test, keyboard & screen-reader accessibility, themed in-app dialogs, Preferences + About modals (with user-triggered `Check for Updates…` and `GitHub Repository`), reserved shortcuts, stack-equivalent CSP & low-memory/ephemeral defaults |
| **Tier 2B — CLI / TUI Core (`MUST`)** | Every CLI or TUI app | `-h`/`--help`, `-V`/`--version`, `NO_COLOR`/`--no-color`, `stdout`/`stderr` discipline, standard exit codes (`0`/`1`/`2`/`130`), non-TTY safety, text status prefixes, TUI terminal cleanup & fallback |
| **Tier 3 — Full Suite (`SHOULD` / `MAY`)** | Apps as appropriate by size or archetype | Full 12-theme pack + user CSS, `Ctrl+K` Command Palette, tabbed browsing + single-instance IPC, unified status bar with opt-in RAM metrics, runtime GPU toggle + dual UDFs + COM memory target, Focus/Zen mode, external link confirm, Always-on-Top |

### Tier 2A Per-Stack Equivalence Matrix

Pure Rust + `tao`/`wry` + vanilla HTML/CSS/JS is preferred for minimal single-binary desktop apps. **Tauri v2** (with vanilla HTML/CSS/JS, zero Node.js runtime) and **native Rust GUIs** are explicitly permitted. Where mechanisms differ by stack, Tier 2A requires equivalent outcomes:

| Requirement | `tao` + `wry` (Preferred) | Tauri v2 (Vanilla JS/CSS) | Native Rust GUI |
| --- | --- | --- | --- |
| **CSP / Active Content Hardening** | Fresh 128-bit per-render CSP nonce (`default-src 'none'`; no `'unsafe-inline'` scripts) | Strict static `tauri.conf.json` CSP (no `'unsafe-inline'` scripts, no remote origins) | N/A (no embedded web runtime; still sanitize untrusted rich content/URLs) |
| **Theming & Contrast Gate** | CSS 27-token contract + [`theme_contrast_test.rs`](../templates/theme_contrast_test.rs) | CSS 27-token contract + [`theme_contrast_test.rs`](../templates/theme_contrast_test.rs) | 6-group semantic palette struct + Rust unit test enforcing `>= 4.5:1` WCAG AA |
| **Accessibility** | HTML/ARIA landmarks, focus traps, `#sr-announcer`, `forced-colors`, `prefers-reduced-motion` | HTML/ARIA landmarks, focus traps, `#sr-announcer`, `forced-colors`, `prefers-reduced-motion` | Expose OS accessibility tree (Windows UIA / Linux AT-SPI2 via native widgets or AccessKit), keyboard nav, high-contrast & reduced-motion sync |
| **Low-Memory & Privacy Defaults** | GPU-off by default, ephemeral/incognito profile by default, trimmed browser flags/caches | GPU-off by default, incognito WebView by default, trimmed browser flags/caches | Avoid unnecessary GPU/cache allocation; keep drafts in memory; zero hidden persistence |

---

## Reading Paths

| Goal | Read These First |
| --- | --- |
| **New Desktop GUI app** | `README.md` → `brand-and-voice.md` → `design-tokens-and-theming.md` → `form-and-interaction.md` → `accessibility.md` → `function-performance-and-trust.md` → `localization.md` → `migration-checklist.md` |
| **Migrating an existing GUI app** | `migration-checklist.md` (6-stage playbook) + the specific topic guide for each stage |
| **New CLI or TUI tool** | `README.md` → `brand-and-voice.md` → `cli-and-tui.md` → `accessibility.md` (CLI/TUI section) → `migration-checklist.md` |
| **AI Coding Agent quick-load** | Load `STANDARDS.md` + `guidelines/README.md` + `guidelines/migration-checklist.md`, plus only the topic guides matching the surface you are changing |

---

## Handbook Index

1. [**Brand, Voice & Documentation**](brand-and-voice.md) — Brand pillars, naming & paths summary, rounded-squircle iconography system, screenshots & fixtures, plain-English microcopy, standard repo documentation.
2. [**Design Tokens & Theming**](design-tokens-and-theming.md) — Light / True-Black Dark / System sync, zero startup flash, canonical 27-token CSS contract, Native Rust GUI 6-group mapping, typography & density, 12-theme pack & user CSS overrides.
3. [**Form & Interaction**](form-and-interaction.md) — Window shell & chrome, 3 app archetypes (document, inspector/data, focused utility), themed in-app dialogs, Preferences & About modals, Command Palette, context-menu parity, reserved global shortcuts.
4. [**Accessibility (WCAG 2.1 AA)**](accessibility.md) — Contrast & non-color cues, Boost UI Contrast & High Contrast theme, `forced-colors` & `prefers-reduced-motion`, keyboard/focus management, ARIA/screen-reader landmarks, Native GUI UIA/AT-SPI2, CLI/TUI accessibility.
5. [**Function, Performance & Trust**](function-performance-and-trust.md) — Offline-first & zero-telemetry UX, Security & Privacy UX, stack-equivalent CSP, split WebView low-memory/ephemeral contract, lazy rendering, atomic saves & state guards, OS integration.
6. [**CLI & TUI Standards**](cli-and-tui.md) — Standard flags, `stdout`/`stderr` discipline, exit codes, TTY/pipe safety, conditional contracts (`--json`, config precedence), TUI cleanup, color fallbacks, and keybindings.
7. [**Localization (i18n & RTL)**](localization.md) — Offline-first JSON catalog schema, `common.*`/`<app>.*` namespaces, CLDR plural rules, Do-Not-Translate glossary, formatting boundaries, RTL/logical CSS rules, drop-in security caps, 66-locale roster (excluding `ru` and `he`), and Preferences UX contract.
8. [**Migration & Compliance Checklist**](migration-checklist.md) — Tiered `- [ ]` audit lists and a 6-stage incremental migration playbook.

---

## Shared Starter Assets (`templates/`)

| Asset | Purpose |
| --- | --- |
| [`templates/themes/`](../templates/themes/) | 12 WCAG 2.1 AA verified `.css` themes (`default.css` through `tokyo-night.css`) + [`README.md`](../templates/themes/README.md) |
| [`templates/base-tokens.css`](../templates/base-tokens.css) | Vanilla CSS starter: `:root` font/density/radius tokens, fallback `Default` light/dark, scrollbars, `.sr-only` / `#skip-link`, `:focus-visible`, `data-contrast="high"`, `forced-colors`, `prefers-reduced-motion`, modal/toast baseline |
| [`templates/generate-icon.ps1`](../templates/generate-icon.ps1) | PowerShell 5.1 generator producing multi-frame `icon.ico`, `icon_64.rgba`, and optional Linux `icon-512.png` / `icon-256.png` / `icon-128.png` (never upscales) |
| [`templates/theme_contrast_test.rs`](../templates/theme_contrast_test.rs) | Standalone `std`-only Rust test verifying braces, Light/Dark blocks, all 27 tokens, titlebar hex values, and WCAG 2.1 AA contrast ratios |
| [`templates/ci/check_locales.py`](../templates/ci/check_locales.py) | Std-only Python 3 CI validator for localization JSON catalogs (schema, CLDR plurals, placeholders, orphan keys, BiDi/HTML safety, caps, `--strict` completeness) |
