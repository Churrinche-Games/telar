#!/usr/bin/env bash
# GUT test files side by side, four at a time: tools/gut.sh [file or folder ...] (default: tests).
# Fails like tools/check.sh does: on a failed test, a script error, or a file that didn't run.
set -euo pipefail
cd "$(dirname "$0")/.."
export GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"

if [ "${1:-}" = "--one" ]; then
  log="$(mktemp)"
  trap 'rm -f "$log"' EXIT
  status=0
  "$GODOT" --headless -s addons/gut/gut_cmdln.gd -gconfig= "-gtest=res://$2" -gexit > "$log" 2>&1 || status=$?
  if [ "$status" -ne 0 ] || grep -qE 'SCRIPT ERROR|Failed to load script|GUT ERROR|Nothing was run' "$log"; then
    echo "FAILED $2"
    grep -E -A4 'Failed|SCRIPT ERROR|GUT ERROR|Parse Error' "$log" | head -16
    exit 1
  fi
  echo "ok $2: $(grep -E '^Passing Tests' "$log" | tr -s ' ')"
  exit
fi

"$GODOT" --headless --import > /dev/null 2>&1 || { "$GODOT" --headless --import; exit 1; }
find "${@:-tests}" -name 'test_*.gd' | sort | xargs -P 4 -n 1 bash tools/gut.sh --one
