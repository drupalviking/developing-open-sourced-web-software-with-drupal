#!/usr/bin/env python3
"""Rebuild this book, and the readers' repository with it.

Usage:
  python3 tools/release.py                  # book/, the PDF, the readers' repository
  python3 tools/release.py --export-sites   # first export the test sites into sites/

The readers' repository is https://github.com/drupalviking/drupal-open-university-books,
cloned next to this one (or wherever READERS_DIR says). It's put together from:

  readers/    -> its README, licenses and scripts/
  examples/   -> site-building/examples/
  sites/      -> sites/

Only committed files are copied, so what readers get always matches a commit
here; this script stops when one of those folders, or book/, has changes that
aren't committed. The PDF isn't copied: it goes in a GitHub Release, by hand.
Nothing is committed or pushed, in either repository.
"""
from __future__ import annotations

import io
import os
import shutil
import subprocess
import sys
import tarfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
READERS = Path(os.environ.get("READERS_DIR", ROOT.parent / "drupal-open-university-books"))
ADDRESS = "drupalviking/drupal-open-university-books"
SOURCES = ["readers", "examples", "sites"]
# What this script owns over there, and replaces. Other books' folders stay.
OWNED = ["README.md", "LICENSES.md", ".gitignore", "licenses", "scripts", "site-building", "sites"]


class ReleaseError(Exception):
    pass


def git(folder: Path, *arguments: str) -> str:
    return subprocess.run(["git", "-C", str(folder), *arguments], check=True, capture_output=True, text=True).stdout.strip()


def run(*command: str) -> None:
    print(f"== {' '.join(command)}", flush=True)
    if subprocess.run(command, cwd=ROOT).returncode:
        raise ReleaseError(f"{command[-1]} failed; nothing was copied.")


def target(name: str) -> Path | None:
    """Where a file of this repository goes in the readers' repository."""
    first, _, rest = name.partition("/")
    if first == "readers":
        return Path(".gitignore" if rest == "gitignore" else rest)
    if first == "examples":
        return Path("site-building") / name
    return Path(name) if first == "sites" else None


def main() -> int:
    arguments = sys.argv[1:]
    if arguments not in ([], ["--export-sites"]):
        raise ReleaseError("Usage: python3 tools/release.py [--export-sites]")
    if not (READERS / ".git").is_dir():
        raise ReleaseError(f"The readers' repository isn't at {READERS}: clone it there, or set READERS_DIR.")
    if ADDRESS not in git(READERS, "remote", "get-url", "origin"):
        raise ReleaseError(f"{READERS} isn't a clone of {ADDRESS}.")
    has_commits = subprocess.run(["git", "-C", str(READERS), "rev-parse", "-q", "--verify", "HEAD"], capture_output=True).returncode == 0
    if has_commits and git(READERS, "status", "--porcelain"):
        raise ReleaseError(f"{READERS} has changes that aren't committed. Commit them or undo them first.")

    if arguments:
        run("bash", "tools/export-sites.sh")
    run(sys.executable, "tools/build.py")
    if changed := git(ROOT, "status", "--porcelain", "--", *SOURCES, "book", "manuscript"):
        raise ReleaseError(f"Commit these first, then run this again:\n{changed}")
    run(sys.executable, "tools/pdf.py")

    archive = subprocess.run(["git", "-C", str(ROOT), "archive", "HEAD", *SOURCES], check=True, capture_output=True).stdout
    for name in OWNED:
        path = READERS / name
        if path.is_dir():
            shutil.rmtree(path)
        elif path.exists():
            path.unlink()
    count = 0
    with tarfile.open(fileobj=io.BytesIO(archive)) as files:
        for member in files:
            if not member.isfile():
                continue
            path = READERS / target(member.name)
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(files.extractfile(member).read())
            path.chmod(0o755 if member.mode & 0o100 else 0o644)
            count += 1

    commit = git(ROOT, "rev-parse", "--short", "HEAD")
    print(f"""
Copied {count} files to {READERS}. Next, by hand:

  1. Look at the changes there, commit them (for example: "Building Websites with
     Drupal, from {commit}"), and push both repositories.
  2. On GitHub, make a new Release there, and attach every book's PDF, because the
     README links to the latest Release. This book's: build/building-websites-with-drupal.pdf""")
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except ReleaseError as error:
        print(f"error: {error}", file=sys.stderr)
        sys.exit(1)
