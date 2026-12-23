#!/usr/bin/env bash
# src/weavings/weavings.json is made from the pictures in tools/weavings: it must match them.
set -uo pipefail
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
if "$GODOT" --headless --path . -s tools/weavings/build_weavings.gd -- --check > /dev/null 2>&1; then
  echo "ok   test_the_weavings_match_their_pictures"
else
  echo "FAIL test_the_weavings_match_their_pictures: run tools/weavings/build_weavings.gd" >&2
  exit 1
fi
