"""Checks the shared project structure. Comes from the project template: do not edit."""
# Projects format and lint differently, so both tools leave this file alone.
# ruff: noqa
# fmt: off

import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
REQUIRED = [
    ".github/workflows",
    ".pre-commit-config.yaml",
    "README.md",
    "docs/adr",
    "pyproject.toml",
    "uv.lock",
]
ADR_NAME = re.compile(r"\d{4}-[a-z0-9]+(-[a-z0-9]+)*\.md")


def test_required_files_exist():
    missing = [name for name in REQUIRED if not (ROOT / name).exists()]
    assert not missing, f"missing from the shared structure: {missing}"


def test_decision_records_are_named_and_numbered():
    skip = {"README.md", ".DS_Store"}
    names = sorted(p.name for p in (ROOT / "docs/adr").glob("*") if p.name not in skip)
    bad = [name for name in names if not ADR_NAME.fullmatch(name)]
    assert not bad, f"use NNNN-short-title.md for: {bad}"
    numbers = [int(name[:4]) for name in names]
    assert numbers == list(range(1, len(names) + 1)), f"number them 1, 2, 3: {numbers}"


def test_private_pages_are_not_committed():
    git = ["git", "ls-files", "summary"]
    tracked = subprocess.run(git, cwd=ROOT, capture_output=True, text=True).stdout
    assert not tracked, "summary/ is private: run git rm -r --cached summary"
