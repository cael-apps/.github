# Design Tokens & Theming

This guide defines the visual system, semantic tokens, typography, density, and theming contract for CaelApps desktop GUIs. Copyable assets live in [`templates/base-tokens.css`](../templates/base-tokens.css), [`templates/themes/`](../templates/themes/), and [`templates/theme_contrast_test.rs`](../templates/theme_contrast_test.rs).

---

## 1. Visual Principles

- **Content first:** Quiet, flat chrome keeps visual weight on the user's document, table, or data—not decorative gradients or heavy shadows.
- **Crisp Light & True-Black Dark (`MUST`, Tier 2A):**
  - Light mode (`Default`) uses pure white canvas (`#ffffff`) with subtle slate chrome (`#f3f4f6` / `#f6f8fa`).
  - Dark mode (`Default`) uses **true black** (`#000000`) canvas for crisp contrast and OLED efficiency, paired with near-black elevated surfaces (`#0a0a0a` / `#0b0d10`).
- **Unified `Default` theme (`MUST`, Tier 2A):** Every Cael GUI app ships the same neutral/blue `Default` theme so sibling windows look like one cohesive suite. Per-app color personality belongs in the app icon (and optionally one bonus signature theme).
- **OS `System` theme synchronization (`MUST`, Tier 2A):** Default to `System` mode, following OS dark/light preference live (Windows DWM titlebar / optional Mica; Linux GTK / `gsettings` preference) and syncing window frame, chrome, content, syntax palettes, and embedded diagrams.
- **Zero white flash on startup (`MUST`, Tier 2A):** Set the native window background color and initial `<html data-theme="...">` attribute **before** first paint using the resolved active theme's `--bg` value. Never render a white splash frame when launching in Dark mode.

---

## 2. Canonical 27-Token CSS Contract

All WebView themes define the exact same **27 CSS custom properties** inside both `html[data-theme="light"]` and `html[data-theme="dark"]` (each paired with matching `color-scheme: light;` or `color-scheme: dark;`).

> **Why all 27 keys even on non-document apps?** Keeping the full 27-token schema in every `.css` file guarantees 100% drop-in portability across all CaelApps. A user's custom theme written for one Cael app works immediately in every other Cael app without missing-variable fallbacks—even if an app never renders `--quote-border` or `--code-bg`.

### Default Theme Token Reference

| Role | Token | Light (`default.css`) | Dark (`default.css`) | Usage |
| --- | --- | --- | --- | --- |
| **Surfaces** | `--bg` | `#ffffff` | `#000000` | Primary canvas / viewport / native window fill |
| | `--bg-elevated` | `#f6f8fa` | `#0b0d10` | Sidebars, modals, popovers, cards, toasts |
| | `--bg-toolbar` | `#f3f4f6` | `#0a0a0a` | Top toolbar, tab bar, status bar, OS titlebar match |
| | `--bg-hover` | `#eaeef2` | `#1a1e24` | Hovered buttons, list rows, menu items |
| | `--bg-active` | `#ddf4ff` | `rgba(56, 139, 253, 0.22)` | Active tab/selection/toggle tint |
| **Ink** | `--text` | `#1f2328` | `#f0f3f6` | Primary text and icons |
| | `--text-muted` | `#59636e` | `#939ca6` | Secondary labels, metadata, captions, placeholders |
| **Borders** | `--border` | `#d0d7de` | `#262b33` | Primary separators, modal/popover outlines, inputs |
| | `--border-muted` | `#e5e8eb` | `#1a1e24` | Subtle internal hairlines, nested control edges |
| **Accent** | `--accent` | `#0969da` | `#58a6ff` | Primary actions, active borders, links, focus ring |
| | `--accent-fg` | `#ffffff` | `#000000` | Foreground text/icons placed directly on `--accent` |
| **Content / Data** | `--code-bg` | `#f6f8fa` | `#0d1015` | Code blocks, monospaced detail boxes, editors |
| | `--inline-code-bg` | `rgba(175, 184, 193, 0.2)` | `rgba(139, 148, 158, 0.24)` | Inline code chips, keycap badges |
| | `--quote-border` | `#d0d7de` | `#30363d` | Blockquote left rule / subtle indentation bar |
| | `--table-alt` | `#f6f8fa` | `#0a0c10` | Alternating table row striping |
| **Elevation** | `--shadow` | `0 8px 24px rgba(140, 149, 159, 0.2)` | `0 8px 28px rgba(0, 0, 0, 0.75)` | Floating popovers, dialogs, toasts |
| **Find / Highlight** | `--find-bg` | `#fff8c5` | `rgba(210, 153, 34, 0.35)` | Passive search/find match highlight |
| | `--find-active-bg` | `#ff9632` | `#d29922` | Active/focused search match background |
| | `--find-active-fg` | `#1f2328` | `#000000` | Foreground text on active search match |
| **Semantic Status** | `--alert-note` | `#0969da` | `#2f81f7` | Informational callouts, info icons |
| | `--alert-tip` | `#1a7f37` | `#3fb950` | Success, additions, positive states |
| | `--alert-important` | `#8250df` | `#a371f7` | Important callouts, notable highlights |
| | `--alert-warning` | `#956400` | `#d29922` | Warnings, unsaved/conflict alerts, pending caution |
| | `--alert-caution` | `#cf222e` | `#f85149` | Errors, destructive actions, deletions |
| **Scrollbars** | `--scrollbar-track` | `#f6f8fa` | `#0a0a0a` | Scrollbar track background |
| | `--scrollbar-thumb` | `#c5cdd6` | `#2b313a` | Scrollbar thumb resting color |
| | `--scrollbar-thumb-hover` | `#9aa5b1` | `#444d5a` | Scrollbar thumb hovered color |

### Implementation Rule
Application stylesheets **MUST NOT** hardcode semantic hex colors (such as `#d97706` for warnings or `#dc2626` for errors). Reference the CSS custom properties so every theme, Boost UI Contrast, and print override automatically applies.

---

## 3. Native Rust GUI Semantic Mapping

Non-WebView native Rust GUIs are **exempt** from CSS custom property files and [`templates/theme_contrast_test.rs`](../templates/theme_contrast_test.rs), but **MUST** map their theme struct to these 6 semantic groups (Light + True-Black Dark) and verify WCAG 2.1 AA (`>= 4.5:1`) with a Rust unit test:

| Group | Maps From CSS Tokens | Role |
| --- | --- | --- |
| **Canvas** | `--bg` | Main window & content background |
| **Elevated Surface** | `--bg-elevated`, `--code-bg`, `--table-alt` | Sidebars, dialogs, cards, zebra rows |
| **Chrome & Borders** | `--bg-toolbar`, `--bg-hover`, `--bg-active`, `--border`, `--border-muted` | Toolbars, tab bars, hover/active states, hairlines |
| **Ink** | `--text`, `--text-muted` | Primary and secondary readable text |
| **Accent** | `--accent`, `--accent-fg` | Primary actions, links, selection edges, focus ring |
| **Semantic Status** | `--alert-note`, `--alert-tip`, `--alert-important`, `--alert-warning`, `--alert-caution` | Info, success, important, warning, error states |

---

## 4. Typography, Density & Geometry

Every CaelApp ships with bundled, offline-first **Atkinson Hyperlegible Next** and **Atkinson Hyperlegible Mono** variable `.woff2` fonts (SIL OFL 1.1, weights `200 800`, upright + italic) served via `/cael/fonts/...` from `cael-ui`:

```css
--ui-font: "Atkinson Hyperlegible Next", "Segoe UI Variable", "Segoe UI", system-ui, -apple-system, sans-serif;
--body-font: var(--ui-font);
--content-font: var(--ui-font);
--code-font: "Atkinson Hyperlegible Mono", "Cascadia Mono", "Consolas", "Courier New", monospace;
```

- **Native fallback scripts (`MUST`):** Keep OS native fallback families immediately after Atkinson so non-Latin scripts (Arabic, Cyrillic extensions, CJK, Devanagari, Thai, etc.) render cleanly with zero tofu. Keep `font-src 'self'` (or the app's custom protocol origin) with zero external requests and zero telemetry.
- **Separate UI vs. Content font (`MUST`):**
  - Chrome-only apps (`CaelBit`, `CaelCSV`, `CaelDIR`, `CaelJSON`) expose **UI Font** and **Monospace Font** in **Preferences → Appearance** via the shared `CaelUI` helper.
  - Document/text-rendering apps (`CaelMark` and any future text-rendering app) **MUST** configure **UI Font** (`--ui-font`), **Content / Reading Font** (`--content-font` / `--body-font`), and **Monospace / Code Font** (`--code-font`) separately.
  - Standalone HTML exports (`--export-html`) **MUST** remain lightweight using CSS font stacks only (never base64-embed multi-MB `.woff2` files by default).
- **Custom CSS & theme specificity:** When a font preference is `"default"`, JS **MUST** call `style.removeProperty(...)` rather than setting Atkinson inline, so `custom.css` and user `.css` themes overriding `--ui-font` / `--body-font` / `--content-font` / `--code-font` take effect without `!important`.
- **Portable drop-in `fonts/` folders & security invariants (`MUST`):**
  - Directories (app-specific overrides shared on `(family, weight, style)`):
    - Windows: `%APPDATA%\Cael\fonts\` (shared) and `%APPDATA%\Cael\Cael<Tool>\fonts\` (app)
    - Linux: `~/.config/cael/fonts/` (shared) and `~/.config/cael/cael<tool>/fonts/` (app)
  - Directory hardening: Reuse `cael_core::util::ensure_safe_dir` / `ensure_safe_shared_dir` (reject UNC/device paths, NTFS ADS colons, symlinks/reparse points, and multi-hop symlink traversal before and after `create_dir_all`).
  - Strict extension allowlist (`.woff2`, `.ttf`, `.otf` only — reject `.svg`, `.eot`, `.woff`, scripts, and unknown extensions) and magic-byte verification (`wOF2`, `\x00\x01\x00\x00`, `true`, `OTTO`).
  - Resource caps: 8 MiB per file, 32 files per directory, 64 files total, 64 MiB total in memory.
  - Family-name sanitization via `cael_core::fonts::sanitize_font_family` (length cap, strip control and BiDi override/isolate characters, forbid `;`, `{`, `}`, `\`, quotes, `<`, `>`, `` ` ``, `/*`, `*/`). Apply in JS exclusively via `style.setProperty` / `FontFace` / safe DOM APIs.
  - Opaque serving route: serve drop-in font bytes strictly via opaque allowlisted IDs (`/cael/user-fonts/<id>`) with `X-Content-Type-Options: nosniff`, `Cache-Control: no-store`, and `font-src 'self'`. Never expose `file://` URLs or full local paths in IPC, warnings, logs, or UI.
- **Lazy system enumeration:** Discover OS fonts lazily when Preferences opens (`cael_core::fonts::list_system_fonts`: DirectWrite `IDWriteFactory` + `IsMonospacedFont()` on Windows; `fc-list` on Linux) — zero startup cost.
- **Tabular figures (`SHOULD`):** Apply `font-variant-numeric: tabular-nums` to counters, zoom percentages, line numbers, numeric table columns, and performance metrics so live updates do not jitter layout.
- **Density & Spacing Baseline (`SHOULD`):**

| Element | Recommended Value |
| --- | --- |
| Top toolbar height | `36px` (`--toolbar-height`) |
| Toolbar / compact button height | `26px` (`24px` minimum clickable target) |
| Border radius — buttons / compact controls | `5px` (`--radius-sm`) |
| Border radius — inputs / detail boxes / pills | `6px` (`--radius-md`) |
| Border radius — toast notifications | `8px` (`--radius-toast`) |
| Border radius — modal cards / popovers | `10px` (`--radius-lg`) |
| Border radius — floating exit / status pills | `999px` (`--radius-pill`) |
| Custom scrollbar width | `10px` (thumb `border: 2px solid var(--scrollbar-track)`) |
| Tab bar height (when shown) | `32px` |
| Resizable sidebar bounds | `180px` min – `520px` max (default `250px`) |

- **Modal Backdrop Blur (`data-backdrop-blur="on|off"`):** **MUST default to `off`**. Compositor backdrop blur is expensive under software rendering (when GPU acceleration is off by default). Expose blur strictly as an opt-in toggle under **Preferences → Performance**.

---

## 5. Theming Tiers & Extensibility

- **Tier 2A (`MUST`):**
  - `System`, `Light`, and True-Black `Dark` mode selection (`html[data-theme="light|dark"]` + `color-scheme`).
  - Unified `Default` theme matching [`templates/themes/default.css`](../templates/themes/default.css).
  - `High Contrast` theme and/or **Boost UI Contrast** (`data-contrast="high"`).
  - Automated CI contrast integrity test verifying `>= 4.5:1` across all 10 required foreground/background pairs in both Light and Dark modes (plus `text/find-bg >= 4.5:1` on `high-contrast`).
- **Tier 3 (`SHOULD`):**
  - Ship all 12 built-in themes from [`templates/themes/`](../templates/themes/) (`Default`, `Catppuccin`, `Dracula`, `GitHub`, `Gruvbox`, `High Contrast`, `Nord`, `One Dark`, `Paper`, `Sepia`, `Solarized`, `Tokyo Night`).
  - Load drop-in user themes from both the shared publisher directory (`%APPDATA%\Cael\themes\` / `~/.config/cael/themes/`) and the app-specific directory (`<config_dir>/themes/`), with precedence **`app > shared > built-in`**, plus optional `<config_dir>/custom.css` override.
  - Enforce pre-open directory/file hardening (reject UNC/device paths, NTFS ADS colons, symlinks, and reparse points), ignored OS junk (`desktop.ini`, `thumbs.db`, `.DS_Store`, `README.md`), strict UTF-8, ASCII slug stems (`[a-z0-9_-]`, 1–64 chars), resource caps (**2 MiB** per file, **32** files/dir, **64** total, **256** scanned entries, **32** warnings), BiDi/control-stripped `/* @name: Display Name */` headers (first 5 lines, max 64 chars), and basename-only BiDi-stripped load warnings (`shared/<file>` / `app/<file>`).
  - Expose standardized **Preferences → Appearance** controls (`Open Themes Folder`, optional `Open custom.css`, `Export Current Theme…`, `Reload Themes`, inline `#pref-themes-status`, and `#pref-themes-warnings`) backed by `cael_core::themes` and `window.CaelUI.buildThemeActionsSection`.
- **App Signature Theme (`MAY`):**
  - An app **MAY** add **one** optional bonus theme derived from its signature icon accent color. It **MUST NOT** replace `Default` as the out-of-the-box theme.

### Configurable Light & Dark Accent Colors (`SHOULD`, Tier 3 / `cael-kit`)
Apps using `cael-kit` (`>= v0.9.0`) **SHOULD** expose independent **Light Accent** (`accent_light`) and **Dark Accent** (`accent_dark`) controls directly under **Color Theme** in **Preferences → Appearance**:

- **Config defaults:** Both default to `"default"` (**Theme Default**), emitting zero override CSS so built-in and user themes retain their native accents.
- **Canonical 8 WCAG 2.1 AA presets (`>= 4.5:1`):** `blue` (`#0969da` / `#58a6ff`), `emerald` (`#0d7a52` / `#2dd49c`), `teal` (`#0c7489` / `#38d9e8`), `amber` (`#9a5b00` / `#f5b83d`), `coral` (`#c82829` / `#ff7b72`), `rose` (`#c12767` / `#f778ba`), `violet` (`#7c3aed` / `#b392f0`), and `slate` (`#475569` / `#cbd5e1`).
- **Custom hex support:** Provide a native `<input type="color">` picker alongside a `#rrggbb` hex input (`#rgb` expands to `#rrggbb`). Sanitize strictly on the backend via `cael_core::themes::sanitize_accent_pref` (rejecting CSS injection, non-ASCII, BiDi controls, and invalid lengths back to `"default"`).
- **Token derivation:** Override `--accent`, `--accent-fg` (`#000000` or `#ffffff`, chosen automatically by WCAG contrast ratio), and `--bg-active` (`rgba(r, g, b, 0.14)` in Light mode, `rgba(r, g, b, 0.24)` in Dark mode) together so selected rows, active tabs, focus rings, and primary buttons remain cohesive.
- **Precedence & zero-flash startup:** Inject accent overrides server-side **strictly between base theme CSS and `custom.css`** (`cael_core::themes::render_theme_style_payload` or `render_accent_override_css`), using zero hardcoded hex colors in app chrome CSS.
- **Accessibility & shared UI:** Reuse `window.CaelUI.buildAccentPrefsSection` (localized via `common.prefs.accent.*` across all 66 locales, supporting both live `onChange` and `controlled` modal draft modes), display a non-blocking warning when a custom color drops below `4.5:1` contrast against `#ffffff` / `#000000`, mark active swatches with a non-color `✓` indicator, and preserve `@media (forced-colors: active)` overrides.

---

## 6. Automated Theme Verification

Drop [`templates/theme_contrast_test.rs`](../templates/theme_contrast_test.rs) into your repository's `tests/` folder. With zero external dependencies (`std`-only), it verifies:

1. Balanced braces and presence of both `light` and `dark` blocks.
2. Presence of all 27 canonical CSS tokens in both blocks.
3. Valid hex values for OS titlebar synchronization (`--bg-toolbar` fallback `--bg`, plus `--text`).
4. WCAG 2.1 AA (`>= 4.5:1`) contrast for all 10 critical pairs (`text/bg`, `text/bg-toolbar`, `text-muted/bg`, `text-muted/bg-elevated`, `text-muted/bg-toolbar`, `accent/bg`, `accent-fg/accent`, `alert-warning/bg-toolbar`, `alert-tip/bg-elevated`, `alert-caution/bg-elevated`), plus `text/find-bg >= 4.5:1` for `high-contrast`.
5. Presence of `default.css`.
