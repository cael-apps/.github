# Contributing to CaelApps

Thank you for contributing to a `cael-apps` project!

## Prerequisites

- **Rust:** Stable toolchain with `rustfmt` and `clippy` components installed.
- **Windows:** Windows 10/11 (`x86_64-pc-windows-msvc` or `aarch64-pc-windows-msvc`), Visual Studio 2022 C++ Build Tools (including `rc.exe` from the Windows SDK), and Microsoft Edge WebView2 Runtime (for webview-backed apps).
- **Linux:** `libgtk-3-dev`, `libwebkit2gtk-4.1-dev`, `libsoup-3.0-dev`, `pkg-config`, and `fontconfig` (or distro equivalents) for webview-backed apps.
- **Frontend Lint/Format (optional, zero Node.js):** Standalone [Biome](https://biomejs.dev/) CLI (`winget install biomejs.biome` on Windows, or official Linux release binary).

## Local Setup

If the repository includes `scripts\setup-local.ps1`, run it once after cloning to enable `.githooks` and generate a gitignored `.cargo/config.toml` that strips local paths from compiled binaries:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\setup-local.ps1
```

Or enable repository hooks directly:

```powershell
git config core.hooksPath .githooks
```

## Development Checks

Run before opening a pull request:

```powershell
cargo fmt --all -- --check
cargo clippy --all-targets -- -D warnings
cargo test
```

For repositories with webview assets and Biome installed:

```powershell
biome lint assets/viewer.js assets/viewer.css themes
```

## Pull Request Guidelines

- Keep changes focused and add unit or integration tests for new behavior and bug fixes (including edge/hostile inputs for parsers, validators, and state machines).
- Never commit local user paths, credentials, private hostnames, or personal machine details.
- Verify `cargo build --release` succeeds cleanly.
- Follow the [CaelApps Organization Standards](https://github.com/cael-apps/.github/blob/main/STANDARDS.md).
