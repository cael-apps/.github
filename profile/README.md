# CaelApps

Fast, single-binary, offline-first, security-hardened native desktop applications written in Rust.

## Principles

- **Small & Fast:** Single portable Rust binaries with vanilla JS/CSS UI where a webview is used — zero Electron, zero Node.js runtime.
- **Offline-First & Zero Telemetry:** No analytics, no crash-report phone-homes, no background network calls.
- **Secure by Default:** Strict allowlist sanitization, per-render CSP nonces, UNC/device-path blocking, owner-only local IPC, and reproducible CI builds with SLSA build-provenance attestations.

## Applications

<!-- BEGIN:AUTO-APPS -->
| App | Description | Status |
| :---: | --- | --- |
| [<img src="https://raw.githubusercontent.com/cael-apps/caelbit/main/app/icons/icon-128.png" width="48" height="48" alt=""><br>**CaelBit**](https://github.com/cael-apps/caelbit) | Fast, single-binary offline memory editor for single-player PC games | Public (`v0.21.0`) |
| [<img src="https://raw.githubusercontent.com/cael-apps/caelcert/main/assets/icon-128.png" width="48" height="48" alt=""><br>**CaelCert**](https://github.com/cael-apps/caelcert) | Offline crypto, X.509 certificate, JWT/JWK, .env vault, SOPS/age and artifact signing workbench | Public (`v0.2.0`) |
| [<img src="https://raw.githubusercontent.com/cael-apps/caelcsv/main/assets/icon-128.png" width="48" height="48" alt=""><br>**CaelCSV**](https://github.com/cael-apps/caelcsv) | Fast, single-binary offline CSV and TSV table viewer and analyzer for Windows and Linux written in Rust | Public (`v0.6.0`) |
| [<img src="https://raw.githubusercontent.com/cael-apps/caeldedupe/main/assets/icon-128.png" width="48" height="48" alt=""><br>**CaelDedupe**](https://github.com/cael-apps/caeldedupe) | Strictly offline exact duplicate file finder with quarantine undo and hardlink consolidation | Public (`v0.1.0`) |
| [<img src="https://raw.githubusercontent.com/cael-apps/caeldir/main/assets/icon-128.png" width="48" height="48" alt=""><br>**CaelDIR**](https://github.com/cael-apps/caeldir) | Fast, single-binary offline disk usage and directory tree analyzer for Windows and Linux written in Rust | Public (`v0.6.0`) |
| [<img src="https://raw.githubusercontent.com/cael-apps/caelgguf/main/assets/icon-128.png" width="48" height="48" alt=""><br>**CaelGGUF**](https://github.com/cael-apps/caelgguf) | Offline header-only GGUF and Safetensors model inspector, template previewer and VRAM planner | Public (`v0.1.0`) |
| [<img src="https://raw.githubusercontent.com/cael-apps/caelhex/main/assets/icon-128.png" width="48" height="48" alt=""><br>**CaelHex**](https://github.com/cael-apps/caelhex) | Strictly offline lightweight hex and binary structure inspector | Public (`v0.1.0`) |
| [<img src="https://raw.githubusercontent.com/cael-apps/caeljson/main/assets/icon-128.png" width="48" height="48" alt=""><br>**CaelJSON**](https://github.com/cael-apps/caeljson) | Fast, single-binary offline JSON and JSONL viewer and inspector for Windows and Linux written in Rust | Public (`v0.6.0`) |
| [<img src="https://raw.githubusercontent.com/cael-apps/caellog/main/assets/icon-128.png" width="48" height="48" alt=""><br>**CaelLog**](https://github.com/cael-apps/caellog) | Fast offline multi-GB log, JSONL, syslog, and EVTX viewer with built-in secret/PII redaction | Public (`v0.2.0`) |
| [<img src="https://raw.githubusercontent.com/cael-apps/caelmark/main/assets/icon-128.png" width="48" height="48" alt=""><br>**CaelMark**](https://github.com/cael-apps/caelmark) | Fast, single-binary offline Markdown viewer and editor for Windows and Linux written in Rust | Public (`v0.20.0`) |
| [<img src="https://raw.githubusercontent.com/cael-apps/caelrename/main/assets/icon-128.png" width="48" height="48" alt=""><br>**CaelRename**](https://github.com/cael-apps/caelrename) | Strictly offline batch file and folder renamer with live collision preview and transactional undo | Public (`v0.2.0`) |
| [<img src="https://raw.githubusercontent.com/cael-apps/caelzip/main/assets/icon-128.png" width="48" height="48" alt=""><br>**CaelZip**](https://github.com/cael-apps/caelzip) | Security-first offline compressed archive manager with smart standard-format compression | Public (`v0.2.0`) |
<!-- END:AUTO-APPS -->

## Shared Libraries

- [**`cael-kit`**](https://github.com/cael-apps/cael-kit) — Shared Rust workspace (`cael-i18n`, `cael-core`, `cael-shell`, `cael-ui`) providing safe storage, single-instance IPC, themes, configurable Light & Dark accent colors, CSP nonces, 66-locale localization, bundled Atkinson Hyperlegible fonts, update throttling, and standardized desktop chrome across CaelApps.

## Organization Standards & Security

- Engineering, packaging, and security baseline: [`STANDARDS.md`](https://github.com/cael-apps/.github/blob/main/STANDARDS.md)
- Design system, HIG, accessibility, and CLI/TUI guidelines: [`guidelines/README.md`](https://github.com/cael-apps/.github/blob/main/guidelines/README.md)
- Brand assets (org avatar & squircle icon): [`assets/`](https://github.com/cael-apps/.github/tree/main/assets)
- Vulnerability reporting: [`SECURITY.md`](https://github.com/cael-apps/.github/blob/main/SECURITY.md)
- Contributing guidelines: [`CONTRIBUTING.md`](https://github.com/cael-apps/.github/blob/main/CONTRIBUTING.md)
