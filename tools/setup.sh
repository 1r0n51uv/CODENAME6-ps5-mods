#!/usr/bin/env bash
# Prepara l'ambiente: scarica i sorgenti di riferimento ai commit fissati e compila Lua 5.4.
# Serve: bash, git, un compilatore C, python3. Si puo' rilanciare.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
source "$root/tools/versions.env"
mkdir -p "$root/.deps"; cd "$root/.deps"
get() {  # nome repo commit
  if [ "$(git -C "$1" rev-parse HEAD 2>/dev/null || true)" = "$3" ] && [ -d "$1/.git" ]; then echo "$1: gia' pronto"; return; fi
  [ -d "$1/.git" ] || git init -q "$1"
  git -C "$1" fetch -q --depth 1 "$2" "$3"
  git -C "$1" checkout -q --detach FETCH_HEAD
  echo "$1: $3"
}
get vimodloader "$VIMODLOADER_REPO" "$VIMODLOADER_COMMIT"
get vicehook "$VICEHOOK_REPO" "$VICEHOOK_COMMIT"
get romevi "$ROMEVI_REPO" "$ROMEVI_COMMIT"
get lua-src "$LUA_REPO" "$LUA_COMMIT"
"${CC:-cc}" -O2 -w -DLUA_USE_POSIX -o lua54 lua-src/onelua.c -lm
./lua54 -v
