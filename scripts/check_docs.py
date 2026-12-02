#!/usr/bin/env python3
"""Validate documentation inventory, links, mdBook output, and browser-rendered Mermaid."""

from __future__ import annotations

import argparse
import functools
import os
import re
import shutil
import subprocess
import sys
import tempfile
import threading
from html.parser import HTMLParser
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import unquote

ROOT = Path(__file__).resolve().parent.parent
SITE = ROOT / "site"
SUMMARY = ROOT / "docs" / "SUMMARY.md"
LINK_RE = re.compile(r"!?\[[^\]]*\]\(\s*(?:<([^>]+)>|([^\s)]+))(?:\s+[^)]*)?\)")
SUMMARY_LINK_RE = re.compile(r"\]\(([^)]+\.md)\)")
MERMAID_ERRORS = ("syntax error in text", "parse error", "mermaid parse error")


class QuietHandler(SimpleHTTPRequestHandler):
    def log_message(self, _format: str, *args: object) -> None:
        pass


class IdParser(HTMLParser):
    def __init__(self) -> None:
        super().__init__()
        self.ids: set[str] = set()

    def handle_starttag(self, _tag: str, attrs: list[tuple[str, str | None]]) -> None:
        for name, value in attrs:
            if name == "id" and value:
                self.ids.add(value)


class MermaidParser(HTMLParser):
    def __init__(self) -> None:
        super().__init__()
        self.total = 0
        self.with_svg = 0
        self.error_markers: set[str] = set()
        self._inside = False
        self._has_svg = False

    def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        classes = dict(attrs).get("class", "") or ""
        if self._inside and tag == "svg":
            self._has_svg = True
        elif tag == "pre" and "mermaid" in classes.split():
            self.total += 1
            self._inside = True
            self._has_svg = False

    def handle_endtag(self, tag: str) -> None:
        if tag == "pre" and self._inside:
            self.with_svg += int(self._has_svg)
            self._inside = False

    def handle_data(self, data: str) -> None:
        if self._inside:
            lowered = data.lower()
            self.error_markers.update(marker for marker in MERMAID_ERRORS if marker in lowered)


def reader_sources() -> list[Path]:
    files = [
        ROOT / "README.md",
        ROOT / "index.md",
        ROOT / "content" / "MAPPING.md",
        ROOT / "examples" / "gallery.md",
    ]
    for pillar in ("patterns", "architecture", "principles", "practice"):
        files.extend(sorted((ROOT / "content" / pillar).glob("**/*.md")))
    files.extend(sorted((ROOT / "guides").glob("*.md")))
    files.extend(sorted((ROOT / "examples").glob("*/README.md")))
    return list(dict.fromkeys(files))


def summary_targets() -> list[Path]:
    return [ROOT / "docs" / match for match in SUMMARY_LINK_RE.findall(SUMMARY.read_text())]


def check_inventory() -> list[str]:
    errors: list[str] = []
    sources = reader_sources()
    patterns = [
        path
        for path in (ROOT / "content" / "patterns").glob("*/*.md")
        if path.name != "README.md"
    ]
    architectures = list((ROOT / "content" / "architecture").glob("*/*.md"))
    principle_files = [
        path
        for path in (ROOT / "content" / "principles").glob("*.md")
        if path.name not in {"README.md", "TEMPLATE.md"}
    ]
    principle_count = sum(
        len(re.findall(r"^## \d+\.", path.read_text(), re.M)) for path in principle_files
    )
    capstones = [
        path
        for path in (ROOT / "content" / "practice").glob("*.md")
        if path.name != "README.md"
    ]
    example_count = sum(
        len([path for path in (ROOT / "examples" / language).iterdir() if path.is_dir()])
        for language in ("elixir", "dart", "go", "rust")
    )
    mermaid_count = sum(path.read_text().count("```mermaid") for path in sources)
    nav_targets = summary_targets()

    expected = {
        "reader-facing sources": (len(sources), 73),
        "mdBook entries": (len(nav_targets), 68),
        "patterns": (len(patterns), 23),
        "architectures": (len(architectures), 13),
        "principle categories": (len(principle_files), 11),
        "principles": (principle_count, 110),
        "capstones": (len(capstones), 6),
        "examples": (example_count, 92),
    }
    for label, (actual, wanted) in expected.items():
        if actual != wanted:
            errors.append(f"inventory: {label}: expected {wanted}, found {actual}")
    if mermaid_count < 51:
        errors.append(f"inventory: Mermaid coverage regressed below 51 blocks: {mermaid_count}")
    missing_nav = [str(path.relative_to(ROOT)) for path in nav_targets if not path.exists()]
    errors.extend(f"navigation target missing: {path}" for path in missing_nav)
    print(
        f"Inventory OK: {len(sources)} sources, {len(nav_targets)} mdBook entries, "
        f"{len(patterns)} patterns, {len(architectures)} architectures, "
        f"{principle_count} principles, {len(capstones)} capstones, "
        f"{example_count} examples, {mermaid_count} Mermaid blocks"
    )
    return errors


def run_mdbook() -> None:
    print("Building mdBook site...")
    for target in (ROOT / "examples" / "rust").glob("*/target"):
        if target.is_dir():
            shutil.rmtree(target)
    subprocess.run(["mdbook", "build"], cwd=ROOT, check=True)


def site_html_for_markdown(path: Path) -> Path | None:
    try:
        relative = path.resolve().relative_to(ROOT)
    except ValueError:
        return None
    if relative == Path("README.md"):
        return None
    if relative.parts[0] == "content":
        relative = Path(*relative.parts[1:])
    elif relative.parts[0] == "docs":
        relative = Path(*relative.parts[1:])
    html_relative = relative.with_name("index.html") if relative.name == "README.md" else relative.with_suffix(".html")
    return SITE / html_relative


def html_ids(path: Path, cache: dict[Path, set[str]]) -> set[str]:
    if path not in cache:
        parser = IdParser()
        parser.feed(path.read_text(errors="replace"))
        cache[path] = parser.ids
    return cache[path]


def published_source(source: Path) -> Path:
    relative = source.resolve().relative_to(ROOT)
    if relative.parts[0] == "content":
        return ROOT / "docs" / Path(*relative.parts[1:])
    return source


def check_links(only: set[str]) -> list[str]:
    errors: list[str] = []
    id_cache: dict[Path, set[str]] = {}
    sources = reader_sources() + [SUMMARY]
    if only:
        sources = [path for path in sources if any(token in str(path.relative_to(ROOT)) for token in only)]
    for source in sources:
        text = source.read_text()
        published = published_source(source)
        for match in LINK_RE.finditer(text):
            raw = match.group(1) or match.group(2)
            if not raw or raw.startswith(("http://", "https://", "mailto:", "tel:", "//")):
                continue
            raw = unquote(raw)
            target_part, separator, anchor = raw.partition("#")
            target = published if not target_part else Path(os.path.abspath(published.parent / target_part))
            if not target.exists():
                line = text.count("\n", 0, match.start()) + 1
                errors.append(f"{source.relative_to(ROOT)}:{line}: missing link target {raw}")
                continue
            if not separator or not anchor or target.is_dir():
                continue
            html_path = site_html_for_markdown(target)
            if html_path is None or not html_path.exists():
                line = text.count("\n", 0, match.start()) + 1
                errors.append(
                    f"{source.relative_to(ROOT)}:{line}: no generated page for anchor {raw}"
                )
                continue
            if anchor not in html_ids(html_path, id_cache):
                line = text.count("\n", 0, match.start()) + 1
                errors.append(f"{source.relative_to(ROOT)}:{line}: missing anchor {raw}")
    if not errors:
        print(f"Links OK: {len(sources)} sources including docs/SUMMARY.md")
    return errors


def browser_executable() -> str:
    candidates = [
        os.environ.get("CHROME_BIN"),
        shutil.which("chromium"),
        shutil.which("chromium-browser"),
        shutil.which("google-chrome"),
        shutil.which("google-chrome-stable"),
        "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
        "/Applications/Chromium.app/Contents/MacOS/Chromium",
    ]
    for candidate in candidates:
        if candidate and Path(candidate).is_file() and os.access(candidate, os.X_OK):
            return candidate
    raise RuntimeError(
        "No Chrome/Chromium executable found. Install one or set CHROME_BIN to its path."
    )


def mermaid_pages(only: set[str]) -> list[tuple[Path, int]]:
    pages: list[tuple[Path, int]] = []
    for markdown in summary_targets():
        if only and not any(token in str(markdown.relative_to(ROOT)) for token in only):
            continue
        count = markdown.read_text().count("```mermaid")
        if count:
            html_path = site_html_for_markdown(markdown)
            if html_path is None:
                raise RuntimeError(f"Cannot map Mermaid source to HTML: {markdown}")
            pages.append((html_path, count))
    return pages


def check_mermaid(only: set[str]) -> list[str]:
    errors: list[str] = []
    browser = browser_executable()
    pages = mermaid_pages(only)
    handler = functools.partial(QuietHandler, directory=str(SITE))
    server = ThreadingHTTPServer(("127.0.0.1", 0), handler)
    server.daemon_threads = True
    thread = threading.Thread(target=server.serve_forever, daemon=True)
    thread.start()
    print(f"Checking {len(pages)} Mermaid pages in headless Chrome...")
    try:
        with tempfile.TemporaryDirectory(prefix="docs-check-") as temp_dir:
            for index, (html_path, expected) in enumerate(pages, start=1):
                relative = html_path.relative_to(SITE)
                url = f"http://127.0.0.1:{server.server_port}/{relative.as_posix()}"
                profile = Path(temp_dir) / f"profile-{index}"
                command = [
                    browser,
                    "--headless",
                    "--disable-gpu",
                    "--disable-background-networking",
                    "--disable-dev-shm-usage",
                    "--disable-extensions",
                    "--no-first-run",
                    "--no-default-browser-check",
                    "--no-sandbox",
                    "--hide-scrollbars",
                    "--window-size=1280,1000",
                    "--virtual-time-budget=2500",
                    f"--user-data-dir={profile}",
                    "--dump-dom",
                    url,
                ]
                result = subprocess.run(command, capture_output=True, text=True, timeout=30)
                dom = result.stdout
                if result.returncode:
                    errors.append(f"{relative}: Chrome exited {result.returncode}: {result.stderr[-500:]}")
                    continue
                parser = MermaidParser()
                parser.feed(dom)
                if parser.total != expected or parser.with_svg != expected:
                    errors.append(
                        f"{relative}: expected {expected} rendered Mermaid SVGs; "
                        f"found {parser.with_svg}/{parser.total} containers"
                    )
                if parser.error_markers:
                    errors.append(
                        f"{relative}: Mermaid error markers: {', '.join(sorted(parser.error_markers))}"
                    )
    finally:
        server.shutdown()
        server.server_close()
        thread.join(timeout=5)
    if not errors:
        print(f"Mermaid OK: all diagrams on {len(pages)} pages rendered as SVG")
    return errors


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--inventory-only",
        action="store_true",
        help="run canonical inventory checks without building or browser rendering",
    )
    parser.add_argument(
        "--only",
        action="append",
        default=[],
        metavar="PATH_PART",
        help="limit link and Mermaid checks to matching source paths (repeatable)",
    )
    args = parser.parse_args()
    errors = check_inventory()
    if args.inventory_only:
        return print_errors(errors)
    only = set(args.only)
    try:
        run_mdbook()
        errors.extend(check_links(only))
        errors.extend(check_mermaid(only))
    except (RuntimeError, subprocess.CalledProcessError, subprocess.TimeoutExpired) as exc:
        errors.append(str(exc))
    return print_errors(errors)


def print_errors(errors: list[str]) -> int:
    if errors:
        print("\nDocumentation checks failed:", file=sys.stderr)
        for error in errors:
            print(f"- {error}", file=sys.stderr)
        return 1
    print("All documentation checks passed.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
