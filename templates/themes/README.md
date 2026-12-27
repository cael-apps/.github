# CaelApps Canonical Theme Pack

Drop-in CSS themes shared across CaelApps desktop GUI applications. All 12 built-in themes implement the canonical 27-token contract and pass WCAG 2.1 AA (`>= 4.5:1`) contrast checks in both Light and Dark modes.

See [`design-tokens-and-theming.md`](../../guidelines/design-tokens-and-theming.md) for usage rules and [`theme_contrast_test.rs`](../theme_contrast_test.rs) for the automated CI integrity test.

## Built-In Themes

| File | Display Name | Character |
| --- | --- | --- |
| `default.css` | Default | Crisp white Light / true-black (`#000000`) Dark with cool blue accent |
| `catppuccin.css` | Catppuccin | Latte / Mocha pastel balance |
| `dracula.css` | Dracula | Warm off-white / dark violet-slate |
| `github.css` | GitHub | Neutral GitHub Light / Dark |
| `gruvbox.css` | Gruvbox | Retro warm cream / dark charcoal |
| `high-contrast.css` | High Contrast | Maximum contrast Light / true-black Dark |
| `nord.css` | Nord | Cool arctic slate |
| `one-dark.css` | One Dark | Balanced editor neutrals |
| `paper.css` | Paper | Warm ivory / espresso |
| `sepia.css` | Sepia | Low-glare aged paper / umber |
| `solarized.css` | Solarized | Classic Ethan Schoonover palette |
| `tokyo-night.css` | Tokyo Night | Cool twilight indigo |

`default.css` **MUST** remain unmodified as the unified CaelApps default theme. An app **MAY** ship one optional bonus signature theme (e.g., matching the app's icon accent color) alongside these 12 files.

## Theme File Format

1. Place an optional display name comment in the first 5 lines: `/* @name: Display Name */`. If omitted, derive the label from the sanitized filename stem.
2. Define both `html[data-theme="light"] { color-scheme: light; ... }` and `html[data-theme="dark"] { color-scheme: dark; ... }`.
3. Define all 27 canonical custom properties in **both** blocks so themes stay 100% portable across every Cael app—even if an app does not render blockquotes (`--quote-border`) or code blocks (`--code-bg`).
4. Use 3-digit or 6-digit `#rrggbb` hex values for contrast-checked tokens and titlebar colors (`--bg`, `--bg-elevated`, `--bg-toolbar`, `--text`, `--text-muted`, `--accent`, `--accent-fg`, `--alert-tip`, `--alert-warning`, `--alert-caution`, and `--find-bg` on `high-contrast`).

## Required 27 Custom Properties

- **Surfaces:** `--bg`, `--bg-elevated`, `--bg-toolbar`, `--bg-hover`, `--bg-active`
- **Ink:** `--text`, `--text-muted`
- **Borders:** `--border`, `--border-muted`
- **Accent:** `--accent`, `--accent-fg`
- **Content / Data:** `--code-bg`, `--inline-code-bg`, `--quote-border`, `--table-alt`
- **Elevation:** `--shadow`
- **Find / Highlight:** `--find-bg`, `--find-active-bg`, `--find-active-fg`
- **Semantic Status:** `--alert-note`, `--alert-tip`, `--alert-important`, `--alert-warning`, `--alert-caution`
- **Scrollbars:** `--scrollbar-track`, `--scrollbar-thumb`, `--scrollbar-thumb-hover`

## Embedding Themes via `build.rs`

Copy `themes/*.css` into your crate's `themes/` directory and embed them at compile time with `default` sorted first:

```rust
use std::path::Path;

fn parse_theme_display_name(id: &str, css: &str) -> String {
    for line in css.lines().take(5) {
        let trimmed = line.trim();
        if let Some(inner) = trimmed.strip_prefix("/*").and_then(|s| s.strip_suffix("*/")) {
            if let Some(name) = inner.trim().strip_prefix("@name:") {
                let name = name.trim();
                if !name.is_empty() {
                    return name.to_string();
                }
            }
        }
    }
    id.split(['-', '_'])
        .filter(|p| !p.is_empty())
        .map(|p| {
            let mut c = p.chars();
            c.next().map(|f| f.to_uppercase().to_string() + c.as_str()).unwrap_or_default()
        })
        .collect::<Vec<_>>()
        .join(" ")
}

fn generate_builtin_themes(manifest_dir: &Path, out_dir: &Path) {
    println!("cargo:rerun-if-changed=themes");
    let mut entries = Vec::new();
    if let Ok(read_dir) = std::fs::read_dir(manifest_dir.join("themes")) {
        for entry in read_dir.flatten() {
            let path = entry.path();
            if !path.is_file()
                || !path.extension().and_then(|e| e.to_str()).is_some_and(|e| e.eq_ignore_ascii_case("css"))
            {
                continue;
            }
            println!("cargo:rerun-if-changed={}", path.display());
            let Some(stem) = path.file_stem().and_then(|s| s.to_str()) else { continue };
            let id: String = stem
                .to_ascii_lowercase()
                .chars()
                .filter(|c| c.is_ascii_alphanumeric() || *c == '-' || *c == '_')
                .collect();
            if id.is_empty() {
                continue;
            }
            let css = std::fs::read_to_string(&path).unwrap_or_default();
            let name = parse_theme_display_name(&id, &css);
            entries.push((id, name, css));
        }
    }
    entries.sort_by(|a, b| match (a.0 == "default", b.0 == "default") {
        (true, false) => std::cmp::Ordering::Less,
        (false, true) => std::cmp::Ordering::Greater,
        _ => a.0.cmp(&b.0),
    });
    let mut out = String::from("pub const BUILTIN_THEMES: &[(&str, &str, &str)] = &[\n");
    for (id, name, css) in &entries {
        out.push_str(&format!("    ({id:?}, {name:?}, {css:?}),\n"));
    }
    out.push_str("];\n");
    std::fs::write(out_dir.join("builtin_themes.rs"), out).expect("write builtin_themes.rs");
}
```

## User Overrides

When Tier 3 custom theming is enabled, load user-provided themes from both the shared publisher folder and the app-specific config directory (precedence: **`app > shared > built-in`**), plus optional app-level `custom.css`:

- **Windows (app):** `%APPDATA%\Cael\Cael<Tool>\themes\*.css` and `custom.css`
- **Windows (shared):** `%APPDATA%\Cael\themes\*.css`
- **Linux (app):** `~/.config/cael/cael<tool>/themes/*.css` and `custom.css`
- **Linux (shared):** `~/.config/cael/themes/*.css`

### Hardening & Limits

- **Filename stems:** ASCII slugs matching `[a-z0-9_-]` (1–64 characters); OS junk (`desktop.ini`, `thumbs.db`, `.DS_Store`) and `README.md` are silently ignored.
- **Validation:** Pre-open UNC/device, NTFS ADS colon, symlink, and reparse-point checks; strict UTF-8; BiDi/control characters stripped from `/* @name: ... */` (first 5 lines, max 64 chars) and basename-only warnings.
- **Resource caps:** **2 MiB** per `.css` file, **32** loaded files per folder, **64** total across shared + app, **256** scanned entries per folder, and **32** surfaced warnings.
- **UI controls:** Standardized **Open Themes Folder**, optional **Open `custom.css`**, **Export Current Theme…** (atomic write with `(Custom)` display name), and **Reload Themes** controls with inline status and warning diagnostics.

## Verification

Run the zero-dependency WCAG 2.1 AA test suite from [`theme_contrast_test.rs`](../theme_contrast_test.rs) in CI for every app that ships themes.
