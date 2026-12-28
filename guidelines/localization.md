# Localization (i18n & RTL)

This guide defines the shared offline-first localization contract for all CaelApps applications (`CaelBit`, `CaelCSV`, `CaelDIR`, `CaelJSON`, `CaelMark`, and future tools). Every app shares the `cael-kit` localization engine (`cael-i18n`, `cael-core::i18n`, `cael-ui/assets/i18n.js`) and validates its catalogs with [`templates/ci/check_locales.py`](../templates/ci/check_locales.py).

For voice, capitalization, and About-dialog microcopy rules, see [`brand-and-voice.md`](brand-and-voice.md). For runtime directory conventions and untrusted-input hardening, see [`STANDARDS.md`](../STANDARDS.md).

---

## 1. Core Principles

- **Offline-first & zero network:** All built-in catalogs are compiled into the binary (minified and gzip-compressed via `flate2` / `miniz_oxide`). Apps **MUST NOT** fetch language packs or translation updates over the network.
- **Lazy loading:** Only the active locale and its fallback chain are decompressed at runtime. Apps **MUST NOT** decompress or parse all 66 embedded locales at startup.
- **Zero third-party JS runtimes:** Browser/WebView formatting uses native `Intl.PluralRules`, `Intl.NumberFormat`, and `Intl.DateTimeFormat` through `window.CaelI18n`.
- **Untrusted drop-in posture:** User-supplied `.json` catalogs are untrusted input and **MUST** be rendered exclusively via safe DOM APIs (`textContent` / `setAttribute`) — never `innerHTML`.

---

## 2. Catalog JSON Schema & Merge Precedence

Every built-in and drop-in catalog is a UTF-8 JSON file (no BOM) named `<BCP47>.json` containing only `_meta` and `strings`:

```json
{
  "_meta": {
    "code": "en-GB",
    "name": "English (UK)",
    "nativeName": "English (UK)",
    "dir": "ltr",
    "fallback": "en-US"
  },
  "strings": {
    "common.menu.open": "Open…",
    "common.status.items": {
      "one": "{count} item",
      "other": "{count} items"
    }
  }
}
```

### Field Contract
- Top-level keys **MUST** be strictly `_meta` and `strings` (no unexpected keys).
- `_meta.code` **MUST** be a canonical BCP 47 tag matching the filename stem (for example, `en-GB` in `en-GB.json`).
- `_meta.name` and `_meta.nativeName` (camelCase, **not** `native_name`) **MUST** be non-empty strings.
- `_meta.dir` **MUST** be strictly `"ltr"` or `"rtl"`.
- `_meta.fallback` **MUST** be `null` (used by `en-US`) or a canonical BCP 47 tag (no cycles, max 8 hops).
- `strings` **MUST** be a JSON object mapping keys to either a plain string or a CLDR plural object.

### Key Namespaces
- **`common.*`** — Shared chrome owned by `cael-kit` (accessibility labels, dialogs, Preferences → Language, About dialog, Command Palette, status bar, update checker).
- **`<app>.*`** — App-specific strings owned by each repository (`caelbit.*`, `caelcsv.*`, `caeldir.*`, `caeljson.*`, `caelmark.*`).

### Lookup Precedence (Highest Wins)
1. App user drop-in: `<app_locales_dir>/<tag>.json`
   - Windows: `%APPDATA%\Cael\Cael<Tool>\locales\<tag>.json`
   - Linux: `~/.config/cael/cael<tool>/locales/<tag>.json`
2. Publisher-wide shared user drop-in: `<shared_locales_dir>/<tag>.json`
   - Windows: `%APPDATA%\Cael\locales\<tag>.json`
   - Linux: `~/.config/cael/locales/<tag>.json`
3. Embedded app built-in catalog for `<tag>`
4. Embedded `cael-kit` `common.*` built-in catalog for `<tag>`
5. Repeat steps 1–4 down the BCP 47 fallback chain, terminating at `en-US`
6. Raw key string (never empty or panicking)

---

## 3. CLDR Cardinal Plurals & Interpolation

Pluralized entries use JSON objects keyed by CLDR cardinal categories (`zero`, `one`, `two`, `few`, `many`, `other`) matching `cael-i18n/src/plural.rs`. Every plural object **MUST** include `other` and **MUST** include all required categories for its base language:

| Required Categories | Languages (in Default Roster) |
| --- | --- |
| `other` *(1 form)* | `ja`, `ko`, `zh-CN`, `zh-TW`, `vi`, `th`, `id`, `ms`, `yo` |
| `one`, `other` *(2 forms)* | `en-*`, `es-*`, `fr-*`, `de-*`, `pt-*`, `ht`, `nl`, `it`, `fi`, `sv`, `nb`, `da`, `tr`, `el`, `hu`, `ca`, `bg`, `et`, `sq`, `is`, `eu`, `gl`, `ka`, `az`, `kk`, `fa`, `ur`, `sw`, `af`, `am`, `ha`, `hi`, `bn`, `ta`, `te`, `mr`, `gu`, `pa`, `fil` |
| `one`, `few`, `other` *(3 forms)* | `hr`, `sr`, `ro` |
| `zero`, `one`, `other` *(3 forms)* | `lv` |
| `one`, `few`, `many`, `other` *(4 forms)* | `uk`, `pl`, `cs`, `sk`, `lt` |
| `one`, `two`, `few`, `other` *(4 forms)* | `sl` |
| `zero`, `one`, `two`, `few`, `many`, `other` *(6 forms)* | `ar` |

### Interpolation & Placeholder Parity
- Placeholders use `{name}` and are substituted in a single linear `O(N)` pass (substituted values are never re-scanned).
- Escape literal braces as `{{` and `}}`.
- For plain string keys, placeholder sets **MUST** match `en-US` exactly.
- For pluralized keys, the `other` branch's placeholders **MUST** match `en-US`'s `other` branch exactly; optional non-`other` branches (`zero`, `one`, `two`, `few`, `many`) **MUST** use a subset of `en-US`'s `other` placeholders (allowing natural forms like Arabic `"zero": "لا توجد عناصر"` without `{count}`).
- For `CaelI18n.t(key, vars)` plural selection, `vars.count` **MUST** be a raw finite number (never a pre-formatted string returned by `CaelI18n.formatNumber()`). Non-finite counts fall back to `other`. After selecting the CLDR category, `CaelI18n.t` automatically formats `{count}` with `Intl.NumberFormat(activeLocale)` (without mutating `vars`).

---

## 4. Do-Not-Translate Technical Glossary

Leave the following product names, license/platform names, formats, encodings, and acronyms verbatim in translated catalogs (unless surrounded by natural localized grammar):

| Category | Terms |
| --- | --- |
| Brand & Platform | `CaelApps`, `CaelBit`, `CaelCSV`, `CaelDIR`, `CaelJSON`, `CaelMark`, `MIT License`, `GitHub` |
| Data & File Formats | `JSON`, `JSONL`, `NDJSON`, `JSONPath`, `CSV`, `TSV`, `HTML`, `PDF`, `SVG` |
| Encodings & Line Endings | `UTF-8`, `BOM`, `CRLF`, `LF` |
| Engines & Tooling | `KaTeX`, `Mermaid`, `Mica`, `Rhai`, `Cheat Engine`, `MCP`, `CLI`, `URL` |
| Color Themes | `Catppuccin`, `Dracula`, `GitHub`, `Gruvbox`, `Nord`, `One Dark`, `Paper`, `Sepia`, `Solarized`, `Tokyo Night`, and all user custom `.css` themes |
| Fonts & Licenses | `Atkinson Hyperlegible Next`, `Atkinson Hyperlegible Mono`, `Atkinson Hyperlegible`, `SIL OFL 1.1` |

Built-in functional theme names **Default** (`common.theme.default`) and **High Contrast** (`common.theme.high_contrast`) **ARE** translated via `window.CaelUI.themeDisplayName(theme)` (unless overridden by a user custom `.css` file with `is_user: true`). Color Theme pickers pin `default` first and sort remaining themes within built-in/custom groups via `window.CaelUI.orderThemes(themes)`.

---

## 5. Scope & Formatting Boundaries

### In Scope vs. Out of Scope
- **Localized (in scope):** All GUI chrome, toolbars, menus, context menus, modals, Preferences, About dialog, dialog headlines/buttons, top-level error headlines, update-checker statuses, empty states, tooltips, `#sr-announcer` announcements, `aria-label`s, and CLI `--help`/usage text.
- **Stays English (out of scope):** Low-level Rust parser/engine technical diagnostics (placed inside monospaced detail blocks per [`brand-and-voice.md`](brand-and-voice.md)), `CaelBit`'s technical Log tab stream, `caelbit-mcp` tool responses, `caelbit-claude` CLI output, and internal panic/debug logs.

### Numbers, Decimals, Thousands & Currency
- **UI metrics & counts (localized via `Intl.NumberFormat(activeLocale)`):** word/row/node/match counts, file sizes, percentages, durations, RAM metrics, and `CaelCSV` column-profiler summary statistics. Avoid bare `toLocaleString()` or hardcoded `'en-US'`. When calling `CaelI18n.t` for plural keys, always pass a raw finite number in `vars.count` (never a `formatNumber()` string).
- **Raw user data & technical literals (never reformatted):** `CaelJSON` values (RFC 8259), `CaelCSV` raw cell text and exports, `CaelBit` hex addresses/byte dumps/editable scan inputs, `CaelMark` editor line-number gutters, fenced code blocks, and version pills (`v0.12.0`).
- **Currency:** CaelApps ships no built-in currency UI strings or settings. Future apps calling `CaelI18n.formatCurrency(amount, currencyCode, opts)` **MUST** pass an explicit ISO 4217 currency code — never infer currency from the UI language.

---

## 6. RTL Layout, Logical CSS & Content Panes

- **Chrome direction:** `<html>` receives `lang="{bcp47}" dir="{ltr|rtl}"` (clamped strictly to `"ltr"` or `"rtl"`). App chrome (toolbars, sidebars, menus, modals, Preferences, About, status bar, dialogs) flips to `dir="rtl"` for `ar`, `fa`, and `ur`.
- **Logical CSS properties:** Chrome stylesheets **MUST** use logical directional properties (`margin-inline-*`, `padding-inline-*`, `border-inline-*`, `inset-inline-*`, `text-align: start` / `end`) instead of physical `left`/`right` properties.
- **Directional icons & isolates:** Mirror directional icons (chevrons, arrows) under `[dir="rtl"]`. Wrap embedded technical strings (paths, URLs, code snippets, version pills) in `.cael-ltr-isolate` (`direction: ltr; unicode-bidi: isolate;`).
- **Structured technical panes stay LTR:** `CaelJSON` tree and raw editor, `CaelCSV` data grid/columns, `CaelBit` hex dump/memory/scan tables, `CaelMark` raw editor, diff panes, and fenced code blocks **MUST** remain explicitly `dir="ltr"`.
- **Document preview:** `CaelMark`'s rendered Markdown preview applies `dir="auto"` per block so Arabic/Persian Markdown flows RTL while English Markdown remains LTR even inside an RTL UI. GFM alerts (`Note` / `Tip` / `Important` / `Warning` / `Caution`) localize in the live viewer; standalone `--export-html` and `--export-pdf` remain deterministic English (`lang="en"`) by default.

---

## 7. Security & Drop-In Safety Caps

Both `cael-i18n` / `cael-core::i18n` and `check_locales.py` enforce these limits:

| Limit | Value | Purpose |
| --- | --- | --- |
| Max drop-in file size | `512 KiB` (`524,288` bytes) | Bound disk reads and JSON parse memory |
| Max `.json` files per directory | `128` | Bound directory scan and dropdown construction |
| Max keys per catalog | `5,000` | Prevent oversized maps |
| Max key length | `128` Unicode chars | Bound map keys and diagnostics |
| Max string value length | `4,096` Unicode chars | Bound rendering and allocation |
| Max BCP 47 tag length | `35` ASCII chars | Reject malformed tags and path payloads |
| Max fallback hops | `8` (with visited set) | Terminate cyclic `_meta.fallback` chains |
| Max decompressed embedded blob | `1 MiB` (`1,048,576` bytes) | Guard against decompression bombs |

- **BiDi spoofing controls:** Reject (CI) and strip (runtime loader) Unicode BiDi override and isolate controls `U+202A..=U+202E` and `U+2066..=U+2069` in keys, metadata, and values. Preserve natural RTL text and directional marks (`U+200E`, `U+200F`, `U+061C`).
- **Disallowed HTML:** Catalog strings **MUST NOT** contain HTML/XML tags, comments, or declarations (`<script>`, `<img>`, `<b>`, `<!--`, etc.).
- **Path validation:** Loaders and exporters **MUST** apply UNC network share, raw device path, NTFS ADS, and symlink/reparse-point checks before opening files, and skip invalid drop-ins with non-fatal `load_warnings`.
- **Template exports:** `Export Translation Template…` / `Export Current Locale…` write atomically via `cael_core::storage` as a single merged JSON file containing `_meta` plus both `common.*` and `<app>.*` keys.

---

## 8. Default 66-Locale Roster (Excluding `ru` & `he`)

The default built-in roster comprises **59 full base locales + 7 sparse regional delta flavors** (66 total). Russian (`ru`) and Hebrew (`he`) are explicitly **excluded** from the default roster.

- **Wave 1 Validation Seed (5):** `en-US` *(base)*, `en-GB` *(delta)*, `ar` *(RTL, 6-form plural)*, `uk` *(4-form plural)*, `ja` *(CJK, 1-form plural)*.
- **Full Pack (66 total):**
  - **Americas / English / Western pairs:** `en-US` *(base)*, `en-GB` *(delta)*, `en-CA` *(delta)*, `en-AU` *(delta → `en-GB`)*, `es-ES`, `es-419` *(delta)*, `fr-FR`, `fr-CA` *(delta)*, `de-DE`, `de-CH` *(delta)*, `pt-BR`, `pt-PT` *(delta)*, `ht`
  - **Europe:** `uk`, `pl`, `nl`, `it`, `fi`, `sv`, `nb` *(alias `no`)*, `da`, `cs`, `tr`, `el`, `hu`, `ro`, `ca`, `sk`, `bg`, `hr`, `sr` *(Cyrillic)*, `sl`, `lt`, `lv`, `et`, `sq`, `is`, `eu`, `gl`
  - **Caucasus & Central Asia:** `ka`, `az`, `kk`
  - **Middle East & South Asia (RTL):** `ar`, `fa`, `ur`
  - **Africa:** `sw`, `af`, `am`, `ha`, `yo`
  - **Asia & Pacific:** `ja`, `ko`, `zh-CN` *(alias `zh-Hans`)*, `zh-TW` *(alias `zh-Hant`)*, `hi`, `bn`, `ta`, `te`, `mr`, `gu`, `pa` *(Gurmukhi)*, `id`, `ms`, `fil` *(alias `tl`)*, `vi`, `th`

### Canonical Aliases & Regional Fallback Chains
- `no`, `no-*` → `nb`
- `tl`, `tl-*` → `fil`
- `zh`, `zh-Hans`, `zh-SG` → `zh-CN`
- `zh-Hant`, `zh-HK`, `zh-MO` → `zh-TW`
- `en-AU` (and `en-NZ`, `en-IE`, `en-ZA`, `en-IN`, `en-SG`, bare `en`) → `en-GB` → `en-US`
- `es-MX`, `es-AR`, `es-CO` (and other Americas `es-*`) → `es-419` → `es-ES` → `en-US`
- `fr-CA`, `fr-BE`, `fr-CH`, `fr-LU`, `fr` → `fr-FR` → `en-US`
- `de-CH`, `de-AT`, `de-LI`, `de-LU`, `de` → `de-DE` → `en-US`
- `pt-PT`, `pt-AO`, `pt-MZ`, `pt` → `pt-BR` → `en-US`

---

## 9. Preferences → Language UX Contract

- `AppConfig` stores `language: String` (default `"system"`; invalid values sanitize back to `"system"`).
- **Category ordering:** The **Language** tab **MUST** be sorted alphabetically alongside all other Preferences categories by localized display label (`Intl.Collator(activeLocale, { sensitivity: "base", numeric: true })`), matching [`form-and-interaction.md`](form-and-interaction.md#preferences-modal-must-tier-2a).
- **Tab icon:** The **Language** sidebar tab displays the shared globe icon (`CaelUI.ICONS.globe`) so users can spot the language selector visually regardless of the active UI language.
- OS locale detection uses `GetUserDefaultLocaleName` on Windows and `LC_ALL` → `LC_MESSAGES` → `LANG` → `LANGUAGE` on Linux/Unix (normalizing POSIX `xx_YY.UTF-8@mod` to BCP 47 and ignoring `C` / `POSIX`).
- **Selector:** `System default (<Resolved Native Name>)` pinned first, followed by all built-in and custom drop-in locales sorted alphabetically by displayed label using `Intl.Collator(activeLocale, { sensitivity: "base", numeric: true })`, badged `(Custom)` or `(Modified)` when user-provided.
- **Actions:** `Open Locales Folder`, `Export Translation Template…` (key `common.prefs.language.export_template`), `Export Current Locale…`, and `Reload Locales`.
- **Inline warnings:** Display non-fatal `load_warnings` if any drop-in file was skipped due to invalid JSON, oversize, or security checks.
- **IPC & live switch:** `set_language`, `reload_locales`, `open_locales_folder`, and `export_locale_template` (`{ mode: "english" | "current" }`). Switching updates `<html lang dir>`, swaps `window.CaelI18n`, re-applies `data-i18n*`, and re-renders dynamic chrome with zero restart.

---

## 10. CI Validation (`check_locales.py`)

Copy [`templates/ci/check_locales.py`](../templates/ci/check_locales.py) into `scripts/ci/check_locales.py` and run it in CI:

```bash
python3 -I scripts/ci/check_locales.py --self-test
python3 -I scripts/ci/check_locales.py locales/
python3 -I scripts/ci/check_locales.py --strict locales/
```

- **Default PR mode (hard-fail, exit `1`):** invalid UTF-8/BOM/JSON, duplicate keys, symlinks, invalid `_meta`, `_meta.code != stem`, cyclic/over-deep `_meta.fallback`, placeholder mismatches, missing required CLDR plural categories on pluralized keys, orphan keys not in `en-US`, type mismatches (string vs. plural object), forbidden BiDi override/isolate controls (raw or JSON-escaped), disallowed HTML-like tags, files > 512 KiB, directories > 128 `.json` files, keys > 5,000, key > 128 chars, or value > 4,096 chars. Missing keys in non-`en-US` base locales emit **warnings** (exit `0`).
- **`--strict` mode (waves & releases):** additionally hard-fails if any of the 59 full base locales (anything outside the 7 sparse regional deltas) is missing any `en-US` key. Sparse regional deltas (`en-GB`, `en-CA`, `en-AU`, `es-419`, `fr-CA`, `de-CH`, `pt-PT`) are permitted to omit keys in both modes.

---

## 11. AI-Translation Disclosure & Community Fixes

Because non-English built-in catalogs start as AI translations that pass automated structural checks rather than native-speaker editorial review, every repository shipping `locales/` **SHOULD**:

- Include `locales/README.md` copied from [`templates/locales-README.md`](../templates/locales-README.md) (replacing `<app>` and `Cael<Tool>` / `cael<tool>` placeholders as appropriate).
- Add a one-sentence disclosure and link to `locales/README.md` under the root `README.md`'s **Localization** section noting that non-English built-in catalogs were initially AI-translated and welcoming native-speaker corrections via issues, PRs, or local drop-in overrides.

Build scripts (`build.rs`), runtime drop-in loaders, and `check_locales.py` **MUST** strictly filter to `*.json` so `locales/README.md` is never compiled into the binary or treated as a malformed locale catalog.
