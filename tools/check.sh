#!/usr/bin/env bash
# Everything that must pass before work is done: import, GUT tests, shell tests, lint, format.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"

# The shell tests and the lint run beside the GUT tests.
out="$(mktemp -d)"
trap 'rm -rf "$out"' EXIT
{ gdlint src tests && gdformat --check src tests; } > "$out/lint" 2>&1 &
lint_job=$!
for t in tests/tools/test_*.sh; do
  echo "-- $t"
  bash "$t" || exit 1
done > "$out/shell" 2>&1 &
shell_job=$!

echo "== import and GUT"
tools/gut.sh

finish() { # <name> <job>
  local status=0
  echo "== $1"
  wait "$2" || status=$?
  cat "$out/$1"
  return "$status"
}
finish shell "$shell_job"
finish lint "$lint_job"
echo "== all checks passed"
