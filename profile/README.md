# CaelApps

Fast, single-binary, offline-first, security-hardened native desktop applications written in Rust.

## Principles

- **Small & Fast:** Single portable Rust binaries with vanilla JS/CSS UI where a webview is used — zero Electron, zero Node.js runtime.
- **Offline-First & Zero Telemetry:** No analytics, no crash-report phone-homes, no background network calls.
- **Secure by Default:** Strict allowlist sanitization, per-render CSP nonces, UNC/device-path blocking, owner-only local IPC, and reproducible CI builds with SLSA build-provenance attestations.

## Applications

| App | Description | Status |
| --- | --- | --- |
| [**CaelMark**](https://github.com/cael-apps/caelmark) | Fast, single-binary offline Markdown viewer and editor for Windows and Linux | Public (`v0.1.0`) |

## Organization Standards & Security

- Engineering, packaging, and security baseline: [`STANDARDS.md`](https://github.com/cael-apps/.github/blob/main/STANDARDS.md)
- Design system, HIG, accessibility, and CLI/TUI guidelines: [`guidelines/README.md`](https://github.com/cael-apps/.github/blob/main/guidelines/README.md)
- Vulnerability reporting: [`SECURITY.md`](https://github.com/cael-apps/.github/blob/main/SECURITY.md)
- Contributing guidelines: [`CONTRIBUTING.md`](https://github.com/cael-apps/.github/blob/main/CONTRIBUTING.md)
