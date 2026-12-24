# project-template

One structure for all my Python projects: `uv`, `ruff`, `pytest`, pre-commit, GitHub Actions
and decision records. It is a [Copier](https://copier.readthedocs.io) template, so a project
can pull in later improvements instead of drifting away.

## New project

```bash
uvx copier copy gh:magicmayonaise/project-template my-project
cd my-project && git init && uv sync && uv run pre-commit install
```

## Project already under way

Start from a new branch with everything committed. Answer **yes** to "already under way", and
**no** to CI or pre-commit if the project has its own. Existing files are not replaced.

```bash
uvx copier copy gh:magicmayonaise/project-template .
uv add --dev ruff pytest pre-commit
uv run pytest tests/test_structure.py   # lists what is still missing
```

## Get later improvements

```bash
uvx copier update   # needs a clean git status; review the diff before you commit
```

## What keeps the structure in place

`tests/test_structure.py` runs with the project's own tests, so CI and pre-commit both
enforce it. It checks that the shared files exist, that decision records are named
`NNNN-short-title.md` with no gaps, and that private `summary/` pages are not committed.

## Change the template

Edit `template/`, run `bash test_template.sh`, merge, then tag a version such as `v0.2.0`.
Copier updates projects to the newest tag.
