# Function, Performance & Trust

This guide defines the user-facing trust, privacy, WebView performance, safe file I/O, and desktop integration standards for CaelApps. For backend hardening details (allowlists, pipe ACLs, CodeQL, SLSA provenance), see [`STANDARDS.md` Section 4](../STANDARDS.md#4-architecture--security-baseline).

---

## 1. Offline-First & Zero-Telemetry UX (`MUST`, Tier 1)

- **Zero non-user-authorized network traffic:** Strictly offline means zero non-user-authorized, non-local access—apps **MUST NOT** send analytics, telemetry, crash reports, usage pings, or startup/background update checks.
- **User-authorized update & repository actions (`MUST`, Tier 2A):** Every Desktop GUI CaelApp—including strictly offline utilities—**MUST** provide user-triggered **Check for Updates…** and **GitHub Repository** actions in the About modal. Update checks **MUST**:
  - Live strictly behind a user-triggered **Check for Updates…** button in the About modal (never run automatically).
  - Enforce an in-flight guard and cooldown throttling (5 min on valid responses, 60 s on errors), persisted across modal reopen.
  - Enforce a short network timeout and strict response-size cap, preferring OS HTTP (`cael_core::updater`) so offline apps avoid third-party HTTP/socket crates.
  - Report errors calmly without crashing or retrying silently in the background.
- **Strict Offline Mode (`SHOULD`, Tier 3 for content-loading apps):** Offer a toggle under **Preferences → Security** that strips remote origins (`https:`) from CSP `img-src`/resource directives. When remote content is blocked, show a quiet, non-blocking per-tab banner offering an explicit one-time **"Allow for this tab"** override—never weaken the persistent setting implicitly.

---

## 2. Security & Privacy UX (`MUST`, Tier 2A)

- **Unicode BiDi spoofing protection:** Whenever displaying untrusted URLs, filenames, or paths in link previews, confirmation dialogs, or status indicators, **MUST** neutralize/escape Unicode BiDi control characters (`U+202A`–`U+202E`, `U+2066`–`U+2069`, `U+200E`, `U+200F`, `U+061C`) so spoofed extensions or domains cannot visually masquerade as safe targets.
- **External link confirmation (`MUST`, Tier 2A for About links; `SHOULD`, Tier 3 for document links):** Every About external link (**GitHub Repository**, **View Release on GitHub**, **MIT License**, **SIL OFL 1.1**) **MUST** show a `title` URL hover tooltip and open the uniform Option A confirmation dialog displaying the exact BiDi-stripped destination URL with **Open in Browser** (primary), **Copy Link** (secondary + toast), and **Cancel**. Hyperlink-rendering apps additionally **SHOULD** offer a **Confirm before opening external links** toggle for untrusted document links.
- **Clipboard & export privacy notices (`MUST` when applicable):** When copying rich HTML or exporting standalone files from a document containing blocked remote URLs or internal app-scheme references (e.g., `mdfile://`), notify the user clearly before/when stripping or omitting those assets.
- **History & session controls:** Keep session restore, scroll-position memory, and recent-files lists independently toggleable under **Preferences → Security** / **Behavior** (disabling clears stored entries). Provide a one-click **Clear History & Recent Files** action.
- **Privacy-minimized frontend state:** Project only the config fields the UI actually reads into the frontend bootstrap payload (omit full session/scroll path lists and unused host geometry). Place `<script id="app-state" type="application/json">` inside **`<head>`** before any untrusted document content to prevent DOM clobbering, and escape `<`, `>`, `&`, `U+2028`, and `U+2029`.

### Stack-Equivalent CSP (`MUST`, Tier 2A WebView)
- **`tao` + `wry` (preferred):** Generate a fresh 128-bit cryptographic nonce per document render (`default-src 'none'; script-src 'nonce-<nonce>'; connect-src 'none'; frame-src 'none'; object-src 'none'; base-uri 'none'; form-action 'none'`).
- **Tauri v2:** Configure a strict static CSP in `tauri.conf.json` with **no `'unsafe-inline'` scripts**, **no `'unsafe-eval'`**, and **no remote origins** (unless explicitly scoped to user-controlled content such as images under a non-strict mode).

---

## 3. WebView Performance & Low-Memory Contract

CaelApps intentionally keeps WebView memory footprints lean—avoiding multi-hundred-megabyte browser overhead for small desktop tools.

### Tier 2A `MUST` (Every WebView App)
1. **GPU hardware acceleration OFF by default:**
   - **Windows (WebView2):** Pass `--disable-gpu --disable-gpu-compositing`.
   - **Linux (WebKitGTK):** Set `WEBKIT_DISABLE_COMPOSITING_MODE=1` **before spawning any threads** (soundness requirement for `std::env::set_var` on Unix), and scrub it from child-process environments when launching external apps.
2. **Ephemeral / Incognito profile ON by default:**
   - **Windows (WebView2):** Use an isolated per-process temporary User Data Folder (removed on clean exit, with deferred startup cleanup for crashed runs).
   - **Linux (WebKitGTK):** Enable `with_incognito(true)`.
3. **Trim unused browser features & caches:** Pass flags disabling background networking, component updates, domain reliability, extensions, sync, speech APIs, breakpad/crash reporters, GPU shader disk cache, disk/media caches (`--disk-cache-size=1 --media-cache-size=1`), and spare renderer processes (`SpareRendererForSitePerProcess`, `Translate`, `OptimizationHints`, `AutofillServerCommunication`, `MediaRouter`).

### Tier 3 `SHOULD` (Larger / Multi-Tab Apps)
1. **Opt-in GPU toggle + dual UDFs:** Expose **WebView Hardware Acceleration (GPU)** under **Preferences → Performance** (off by default). On Windows, isolate WebView2 User Data Folders per GPU mode so toggled settings never collide on an existing profile.
2. **WebView2 low-memory target:** Call `ICoreWebView2_19::SetMemoryUsageTargetLevel(COREWEBVIEW2_MEMORY_USAGE_TARGET_LEVEL_LOW)` when available.
3. **Inactive tab render eviction:** For tabbed viewers/editors, offer `Off` / `Auto` / `Aggressive` eviction (e.g., keeping the 5 most recent tabs within a bounded Rust cache budget while **never** evicting active, dirty, or untitled tabs).
4. **Opt-in RAM metrics:** Show process memory in the status bar only when enabled (`PrivateWorkingSetSize` on Windows matching Task Manager; `/proc/<pid>/smaps_rollup` PSS on Linux). Perform **zero** background polling when disabled.

### General Performance Discipline (`SHOULD`)
- **Lazy by default:** Do not build hidden DOM trees, register editor listeners, or inject heavy vendored assets (e.g., math/diagram engines) until the active view or document actually requires them.
- **Keep the UI thread responsive:** Run custom protocol handlers, file-watcher reloads, font enumeration, and full-text search off the UI thread.
- **Coalesced config writes:** Persist `config.toml` via a debounced (~300 ms) background writer with a synchronous flush on exit (`MUST` when sliders, resizers, or high-frequency controls update config; `SHOULD` otherwise).
- **Bounded work on untrusted inputs:** Enforce explicit file-size caps, regex safety (prefer `O(N)` parsers over backtracking regexes), and timeouts on all blocking IPC/network reads.

---

## 4. Safe File I/O & State Integrity (`MUST`, Tier 1 / Tier 2A)

- **Atomic writes (`MUST`, Tier 1):** Save user documents and `config.toml` via same-directory temp file → `sync_all()` → atomic rename, with automatic temp-file cleanup on error (drop guard).
- **Format fidelity (`MUST`, Tier 1 for text editors):** Preserve original line endings (`CRLF` / `LF`) and UTF-8 BOM on save unless the user explicitly changes them.
- **Pre-open path validation (`MUST`, Tier 1):** Reject UNC network shares (`\\server\share`, `//server/share`), raw device paths (`\\.\`, `\\?\GLOBALROOT\`), Windows reserved device names, NTFS Alternate Data Stream colons, and disallowed symlinks/reparse points **before** calling `canonicalize()` or opening metadata/files. On Windows, allowlist safe cloud/WOF reparse tags (`IO_REPARSE_TAG_CLOUD*`, `IO_REPARSE_TAG_WOF`); on Unix, use `O_NOFOLLOW` and verify regular files.
- **Unsaved-changes protection (`MUST`, Tier 2A for editable apps):** Keep unsaved drafts in memory (never external temp folders). Show dirty dot `●`, suppress self-save file-watcher echoes (via content fingerprinting), surface non-destructive external-change conflict banners (*Reload from Disk* / *Keep My Edits*), and confirm before discarding unsaved edits on close/reload/exit.

---

## 5. OS & Desktop Integration (`SHOULD`, Tier 3)

- **Owner-only single-instance IPC (tabbed apps):** Windows Named Pipe with `PIPE_REJECT_REMOTE_CLIENTS`, owner SID, and bounded read timeout (e.g., 1 s); Linux `$XDG_RUNTIME_DIR` Unix socket with `0600` permissions. Support `--new-window` to bypass tab forwarding.
- **No-admin per-user file association:** Register extensions via `HKCU\Software\Classes` on Windows and XDG `.desktop` + `xdg-mime` (`~/.local/share/applications/cael<tool>.desktop`) on Linux. Expose toggles in **Preferences → Windows / Desktop** and via `--register` / `--unregister`.
- **Window ergonomics:** Support **Always on Top** (`Ctrl+Shift+P`), monitor-clamped window geometry restoration (never reopen off-screen after disconnecting a display), and drag-and-drop file/folder opening.
