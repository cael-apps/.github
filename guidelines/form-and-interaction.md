# Form & Interaction

This guide defines the desktop shell layout, application archetypes, standard dialogs, Command Palette, context-menu parity, and reserved keyboard shortcuts for CaelApps Desktop GUIs.

---

## 1. Standard Window & Shell Regions

Apps compose only the regions they need—never add empty chrome to imitate a larger tool:

| Region | Tier | Contract |
| --- | --- | --- |
| **Native OS Titlebar** | Tier 2A `MUST` | Sync background/caption colors to `--bg-toolbar` / `--text` (Windows DWM / Linux GTK). Format as `Cael<Tool> - <filename>` (ASCII ` - `, dirty/unsaved prefix `● `). File-based apps **SHOULD** offer `Hidden` / `Filename` / `Full Path` titlebar path modes. |
| **Top Toolbar** | Tier 2A `SHOULD` | Single compact `36px` flat bar (`#toolbar`, `--bg-toolbar`, bottom `1px solid var(--border)`) rendered via `cael-ui` `renderStandardToolbar`. Do **not** duplicate the app icon or brand mark inside the toolbar (they live in the OS titlebar). See **Canonical Toolbar & Menu-Bar Anatomy** below. |
| **Tab Bar** | Tier 3 (multi-doc) | `32px` row (`role="tablist"`). Use **non-nested** `<button role="tab">` with a sibling `24×24px` close button inside each wrapper. Show dirty dot `●`. Support drag-and-drop and `Alt+Shift+Left`/`Right` keyboard reordering. |
| **Resizable Sidebar** | Tier 3 | Width `180`–`520px` (default `250px`), persisted across restarts. Use a `5px` hit target divider (`role="separator"`, `aria-orientation="vertical"`, `aria-valuenow`, pointer + arrow-key resize). Optional tabbed sidebar header (e.g., Outline / Files / Search). |
| **Main Workspace** | Tier 2A `MUST` | Single content pane, or resizable split pane (`20%`–`80%`, persisted `split_ratio`, pointer + keyboard `role="separator"`). |
| **Unified Bottom Status Bar** | Tier 3 (multi-pane) | Single pane-aligned footer replacing stacked ribbons: opt-in perf metrics far left (zero polling when off), active-pane controls aligned with active editor/pane center, document/item summary far right. |
| **Focus / Zen Mode** | Tier 3 (reading/authoring) | Hides toolbar, tab bar, sidebar, and status bar (`Ctrl+Alt+Z`). Exit via `Ctrl+Alt+Z`, `Esc`, or a subtle bottom-right floating exit pill (`border-radius: 999px`). |
| **Start / Empty State** | Tier 2A `SHOULD` | Purposeful landing view with primary **Open…** / **New** actions (lead with the user's most common action), clickable recent-files list with keyboard-reachable **Clear Recent Files** button, and drag-and-drop target hint. |

### Canonical Toolbar & Menu-Bar Anatomy (`cael-ui`)
All multi-command desktop GUIs share the exact `#toolbar` layout provided by `cael-kit` (`cael-ui`'s `renderStandardToolbar` and `openMenuPopover`):

```text
[File] [Edit] [View] [Commands] [About] | [Reload] [Sidebar/Panel] [Find/Filter] | [Secondary/Nav]   …   [App Controls] [− 100% +] [☀ System/Light/Dark] [📌]
```

- **Left group:** Flat `.tb-menu-btn` popover triggers (`File`, `Edit`, `View`, `Commands`, `About`) with hover-scrub and `ArrowLeft`/`ArrowRight` menu switching.
- **Structured `standardActions` slot:** Optional `reload`, `sidebar`, and `find` actions in that exact order after a `.tb-sep` divider, enforced **icon-only** (`15×15` `currentColor` SVG, zero inline text labels, descriptive hover `title` + `aria-label`). Apps whose primary workflow has no document reload/sidebar/find bar (e.g., `CaelBit`) omit `standardActions`.
- **Structured `secondaryActions` slot:** Optional app-specific navigation or quick actions (e.g., `Up` in `CaelDIR`, `Back`/`Forward` in `CaelMark`) placed **after** `standardActions` behind a second `.tb-sep` divider, icon-only by default (opt in with `allowLabel: true` only when justified).
- **No toolbar `Save` buttons:** Saving lives exclusively in `File → Save` and `Ctrl+S` (with the dirty `●` indicator in the titlebar/tab) to avoid redundant toolbar chrome.
- **Right group:** Optional compact app controls (e.g., mode switcher, active file/table chip), **Zoom controls** (`.zoom-group`: `−`, tabular-nums `min-width: 44px` `#btn-zoom-reset`, `+` for `50%`–`250%`), centered fixed-minimum-width **`☀ System`/`Light`/`Dark`** (`#btn-theme`, `min-width: 84px; justify-content: center;`, `Ctrl+Shift+T`) so right-hand controls never shift when cycling theme names, and **`📌` Always on Top** (`#btn-pin`, `Ctrl+Shift+P`).
- **Conformance check:** WebView UI suites call `cael_ui_conformance.assert_standard_toolbar(...)` to verify slot ordering, icon-only standard actions, absent `#btn-save`, trailing `.zoom-group` → `#btn-theme` → `#btn-pin`, and zero horizontal drift when cycling `#btn-theme`.
- **No duplicate brand mark or trailing gear icon:** The app icon and name live in the native OS titlebar, and **`Preferences…`** lives under `File → Preferences… (Ctrl+,)` and `Commands` (`Ctrl+K`) rather than a trailing `⚙` button.

---

## 2. Application Archetypes

Do **not** force document-viewer chrome onto every Cael app. Match your layout to the closest archetype:

| Archetype | Example | Core Regions & Patterns | Skip / Optional |
| --- | --- | --- | --- |
| **Document Viewer / Editor** | CaelMark | Toolbar, optional tabs + single-instance IPC, Outline/Files/Search sidebar, reading-width presets (`680` / `860` / `1120px` / `100%`), split live preview, Find in Page, Export/Print, Zen mode | N/A (full reference) |
| **Inspector / Table / Data Tool** | Generic data/process inspector | Compact target/session bar, master-detail or split panes, configurable/sortable/resizable/reorderable columns, collapsible nested groups (start collapsed when large), immediate-effect inline edits, right-click menus with button parity, warning/error-badged log panel | Reading width, Print/PDF, Outline TOC, Zen mode |
| **Focused Utility** | Single-task converter, checker, launcher | Single window, compact toolbar or header, primary workflow surface, Preferences + About modals | Tabs, sidebar, Command Palette (if `< 10` commands), status bar |

---

## 3. Standard Dialogs & Overlays

### Themed In-App Dialogs (`MUST`, Tier 2A)
Native OS message boxes (`MessageBoxW`, `rfd::MessageDialog`) ignore Dark mode and custom themes. Replace confirmation, warning, and error popups with **themed in-app modal dialogs** (`role="dialog" aria-modal="true" aria-labelledby="..."`):

- **Levels:** `info` (`--alert-note`), `warning` (`--alert-warning`), and `error` (`--alert-caution`), each paired with an icon so color is never the sole cue.
- **Structure:** Header (icon + Title Case heading + close button), plain-English message body (`Sentence case`), optional selectable monospaced detail block (`--code-bg`, max height with scroll), and right-aligned explicit-verb action buttons.
- **Danger actions:** Style destructive buttons with `.cael-btn-danger` (`--alert-caution`) and never bind `Enter` directly to irreversible deletion.
- **Async state guard (`MUST`):** Bind every pending dialog continuation to the current `(doc_version, tab_id)` (or equivalent state token) so closing/reloading/switching documents never applies a stale confirmation to the wrong target.

*(Native OS file pickers — Open / Save As / Folder dialogs — remain platform-native.)*

### Preferences Modal (`MUST`, Tier 2A)
Use a left-sidebar category list (`aria-current="page"` on active item) opened via **`Ctrl+,`** or menu. **Sort sidebar categories alphabetically by their localized display label** using `Intl.Collator(activeLocale, { sensitivity: "base", numeric: true })` (handled automatically by `cael-ui`'s `openPrefsModal` / `orderPrefsCategories`). Opening Preferences without an explicit target tab **MUST** select the first alphabetically sorted category for the active locale (re-sorting live on language switches while preserving the open tab). Alphabetizable Preferences pickers — **Display language** (after `System default`), **Color Theme** (after `Default`, within built-in/custom groups), and **Font** optgroups (after built-in presets) — **MUST** also be sorted alphabetically by displayed label via `Intl.Collator(activeLocale, { sensitivity: "base", numeric: true })`. Include only the categories that apply:

- **Appearance** — Theme mode (`System` / `Light` / `Dark`), Color Theme picker, Boost UI Contrast (WCAG 2.1 AA)
- **Behavior** — Default view mode, tab behavior, titlebar path mode, session restore, scroll memory
- **Language** — Display language picker (`System default (<Native Name>)` + built-in and drop-in locales), Open Locales Folder, Export Translation Template…, Export Current Locale…, Reload Locales (`cael-ui` `buildLanguagePrefsCategory`)
- **Performance** — GPU hardware acceleration toggle (Tier 3), modal backdrop blur toggle (default off), inactive tab eviction, opt-in status-bar RAM metrics
- **Print / Export** — Only when app prints or exports formatted output
- **Security** — Strict Offline Mode, external link confirmation, ephemeral WebView profile toggle, Clear History & Recent Files
- **Windows / Desktop** — Per-user file/MIME association toggle (label adapts to OS)
- **App-Specific Categories** — e.g., `Reading & Fonts`, `Editor`, `Table Defaults`

### About Modal (`MUST`, Tier 2A)
Include the app icon, display name (`Cael<Tool>`), version badge, concise one-line description, repository and license links, and (if the app supports updates — **Tier 3 `SHOULD`**) an opt-in **Check for Updates…** button. Never check for updates automatically on open.

### Command Palette (`SHOULD`, Tier 3 — when app has ≥ ~10 commands/views)
- Open via **`Ctrl+K`**, dismissed with **`Esc`**.
- Use a semantic modal input + `<button role="option">` result rows with clear category badges and keyboard navigation (`Up` / `Down` / `Enter` / `Home` / `End`).
- Standard prefix convention (use applicable prefixes):
  - `>` — Commands & toggles
  - `@` — Color themes
  - `#` — Document headings / symbols / sections
  - *(no prefix)* — Workspace items, recent files, or mixed search

### Context Menus & Parity (`MUST` when context menus exist)
Every action available in a right-click context menu **MUST** also be reachable via a visible button/toolbar/menu control and via keyboard (**`Shift+F10`** or the Menu key). Never hide essential workflows exclusively inside right-click menus.

### Find Bar & Toasts (`SHOULD`, Tier 3)
- **Find Bar (`Ctrl+F`):** Floating, non-modal search bar (`role="search"`) with match count (`tabular-nums`), previous/next buttons, and `Esc` to dismiss (restoring focus to content).
- **Toast Notifications:** Non-blocking bottom-right pill (`.cael-toast`, `border-radius: 8px`) auto-dismissing transient confirmations (e.g., `Copied to clipboard`, `Saved`). Never place critical errors exclusively in auto-dismissing toasts—use an inline banner or themed error dialog.

---

## 4. Reserved Global Shortcuts

Apps **MUST NOT** repurpose these reserved bindings for unrelated actions, and **MUST NOT** hijack standard OS/text-editing shortcuts (`Ctrl+C/V/X/Z/Y/A` inside inputs):

| Shortcut | Reserved Action | Scope |
| --- | --- | --- |
| `Ctrl+,` | Open Preferences dialog | All Tier 2A GUIs |
| `Ctrl+F` | Find in page / view | Searchable GUIs |
| `Ctrl+K` | Open Command Palette | Tier 3 GUIs with palette |
| `Ctrl+Shift+T` | Cycle Theme (`System` / `Light` / `Dark`) | All Tier 2A GUIs |
| `Ctrl+Shift+P` | Toggle Always on Top | Tier 3 GUIs supporting pin |
| `Ctrl+N` / `Ctrl+O` | New / Open… | File-based GUIs |
| `Ctrl+S` / `Ctrl+Shift+S` | Save / Save As… | Editable GUIs |
| `Ctrl+T` / `Ctrl+W` | New tab / Close active tab | Tabbed GUIs |
| `Ctrl+Tab` / `Ctrl+Shift+Tab` | Next / Previous tab | Tabbed GUIs |
| `Alt+Shift+Left` / `Alt+Shift+Right` | Reorder focused tab left / right | Tabbed GUIs |
| `Ctrl+=` / `Ctrl+-` / `Ctrl+0` | Zoom in / out / reset (`50%`–`300%`) | Zoomable GUIs |
| `Alt+Left` / `Alt+Right` | Navigate Back / Forward | Navigable GUIs |
| `Ctrl+R` / `F5` | Reload from disk / refresh | File/data GUIs |
| `Ctrl+Alt+Z` | Toggle Focus / Zen Mode | Tier 3 reading/authoring GUIs |
| `F6` / `Shift+F6` | Cycle focus between major panes/landmarks | Multi-pane GUIs |
| `F11` | Toggle Fullscreen | Tier 2A GUIs |
| `Shift+F10` / `Menu` | Open context menu for focused item | GUIs with context menus |
| `Esc` | Dismiss top overlay (palette → dialog → lightbox → menu → find bar → Zen) | All GUIs |
