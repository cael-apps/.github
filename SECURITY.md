# Security Policy

## Reporting a Vulnerability

Please **do not** open a public GitHub issue for security vulnerabilities.

Instead, report vulnerabilities privately through the affected repository's **Security → Advisories → Report a vulnerability** tab on GitHub (Private Vulnerability Reporting is enabled across all `cael-apps` repositories).

Include a clear description of the issue, reproduction steps (or a minimal sample input file), the affected app/version, and your OS/architecture.

## Security Architecture Baseline

All `cael-apps` applications treat opened user files and external inputs as untrusted:

- **Offline-first & zero telemetry:** No background network requests, analytics, or crash reports.
- **Strict isolation & sanitization:** Allowlist sanitization, strict per-render CSP nonces for webview-backed UIs, and explicit size caps on file/media reads.
- **Safe path handling:** UNC network shares and raw device paths are blocked before filesystem canonicalization; local operations validate canonical path bounds.
- **Local-only IPC:** Single-instance listeners restrict connections to the current user (Windows named pipes with `PIPE_REJECT_REMOTE_CLIENTS` and owner SID; Linux `$XDG_RUNTIME_DIR` sockets with `0600` permissions).
- **Verified releases:** Official release binaries are built exclusively via GitHub Actions with host-path stripping (`--remap-path-prefix`), SHA-256 checksums, and SLSA build-provenance attestations.
