#!/usr/bin/env bash
# tools/payload.sh <nome>   crea in dist/ l'ELF di payloads/<nome> e controlla lo SHA-256 di cio' che viene dall'autore:
#   con make     compila il suo codice
#   con install  scarica il suo ELF e ci mette intorno un installatore che lo copia in /data<install>
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd); cd "$root"
name=${1:?uso: tools/payload.sh <nome>}; ini="payloads/$name/payload.ini"
get() { sed -n "s/^$1 *= *//p" "$ini"; }
mkdir -p dist build
elf="dist/${name}_$(get version).elf"
check() { echo "$(get sha256)  $1" | sha256sum -c --quiet || { echo "$name: ottenuto $(sha256sum "$1")" >&2; exit 1; }; }
if [ -n "$(get install)" ]; then
  source tools/versions.env
  elf="dist/${name}_$(get version)-r$INSTALLER_REV.elf"
  work="build/payload-$name"; files="$work/$(basename "$(get install)")"; mkdir -p "$files"
  cp -R "payloads/$name/file/." "$files/"
  curl -fsSL -o "$files/$(get elf)" "$(get url)"; check "$files/$(get elf)"
  python3 tools/mod_header.py "$files" "$ini" "$work/mod.h"
  sdk=$(tools/sdk.sh)
  PS5_PAYLOAD_SDK="$sdk" "$sdk/bin/prospero-clang" -O2 -Wall -Wextra -Werror -DINSTALL_ROOT="\"$(dirname "$(get install)" | sed 's,/$,,')\"" \
    -I "$work" -o "$elf" installer/main.c
  echo "$elf"; exit
fi
PS5_PAYLOAD_SDK=$(tools/sdk.sh); export PS5_PAYLOAD_SDK
src=".deps/payload-$name-$(get commit)"
[ -d "$src/.git" ] || git init -q "$src"
git -C "$src" fetch -q --depth 1 "$(get repo)" "$(get commit)"
git -C "$src" checkout -q --detach FETCH_HEAD
make -C "$src" -j"$(nproc)" "$(get make)" > "build/$name.log" 2>&1 || { tail -20 "build/$name.log" >&2; exit 1; }
cp "$src/$(get elf)" "$elf"; check "$elf"
echo "$elf"
