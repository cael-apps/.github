# Accessibility (WCAG 2.1 AA)

Accessibility is a core **Tier 2A `MUST`** for Desktop GUIs and **Tier 2B `MUST`** for CLI/TUI tools. CaelApps targets **WCAG 2.1 Level AA** compliance across themes, keyboard interaction, assistive technology, and terminal output.

---

## 1. Visual Contrast & Non-Color Cues (`MUST`, Tier 2A)

- **Minimum contrast ratios:**
  - Normal text, muted labels, buttons, badges, and status text: **`>= 4.5:1`**.
  - Large text (`>= 18pt` or `>= 14pt` bold) and meaningful UI control boundaries / focus indicators: **`>= 3.0:1`**.
- **Automated CI verification:** Every WebView app **MUST** run [`templates/theme_contrast_test.rs`](../templates/theme_contrast_test.rs) across all built-in themes in both Light and Dark modes (verifying 10 critical pairs, plus `text/find-bg >= 4.5:1` on `high-contrast`). Native Rust GUIs **MUST** run an equivalent unit test over their 6-group semantic palette structs.
- **No color-only status indicators:** Never communicate state solely with color. Pair colors with text labels, icons, shapes, or symbols—for example:
  - Unsaved changes: `● ` prefix + tooltip / accessible name + status label.
  - Errors / warnings: icon + `error:` / `warning:` label (or count badge with descriptive `aria-label` tooltip).
  - Active selection: border/underline/left indicator bar or `aria-selected` / `aria-current`, not merely a subtle background tint.

### High Contrast, Forced Colors & Reduced Motion
- **High Contrast support (`MUST`, Tier 2A):** Ship the `High Contrast` theme (`templates/themes/high-contrast.css`) **and/or** an opt-in **Boost UI Contrast (WCAG 2.1 AA)** toggle (`html[data-contrast="high"]` in [`templates/base-tokens.css`](../templates/base-tokens.css)). **Tier 3 `SHOULD`** ship both.
- **Windows Forced Colors (`MUST`, Tier 2A WebView):** Provide `@media (forced-colors: active)` styles using CSS system colors (`Highlight`, `HighlightText`, `Canvas`, `CanvasText`, `ButtonBorder`, `Mark`, `MarkText`) for active items, resizers, search match highlights, modal cards, and popovers. Never break user High Contrast overrides with hardcoded RGBA overlays or hidden borders.
- **Reduced Motion (`MUST`, Tier 2A WebView):** Include `@media (prefers-reduced-motion: reduce)` disabling smooth scrolling, transitions, and animations (`0.01ms !important`).

---

## 2. Keyboard Operability & Focus Management (`MUST`, Tier 2A)

- **100% keyboard operable:** Every workflow reachable by mouse **MUST** be reachable using only a keyboard.
- **Zero keyboard focus traps:** Rich editors or multi-line fields that consume `Tab` for indentation **MUST** provide explicit escape hatches:
  - **`Esc` → `Tab`** moves focus out of the editor.
  - **`Ctrl+M`** toggles whether `Tab` inserts indentation or moves focus (announcing the state change to screen readers).
  - **`F6` / `Shift+F6`** cycles focus across major panes/landmarks.
- **Visible focus indicators:** Apply a crisp, high-contrast `:focus-visible` outline (`2px solid var(--accent); outline-offset: 2px;`) to every interactive control. Never remove outlines (`outline: none`) without an equivalent visible replacement.
- **Modal focus trapping:** When any modal dialog, Command Palette, or lightbox opens:
  1. Move focus to the primary control (or dialog container) inside the modal.
  2. Mark background siblings `inert` (or prevent Tab escape strictly within the modal).
  3. On close (`Esc`, close button, or action), restore focus to the control that opened the modal (or a safe fallback if that control disappeared).
- **Roving `tabindex`:** Toolbars, tab bars (`role="tablist"`), menus (`role="menu"`), and trees (`role="tree"`) **MUST** expose a single tab stop (`tabindex="0"` on active item, `tabindex="-1"` on siblings) with arrow-key movement. Support **`Home`** / **`End`** on tab strips and sidebar tabs.
- **Pointer target size:** Keep clickable buttons (including tab close buttons, icon buttons, and refresh buttons) at least **`24×24px`** (WCAG 2.2 SC 2.5.8).
- **No nested interactive controls:** **MUST NOT** nest a `<button>` inside another `<button>` or clickable `role="tab"`. Place action buttons (e.g., tab close, diagram export) as siblings inside a wrapper element.

---

## 3. Semantics & Screen Readers (`MUST`, Tier 2A WebView)

- **Skip-to-content link:** Place `<a id="skip-link" class="skip-link" href="#main-target">Skip to main content</a>` as the **first** focusable element on every page—including empty/start states. Hide off-screen until focused (`top: 8px`).
- **Landmarks:** Expose **exactly one visible** `role="main"` / `<main>` landmark per view (toggle hidden panes with `hidden` / `display: none`). Use semantic `<header>`, `<aside>`, `<footer>`, `role="search"`, `role="dialog" aria-modal="true"`, and `role="separator"`.
- **Polite live announcements:** Include a visually hidden status region:
  ```html
  <div id="sr-announcer" class="sr-only" role="status" aria-live="polite" aria-atomic="true"></div>
  ```
  Announce non-obvious state transitions (theme changed, zoom level, search match count, file saved/reloaded, tab reordered, Tab-moves-focus toggled) concisely.
- **Decorative assets:** Mark decorative SVGs/icons `aria-hidden="true"` and decorative images `alt=""` (exclude decorative images from zoom/lightbox buttons).
- **Unique accessible names:** Repeated controls (e.g., heading anchor links, row Delete buttons, per-card Copy buttons) **MUST** include contextual `aria-label` text (e.g., `aria-label="Copy link to Introduction"`).
- **Responsive tables:** Wrap wide data tables in a focusable scrollable container (`tabindex="0"`) while preserving native `<table>` / `<thead>` / `<th>` / `<tbody>` semantics.

---

## 4. Native Rust GUI Accessibility (`MUST`, Tier 2A)

Non-WebView native Rust GUIs do not inherit browser HTML/ARIA semantics. To pass Tier 2A, a native Rust GUI **MUST**:

1. **Expose a native OS accessibility tree** — Windows UI Automation (UIA) and Linux AT-SPI2—via native platform widgets or an integration such as AccessKit.
2. **Support full keyboard navigation** with visible focus rings and zero focus traps.
3. **Follow OS high-contrast & light/dark theme settings** (and pass a Rust contrast unit test over the 6-group semantic palette).
4. **Honor OS reduced-motion preferences** where animations exist.

---

## 5. CLI & TUI Accessibility (`MUST`, Tier 2B)

Terminal tools serve screen-reader users, color-blind users, and automated pipelines alike:

- **Color control:** Honor the [`NO_COLOR`](https://no-color.org/) environment variable and `--no-color` flag. Auto-disable ANSI escape codes when `stdout`/`stderr` is not a TTY.
- **Non-color prefixes:** Prefix diagnostic states with plain text (`error:`, `warning:`, `note:`, `[OK]`, `[FAIL]`)—never rely solely on red/yellow/green text.
- **No hostile cursor rewrites:** Disable animated spinners, progress-bar carriage-return (`\r`) redraws, and box-drawing spam when output is piped (`!isatty`), or when `--plain` / `--json` is passed.
- **TUI specifics:**
  - Full keyboard-only operation with a clear, high-contrast focus indicator (reverse video / bold / border glyph, not color alone).
  - Single-key **`?`** help overlay listing bindings.
  - Readable **16-color and monochrome fallback** when `NO_COLOR` is set or terminal color depth is limited.
