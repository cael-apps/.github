# CaelApps

Fast, single-binary, offline-first, security-hardened native desktop applications written in Rust.

## Principles

- **Small & Fast:** Single portable Rust binaries with vanilla JS/CSS UI where a webview is used — zero Electron, zero Node.js runtime.
- **Offline-First & Zero Telemetry:** No analytics, no crash-report phone-homes, no background network calls.
- **Secure by Default:** Strict allowlist sanitization, per-render CSP nonces, UNC/device-path blocking, owner-only local IPC, and reproducible CI builds with SLSA build-provenance attestations.

## Applications

| App | Description | Status |
| :---: | --- | --- |
| [<img src="https://raw.githubusercontent.com/cael-apps/caelbit/main/app/icons/icon-128.png" width="48" height="48" alt=""><br>**CaelBit**](https://github.com/cael-apps/caelbit) | Fast, offline memory scanner and table editor for single-player PC games with pointer scanning, Rhai extensions, and opt-in local Claude MCP | Public (`v0.20.0`) |
| [<img src="https://raw.githubusercontent.com/cael-apps/caelcsv/main/assets/icon-128.png" width="48" height="48" alt=""><br>**CaelCSV**](https://github.com/cael-apps/caelcsv) | Fast, offline CSV, TSV & delimited-table viewer, spreadsheet-lite editor, filterable grid, column profiler, and formula-safe exporter | Public (`v0.6.0`) |
| [<img src="https://raw.githubusercontent.com/cael-apps/caeldir/main/assets/icon-128.png" width="48" height="48" alt=""><br>**CaelDIR**](https://github.com/cael-apps/caeldir) | Fast, offline disk usage analyzer with interactive treemap, expandable folder tree, and extension breakdown | Public (`v0.5.0`) |
| [<img src="https://raw.githubusercontent.com/cael-apps/caeljson/main/assets/icon-128.png" width="48" height="48" alt=""><br>**CaelJSON**](https://github.com/cael-apps/caeljson) | Fast, offline JSON, JSONL & NDJSON viewer, tree explorer, JSONPath inspector, and editor | Public (`v0.6.0`) |
| [<img src="https://raw.githubusercontent.com/cael-apps/caelmark/main/assets/icon-128.png" width="48" height="48" alt=""><br>**CaelMark**](https://github.com/cael-apps/caelmark) | Fast, offline Markdown viewer and editor with live split preview, syntax highlighting, math equations, diagrams, diff, link audit, slide deck, and PDF/HTML export | Public (`v0.19.0`) |
| [<img src="https://raw.githubusercontent.com/cael-apps/caelrename/main/assets/icon-128.png" width="48" height="48" alt=""><br>**CaelRename**](https://github.com/cael-apps/caelrename) | Strictly offline batch file and folder renamer with stackable rules, EXIF/audio tokens, live collision preview, and transactional undo | Public (`v0.2.0`) |
| [<img src="https://raw.githubusercontent.com/cael-apps/caelrename/main/assets/icon-128.png" width="48" height="48" alt=""><br>**CaelRename**](https://github.com/cael-apps/caelrename) | Strictly offline batch file and folder renamer with stackable rules, EXIF/audio tag tokens, live collision preview, two-phase cyclic/case-only execution, and transactional undo | Public (`v0.2.0`) |

## Shared Libraries

- [**`cael-kit`**](https://github.com/cael-apps/cael-kit) — Shared Rust workspace (`cael-i18n`, `cael-core`, `cael-shell`, `cael-ui`) providing safe storage, single-instance IPC, themes, configurable Light & Dark accent colors, CSP nonces, 66-locale localization, bundled Atkinson Hyperlegible fonts, update throttling, and standardized desktop chrome across CaelApps.

## Organization Standards & Security

- Engineering, packaging, and security baseline: [`STANDARDS.md`](https://github.com/cael-apps/.github/blob/main/STANDARDS.md)
- Design system, HIG, accessibility, and CLI/TUI guidelines: [`guidelines/README.md`](https://github.com/cael-apps/.github/blob/main/guidelines/README.md)
- Brand assets (org avatar & squircle icon): [`assets/`](https://github.com/cael-apps/.github/tree/main/assets)
- Vulnerability reporting: [`SECURITY.md`](https://github.com/cael-apps/.github/blob/main/SECURITY.md)
- Contributing guidelines: [`CONTRIBUTING.md`](https://github.com/cael-apps/.github/blob/main/CONTRIBUTING.md)
