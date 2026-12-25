# CLI & TUI Standards

Terminal applications do not use CSS themes or desktop window chrome, but they share CaelApps' core principles: small single binaries, offline-first privacy, plain-English voice, accessibility, and safe file I/O.

---

## 1. Inherited Standards

Every Cael CLI and TUI tool **MUST** follow:

- **Engineering, CI & backend security:** [`STANDARDS.md`](../STANDARDS.md) (naming, paths, zero telemetry, safe untrusted input, privacy hygiene)
- **Voice, microcopy & docs:** [`brand-and-voice.md`](brand-and-voice.md) (plain English, error clarity, `README.md` / `CHANGELOG.md` / `LICENSE`)
- **Terminal accessibility:** [`accessibility.md` Section 5](accessibility.md#5-cli--tui-accessibility-must-tier-2b) (`NO_COLOR`, non-color prefixes, no spinner spam on pipes)
- **Safe file I/O:** [`function-performance-and-trust.md` Section 4](function-performance-and-trust.md#4-safe-file-io--state-integrity-must-tier-1--tier-2a) (atomic saves, pre-open UNC/device/symlink validation)

---

## 2. Tier 2B Core CLI Contract (`MUST`)

Every Cael CLI binary **MUST** implement:

| Requirement | Contract |
| --- | --- |
| **Help** | Support `-h` and `--help`, printing concise plain-English usage, flags, exit codes, and 1–3 realistic examples on `stdout` (exit `0`). |
| **Version** | Support `-V` and `--version`, printing `cael<tool> <semver>` on `stdout` (exit `0`). |
| **Color Control** | Honor [`NO_COLOR`](https://no-color.org/) (any non-empty value) and `--no-color`. Auto-disable ANSI escape codes when output is not a TTY. |
| **Stream Discipline** | Send primary command output/data to **`stdout`**. Send errors, warnings, progress bars, and interactive prompts strictly to **`stderr`**. |
| **Exit Codes** | `0` = success · `1` = runtime / I/O / processing error · `2` = invalid CLI usage or arguments · `130` = interrupted by `SIGINT` (`Ctrl+C`). |
| **Non-Interactive Safety** | Check TTY status before prompting or animating. Never block indefinitely waiting for interactive input when `stdin` is piped or redirected; fail cleanly (exit `1` or `2`) with an actionable hint. |
| **Text Status Prefixes** | Prefix diagnostic lines with plain text (`error:`, `warning:`, `note:`, `[OK]`, `[FAIL]`) so scripts and screen readers never depend on color. |

### Error Message Format
Mirror the GUI two-part error style:

```text
error: could not open report.md
  reason: network paths (\\server\share) are blocked for safety
  hint: copy the file locally or pass a local path
```

---

## 3. Standardized Conditional CLI Contracts

Not every stateless CLI needs JSON output, config files, or desktop registration. However, **whenever a tool supports one of these capabilities, it `MUST` use these exact flag names and semantics** (**`SHOULD`** where appropriate):

| Flag / Contract | Semantics |
| --- | --- |
| `--json` | Emit strictly valid, machine-readable JSON on `stdout`. Suppress decorative banners, colors, and progress text on `stdout`; keep diagnostics on `stderr`. |
| `-o`, `--output <PATH>` | Write primary output to `<PATH>` using atomic save semantics (temp file + `sync_all` + rename). Use `-` to mean explicit `stdout` where applicable. |
| `-q`, `--quiet` | Suppress non-essential informational output; still emit errors on `stderr`. |
| `-v`, `--verbose` | Emit additional human-readable diagnostic detail on `stderr`. Never leak secrets, tokens, or unrelated host paths. |
| `--offline` | Disable any optional user-initiated network behavior for the invocation. |
| `--plain` | Force plain line-oriented text output (no ANSI colors, no box drawing, no cursor movement). |
| `--register` / `--unregister` | *(GUI-hybrid binaries only)* Register or remove per-user file/MIME associations (`HKCU\Software\Classes` on Windows; `.desktop` + `xdg-mime` on Linux) without requiring admin rights. |
| `--new-window` | *(GUI-hybrid binaries only)* Bypass single-instance tab forwarding and launch a fresh window. |

### Configuration Precedence
When a CLI/TUI tool accepts configuration from multiple sources, resolve values strictly in this order (highest wins):

1. Explicit **CLI flags**
2. **Environment variables** (`CAEL<TOOL>_*`, plus standard `NO_COLOR`, `XDG_CONFIG_HOME`)
3. User **config file** (`%APPDATA%\Cael\Cael<Tool>\config.toml` on Windows; `~/.config/cael/cael<tool>/config.toml` on Linux)
4. Built-in **defaults**

---

## 4. TUI Contract

For full-screen terminal user interfaces (**Tier 2B `MUST`**):

### Guaranteed Terminal Restoration
- Restore the terminal (leave alternate screen, disable raw mode, show cursor, disable mouse capture) on:
  1. Normal exit
  2. `SIGINT` / `SIGTERM` (`Ctrl+C`)
  3. **Panic hook** (chain or save the original hook so the panic message remains visible after restoring normal mode)

### Theme & Color Fallback
Map TUI roles semantically to CaelApps roles (`bg`, `surface`, `border`, `text`, `muted`, `accent`, `ok`, `warning`, `error`):

- **True-color / 256-color terminals:** Use calm neutral surfaces with a crisp accent matching CaelApps polarity.
- **16-color terminals:** Map cleanly to standard ANSI named colors preserving legibility.
- **`NO_COLOR` / monochrome:** Drop color entirely and rely on **reverse video, bold, underline, and border glyphs** (`>`, `*`, `[x]`) to clearly mark focus and status.

### Standard Keybindings (`SHOULD`)

| Key | Action |
| --- | --- |
| `q` / `Ctrl+C` | Quit cleanly (confirm if unsaved changes exist) |
| `?` | Toggle keybinding help overlay |
| `/` | Filter / search current view |
| `:` or `Ctrl+K` | Open command prompt / palette |
| `Esc` | Close overlay / cancel prompt / clear transient mode |
| `Arrow keys` / `j`, `k` | Navigate lists and rows |
| `Tab` / `Shift+Tab` | Cycle focus between panes |

### Small-Terminal Resilience
- **MUST NOT** panic, clip fatally, or loop endlessly when the terminal is resized smaller than the layout requires.
- When below the tool's minimum width/height, render a centered plain-text notice (`Terminal too small — resize to at least <W>×<H> (press q to quit).`).
