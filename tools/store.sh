#!/usr/bin/env bash
# Renders the Play store graphics and screenshots into build/store, then checks them.
# Opens a window for a few seconds per language (text needs a renderer).
#   tools/store.sh
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
out="$root/build/store"
# Godot must never import or export build outputs.
mkdir -p "$root/build" && touch "$root/build/.gdignore"
rm -rf "${out:?}"
node "$root/tools/art/brand.mjs" > /dev/null
# Side by side: each one has its own window and its own files.
"$GODOT" --path "$root" -s tools/art/render_store.gd -- "$out" &
jobs=$!
for pair in es:es-419 en:en-US; do
  "$GODOT" --path "$root" -s tools/shots/screenshots.gd -- "$out/screenshots/${pair#*:}" "${pair%%:*}" &
  jobs="$jobs $!"
done
for job in $jobs; do wait "$job"; done
bash "$root/tests/release/test_store_assets.sh" "$out"
