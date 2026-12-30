#!/usr/bin/env python3
"""Deterministically render the published Applications table in profile/README.md.

Queries the public GitHub REST API for non-archived public repositories in the
organization that have at least one published (non-draft, non-prerelease)
GitHub Release, sorts them alphabetically by display name, and rewrites only
the block between ``<!-- BEGIN:AUTO-APPS -->`` and ``<!-- END:AUTO-APPS -->``.

Pure Python 3 stdlib (zero third-party dependencies).
"""

from __future__ import annotations

import argparse
import base64
from dataclasses import dataclass
import json
import os
from pathlib import Path
import re
import sys
import unittest
from typing import Any
import urllib.error
import urllib.parse
import urllib.request

BEGIN_MARKER = "<!-- BEGIN:AUTO-APPS -->"
END_MARKER = "<!-- END:AUTO-APPS -->"

DEFAULT_ORG = "cael-apps"
DEFAULT_API_BASE = "https://api.github.com"
EXCLUDED_REPOS = frozenset({".github", "cael-kit", "cael-app-template"})
ICON_CANDIDATES = ("assets/icon-128.png", "app/icons/icon-128.png")

HTTP_TIMEOUT_SECS = 15
MAX_RESPONSE_BYTES = 4 * 1024 * 1024
MAX_PAGES = 20

ORG_RE = re.compile(r"^[A-Za-z0-9](?:[A-Za-z0-9-]{0,37}[A-Za-z0-9])?$")
REPO_RE = re.compile(r"^[A-Za-z0-9._-]+$")
DISPLAY_NAME_RE = re.compile(r"^[A-Za-z][A-Za-z0-9 .-]{0,40}$")
RELEASE_YML_NAME_RE = re.compile(r"""^\s*display_name:\s*["']?([^"'\r\n#]+)["']?\s*$""", re.MULTILINE)
DESKTOP_NAME_RE = re.compile(r"^\s*Name=(.+?)\s*$", re.MULTILINE)
UNSAFE_TEXT_RE = re.compile(r"[\u200e\u200f\u202a-\u202e\u2066-\u2069\x00-\x1f\x7f]")
WHITESPACE_RE = re.compile(r"\s+")


class RenderError(RuntimeError):
    """Deterministic profile rendering failure."""


@dataclass(frozen=True)
class AppEntry:
    repo: str
    display_name: str
    description: str
    tag: str
    icon_url: str | None


def sanitize_table_cell(text: str, fallback: str = "") -> str:
    cleaned = (text or "").replace("\r", " ").replace("\n", " ").replace("\t", " ")
    cleaned = UNSAFE_TEXT_RE.sub("", cleaned)
    cleaned = WHITESPACE_RE.sub(" ", cleaned).strip()
    if not cleaned:
        cleaned = fallback
    return cleaned.replace("|", r"\|")


def derive_fallback_display_name(repo: str) -> str:
    if repo.lower().startswith("cael") and len(repo) > 4:
        suffix = repo[4:]
        if suffix.startswith("-"):
            return repo
        return "Cael" + suffix[:1].upper() + suffix[1:]
    return repo


def extract_display_name_from_release(release_name: str, tag_name: str) -> str | None:
    name = sanitize_table_cell(release_name)
    tag = (tag_name or "").strip()
    if not name or not tag:
        return None
    if name.lower().endswith(tag.lower()):
        prefix = name[: len(name) - len(tag)].rstrip(" -–—:")
        if prefix and DISPLAY_NAME_RE.match(prefix):
            return prefix
    return None


def extract_display_name_from_release_yml(text: str) -> str | None:
    m = RELEASE_YML_NAME_RE.search(text or "")
    if not m:
        return None
    candidate = sanitize_table_cell(m.group(1))
    if candidate and DISPLAY_NAME_RE.match(candidate):
        return candidate
    return None


def extract_display_name_from_desktop(text: str) -> str | None:
    m = DESKTOP_NAME_RE.search(text or "")
    if not m:
        return None
    candidate = sanitize_table_cell(m.group(1))
    if candidate and DISPLAY_NAME_RE.match(candidate):
        return candidate
    return None


def extract_display_name_from_tauri(text: str) -> str | None:
    try:
        data = json.loads(text)
    except ValueError:
        return None
    if not isinstance(data, dict):
        return None
    candidate = data.get("productName")
    if isinstance(candidate, str):
        cleaned = sanitize_table_cell(candidate)
        if cleaned and DISPLAY_NAME_RE.match(cleaned):
            return cleaned
    return None


class GitHubApiClient:
    def __init__(
        self,
        token: str | None = None,
        api_base: str = DEFAULT_API_BASE,
    ) -> None:
        self.token = (token or "").strip() or None
        self.api_base = api_base.rstrip("/")

    def get_json(self, path: str) -> tuple[int, Any]:
        url = f"{self.api_base}{path}"
        headers = {
            "Accept": "application/vnd.github+json",
            "X-GitHub-Api-Version": "2022-11-28",
            "User-Agent": "cael-profile-renderer",
        }
        if self.token:
            headers["Authorization"] = f"Bearer {self.token}"
        req = urllib.request.Request(url, headers=headers, method="GET")
        try:
            with urllib.request.urlopen(req, timeout=HTTP_TIMEOUT_SECS) as resp:
                raw = resp.read(MAX_RESPONSE_BYTES + 1)
                if len(raw) > MAX_RESPONSE_BYTES:
                    raise RenderError(f"GitHub API response exceeded {MAX_RESPONSE_BYTES} bytes for {path}")
                return resp.status, json.loads(raw.decode("utf-8")) if raw else None
        except urllib.error.HTTPError as exc:
            if exc.code == 404:
                return 404, None
            body = ""
            try:
                body = exc.read(512).decode("utf-8", errors="replace").strip()
            except Exception:
                pass
            raise RenderError(f"GitHub API GET {path} failed with HTTP {exc.code}: {body[:200]}") from None
        except RenderError:
            raise
        except Exception as exc:
            raise RenderError(f"GitHub API GET {path} failed: {exc}") from None

    def get_text_file(self, org: str, repo: str, path: str, ref: str) -> str | None:
        qref = urllib.parse.quote(ref, safe="")
        qpath = urllib.parse.quote(path, safe="/")
        status, data = self.get_json(f"/repos/{org}/{repo}/contents/{qpath}?ref={qref}")
        if status == 404 or not isinstance(data, dict):
            return None
        content = data.get("content")
        encoding = data.get("encoding")
        if not isinstance(content, str) or encoding != "base64":
            return None
        try:
            return base64.b64decode(content).decode("utf-8", errors="replace")
        except Exception:
            return None

    def path_exists(self, org: str, repo: str, path: str, ref: str) -> bool:
        qref = urllib.parse.quote(ref, safe="")
        qpath = urllib.parse.quote(path, safe="/")
        status, data = self.get_json(f"/repos/{org}/{repo}/contents/{qpath}?ref={qref}")
        return status == 200 and isinstance(data, dict) and data.get("type") == "file"

    def list_public_repos(self, org: str) -> list[dict[str, Any]]:
        out: list[dict[str, Any]] = []
        for page in range(1, MAX_PAGES + 1):
            status, batch = self.get_json(f"/orgs/{org}/repos?type=public&per_page=100&page={page}")
            if status != 200 or not isinstance(batch, list):
                raise RenderError(f"Unexpected response listing repos for {org} (page {page}): HTTP {status}")
            out.extend(batch)
            if len(batch) < 100:
                break
        return out


def resolve_display_name(
    client: Any,
    org: str,
    repo: str,
    default_branch: str,
    release_name: str,
    tag_name: str,
) -> str:
    from_release = extract_display_name_from_release(release_name, tag_name)
    if from_release:
        return from_release

    release_yml = client.get_text_file(org, repo, ".github/workflows/release.yml", default_branch)
    if release_yml:
        from_yml = extract_display_name_from_release_yml(release_yml)
        if from_yml:
            return from_yml

    desktop = client.get_text_file(org, repo, f"packaging/linux/{repo}.desktop", default_branch)
    if desktop:
        from_desktop = extract_display_name_from_desktop(desktop)
        if from_desktop:
            return from_desktop

    tauri = client.get_text_file(org, repo, "app/tauri.conf.json", default_branch)
    if tauri:
        from_tauri = extract_display_name_from_tauri(tauri)
        if from_tauri:
            return from_tauri

    return derive_fallback_display_name(repo)


def resolve_icon_url(client: Any, org: str, repo: str, default_branch: str) -> str | None:
    qbranch = urllib.parse.quote(default_branch, safe="")
    for candidate in ICON_CANDIDATES:
        if client.path_exists(org, repo, candidate, default_branch):
            return f"https://raw.githubusercontent.com/{org}/{repo}/{qbranch}/{candidate}"
    return None


def collect_released_apps(client: Any, org: str) -> list[AppEntry]:
    if not ORG_RE.match(org):
        raise RenderError(f"Invalid GitHub org name: {org!r}")

    repos = client.list_public_repos(org)
    entries: list[AppEntry] = []

    for repo_obj in repos:
        if not isinstance(repo_obj, dict):
            continue
        name = str(repo_obj.get("name") or "").strip()
        if not name or not REPO_RE.match(name):
            continue
        if name in EXCLUDED_REPOS:
            continue
        if repo_obj.get("archived") or repo_obj.get("private") or repo_obj.get("disabled"):
            continue

        status, rel = client.get_json(f"/repos/{org}/{name}/releases/latest")
        if status == 404 or not isinstance(rel, dict):
            continue
        if rel.get("draft") or rel.get("prerelease"):
            continue
        tag = sanitize_table_cell(str(rel.get("tag_name") or ""))
        if not tag:
            continue

        default_branch = str(repo_obj.get("default_branch") or "main").strip() or "main"
        display_name = resolve_display_name(
            client,
            org,
            name,
            default_branch,
            str(rel.get("name") or ""),
            tag,
        )
        description = sanitize_table_cell(
            str(repo_obj.get("description") or ""),
            fallback="Offline Rust utility",
        )
        icon_url = resolve_icon_url(client, org, name, default_branch)
        entries.append(
            AppEntry(
                repo=name,
                display_name=display_name,
                description=description,
                tag=tag,
                icon_url=icon_url,
            )
        )

    if not entries:
        raise RenderError(f"Refusing to render empty Applications table for org {org!r}.")

    entries.sort(key=lambda e: (e.display_name.casefold(), e.repo.casefold()))
    return entries


def render_table_block(org: str, entries: list[AppEntry], eol: str = "\n") -> str:
    if not entries:
        raise RenderError("Cannot render an empty Applications table.")
    lines = [
        BEGIN_MARKER,
        "| App | Description | Status |",
        "| :---: | --- | --- |",
    ]
    for e in entries:
        repo_url = f"https://github.com/{org}/{e.repo}"
        if e.icon_url:
            app_cell = f'[<img src="{e.icon_url}" width="48" height="48" alt=""><br>**{e.display_name}**]({repo_url})'
        else:
            app_cell = f"[**{e.display_name}**]({repo_url})"
        lines.append(f"| {app_cell} | {e.description} | Public (`{e.tag}`) |")
    lines.append(END_MARKER)
    return eol.join(lines)


def replace_marked_block(document: str, new_block: str) -> str:
    begin_count = document.count(BEGIN_MARKER)
    end_count = document.count(END_MARKER)
    if begin_count != 1 or end_count != 1:
        raise RenderError(
            f"Expected exactly one {BEGIN_MARKER} and one {END_MARKER} marker "
            f"(found begin={begin_count}, end={end_count})."
        )
    begin_idx = document.index(BEGIN_MARKER)
    end_idx = document.index(END_MARKER)
    if end_idx < begin_idx:
        raise RenderError(f"Marker order invalid: {END_MARKER} appears before {BEGIN_MARKER}.")
    return document[:begin_idx] + new_block + document[end_idx + len(END_MARKER) :]


def run_self_test() -> None:
    class FakeGitHubClient:
        def __init__(
            self,
            repos: list[dict[str, Any]],
            releases: dict[str, tuple[int, dict[str, Any] | None]],
            files: dict[tuple[str, str], str],
            icons: set[tuple[str, str]],
        ) -> None:
            self.repos = repos
            self.releases = releases
            self.files = files
            self.icons = icons

        def list_public_repos(self, org: str) -> list[dict[str, Any]]:
            return list(self.repos)

        def get_json(self, path: str) -> tuple[int, Any]:
            m = re.match(r"^/repos/[^/]+/([^/]+)/releases/latest$", path)
            if m:
                return self.releases.get(m.group(1), (404, None))
            raise AssertionError(f"Unexpected get_json path: {path}")

        def get_text_file(self, org: str, repo: str, path: str, ref: str) -> str | None:
            return self.files.get((repo, path))

        def path_exists(self, org: str, repo: str, path: str, ref: str) -> bool:
            return (repo, path) in self.icons

    class RenderTests(unittest.TestCase):
        def _sample_client(self) -> FakeGitHubClient:
            repos = [
                {"name": ".github", "default_branch": "main", "archived": False, "private": False},
                {"name": "cael-kit", "default_branch": "main", "archived": False, "private": False},
                {"name": "cael-app-template", "default_branch": "main", "archived": False, "private": False},
                {"name": "caelold", "default_branch": "main", "archived": True, "private": False},
                {"name": "caelpriv", "default_branch": "main", "archived": False, "private": True},
                {"name": "caelunrel", "default_branch": "main", "archived": False, "private": False, "description": "Unreleased"},
                {"name": "caelpre", "default_branch": "main", "archived": False, "private": False, "description": "Prerelease"},
                {"name": "caelzip", "default_branch": "main", "archived": False, "private": False, "description": "Archive\nmanager | fast\u202e"},
                {"name": "caeldir", "default_branch": "main", "archived": False, "private": False, "description": "Disk analyzer"},
                {"name": "caelbit", "default_branch": "main", "archived": False, "private": False, "description": "Memory editor"},
                {"name": "caelcli", "default_branch": "main", "archived": False, "private": False, "description": "CLI tool"},
                {"name": "caelmark", "default_branch": "main", "archived": False, "private": False, "description": "Markdown app"},
                {"name": "caelrename", "default_branch": "main", "archived": False, "private": False, "description": "Renamer"},
                {"name": "caellog", "default_branch": "main", "archived": False, "private": False, "description": "Log viewer"},
                {"name": "caelcert", "default_branch": "main", "archived": False, "private": False, "description": "Cert tool"},
                {"name": "caelcsv", "default_branch": "main", "archived": False, "private": False, "description": "CSV tool"},
                {"name": "caeljson", "default_branch": "main", "archived": False, "private": False, "description": "JSON tool"},
            ]
            releases = {
                "cael-kit": (200, {"tag_name": "v0.10.0", "name": "v0.10.0", "draft": False, "prerelease": False}),
                "caelunrel": (404, None),
                "caelpre": (200, {"tag_name": "v0.1.0-rc.1", "name": "CaelPre v0.1.0-rc.1", "draft": False, "prerelease": True}),
                "caelzip": (200, {"tag_name": "v0.1.0", "name": "CaelZip v0.1.0", "draft": False, "prerelease": False}),
                "caeldir": (200, {"tag_name": "v0.6.0", "name": "v0.6.0", "draft": False, "prerelease": False}),
                "caelbit": (200, {"tag_name": "v0.21.0", "name": "v0.21.0", "draft": False, "prerelease": False}),
                "caelcli": (200, {"tag_name": "v0.1.0", "name": "v0.1.0", "draft": False, "prerelease": False}),
                "caelmark": (200, {"tag_name": "v0.20.0", "name": "CaelMark v0.20.0", "draft": False, "prerelease": False}),
                "caelrename": (200, {"tag_name": "v0.2.0", "name": "CaelRename v0.2.0", "draft": False, "prerelease": False}),
                "caellog": (200, {"tag_name": "v0.1.0", "name": "CaelLog v0.1.0", "draft": False, "prerelease": False}),
                "caelcert": (200, {"tag_name": "v0.1.0", "name": "CaelCert v0.1.0", "draft": False, "prerelease": False}),
                "caelcsv": (200, {"tag_name": "v0.6.0", "name": "CaelCSV v0.6.0", "draft": False, "prerelease": False}),
                "caeljson": (200, {"tag_name": "v0.6.0", "name": "CaelJSON v0.6.0", "draft": False, "prerelease": False}),
            }
            files = {
                ("caeldir", ".github/workflows/release.yml"): "  display_name: CaelDIR\n",
                ("caelbit", "packaging/linux/caelbit.desktop"): "[Desktop Entry]\nName=CaelBit\n",
            }
            icons = {
                ("caelzip", "assets/icon-128.png"),
                ("caelbit", "app/icons/icon-128.png"),
                ("caeldir", "assets/icon-128.png"),
            }
            return FakeGitHubClient(repos, releases, files, icons)

        def test_collect_sort_filter_and_sanitize(self) -> None:
            entries = collect_released_apps(self._sample_client(), "cael-apps")
            names = [e.display_name for e in entries]
            self.assertEqual(
                names,
                [
                    "CaelBit",
                    "CaelCert",
                    "CaelCli",
                    "CaelCSV",
                    "CaelDIR",
                    "CaelJSON",
                    "CaelLog",
                    "CaelMark",
                    "CaelRename",
                    "CaelZip",
                ],
            )
            by_repo = {e.repo: e for e in entries}
            self.assertEqual(by_repo["caelzip"].description, r"Archive manager \| fast")
            self.assertEqual(
                by_repo["caelzip"].icon_url,
                "https://raw.githubusercontent.com/cael-apps/caelzip/main/assets/icon-128.png",
            )
            self.assertEqual(
                by_repo["caelbit"].icon_url,
                "https://raw.githubusercontent.com/cael-apps/caelbit/main/app/icons/icon-128.png",
            )
            self.assertIsNone(by_repo["caelcli"].icon_url)

        def test_render_and_idempotency(self) -> None:
            entries = collect_released_apps(self._sample_client(), "cael-apps")
            doc = f"# Org\r\n\r\n{BEGIN_MARKER}\r\nstale\r\n{END_MARKER}\r\n\r\n## Tail\r\n"
            once = replace_marked_block(doc, render_table_block("cael-apps", entries, eol="\r\n"))
            self.assertIn("\r\n| [**CaelCli**](https://github.com/cael-apps/caelcli) |", once)
            self.assertNotIn("stale", once)
            self.assertIn("## Tail\r\n", once)
            twice = replace_marked_block(once, render_table_block("cael-apps", entries, eol="\r\n"))
            self.assertEqual(once, twice)

        def test_fail_closed_markers_and_empty(self) -> None:
            with self.assertRaises(RenderError):
                replace_marked_block("# no markers\n", "x")
            with self.assertRaises(RenderError):
                replace_marked_block(f"{BEGIN_MARKER}\n{BEGIN_MARKER}\n{END_MARKER}", "x")
            with self.assertRaises(RenderError):
                replace_marked_block(f"{END_MARKER}\n{BEGIN_MARKER}", "x")
            empty_client = FakeGitHubClient([], {}, {}, set())
            with self.assertRaises(RenderError):
                collect_released_apps(empty_client, "cael-apps")

    suite = unittest.defaultTestLoader.loadTestsFromTestCase(RenderTests)
    res = unittest.TextTestRunner(verbosity=0).run(suite)
    if not res.wasSuccessful():
        sys.exit(1)
    print("render_org_profile.py self-test: PASS")


def main() -> int:
    ap = argparse.ArgumentParser(description="Render published org apps table into profile/README.md.")
    ap.add_argument("--org", default=DEFAULT_ORG, help="GitHub organization name (default: cael-apps).")
    ap.add_argument("--profile", default="profile/README.md", help="Path to profile/README.md.")
    mode = ap.add_mutually_exclusive_group()
    mode.add_argument("--write", action="store_true", help="Write updated content back to --profile.")
    mode.add_argument("--check", action="store_true", help="Exit 1 if --profile is out of date.")
    mode.add_argument("--dry-run", action="store_true", help="Print rendered table block without writing.")
    ap.add_argument("--self-test", action="store_true", help="Run offline unit tests.")
    args = ap.parse_args()

    if args.self_test:
        run_self_test()
        return 0

    profile_path = Path(args.profile)
    try:
        token = os.environ.get("GITHUB_TOKEN") or os.environ.get("GH_TOKEN") or None
        client = GitHubApiClient(token=token)
        entries = collect_released_apps(client, args.org)

        raw = profile_path.read_bytes().decode("utf-8")
        eol = "\r\n" if "\r\n" in raw else "\n"
        block = render_table_block(args.org, entries, eol=eol)
        updated = replace_marked_block(raw, block)

        if args.dry_run:
            sys.stdout.write(block + "\n")
            return 0
        if args.check:
            if updated != raw:
                print(f"{profile_path} is out of date ({len(entries)} released apps).", file=sys.stderr)
                return 1
            print(f"{profile_path} is up to date ({len(entries)} released apps).")
            return 0
        if args.write:
            if updated != raw:
                profile_path.write_bytes(updated.encode("utf-8"))
                print(f"Updated {profile_path} ({len(entries)} released apps).")
            else:
                print(f"{profile_path} already up to date ({len(entries)} released apps).")
            return 0

        sys.stdout.write(block + "\n")
        return 0
    except RenderError as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
