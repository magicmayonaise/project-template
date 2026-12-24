#!/usr/bin/env bash
# Checks the template: a new project passes its own checks, an existing one is not
# overwritten, and an update arrives without losing local edits.
set -euo pipefail
unset VIRTUAL_ENV
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
g() { git -c user.name=test -c user.email=test@example.invalid -c commit.gpgsign=false "$@"; }
fail() { echo "FAIL: $1" >&2; exit 1; }

# A copy with its own tags, so the test never touches this repo.
mkdir "$work/tpl"
(cd "$here" && git ls-files -z --cached --others --exclude-standard | xargs -0 tar cf - ) | tar xf - -C "$work/tpl"
cd "$work/tpl" && g init -q && g add -A && g commit -qm one && g tag v1.0.0

echo "1. new project passes its own checks"
uvx copier copy -q --defaults --data project_name=new-app --data license=mit --data author=Test "$work/tpl" "$work/new"
cd "$work/new" && g init -q && uv sync -q && g add -A
for f in uv.lock .python-version .copier-answers.yml LICENSE; do
  g ls-files --error-unmatch "$f" >/dev/null || fail "$f is not committed"
done
uv sync -q --locked
uv run ruff check -q . && uv run ruff format -q --check . && uv run pytest -q
uv run pre-commit run --all-files >/dev/null || fail "pre-commit"
g commit -qm start

echo "2. existing project: nothing is overwritten"
mkdir -p "$work/old/.github/workflows" "$work/old/docs/adr" && cd "$work/old"
for f in README.md pyproject.toml .gitignore .pre-commit-config.yaml .github/workflows/ci.yml docs/adr/0001-mine.md; do echo "# mine" > "$f"; done
g init -q && g add -A && g commit -qm start
uvx copier copy -q --defaults --data existing=true --data add_ci=false --data add_pre_commit=false \
  --data project_name=old-app "$work/tpl" .
[ -z "$(g status --short | grep -v '^??' || true)" ] || fail "an existing file changed"
[ ! -e src ] && [ ! -e docs/adr/0001-record-decisions.md ] || fail "added files that belong to new projects only"

echo "3. wrong answer: existing CI is still not replaced"
g add -A && g commit -qm shared
uvx copier copy -q --defaults --data existing=true --data project_name=old-app "$work/tpl" . </dev/null >/dev/null 2>&1 || true
grep -q "# mine" .github/workflows/ci.yml || fail "CI was replaced"

echo "4. an update arrives and keeps local edits"
cd "$work/new"
echo "my text" >> README.md
sed -i.bak 's/timeout-minutes: 15/timeout-minutes: 30/' .github/workflows/ci.yml && rm .github/workflows/ci.yml.bak
g commit -qam "local edits"
cd "$work/tpl"
echo "# newer" >> template/tests/test_structure.py
echo "      - run: echo newer" >> template/.github/workflows/ci.yml
g commit -qam two && g tag v1.1.0
cd "$work/new" && uvx copier update -q --defaults
grep -q "# newer" tests/test_structure.py || fail "structure check not updated"
grep -q "echo newer" .github/workflows/ci.yml || fail "CI not updated"
grep -q "timeout-minutes: 30" .github/workflows/ci.yml || fail "local CI edit lost"
grep -q "my text" README.md || fail "README edit lost"
echo "all template checks passed"
