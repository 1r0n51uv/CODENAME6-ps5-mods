#!/usr/bin/env bash
# tools/test.sh [mod ...]   senza nomi: tutte. I disegni finiscono in build/<mod>/ (vedi tools/preview.py).
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd); cd "$root"
[ -x .deps/lua54 ] || { echo "Prima lancia tools/setup.sh"; exit 1; }
[ $# -gt 0 ] || set -- $(for t in */test.lua; do dirname "$t"; done)
bad=0
for mod; do
  echo "== $mod"
  main=$(ls "$mod"/*/scripts/*/main.lua); out="$root/build/$mod"; mkdir -p "$out"
  ROOT="$root" OUT="$out" .deps/lua54 "$mod/test.lua" "$root/$(dirname "$main")" || bad=1
done
exit $bad
