#!/usr/bin/env bash
# tools/payload.sh <nome>   compila payloads/<nome> dal codice dell'autore in dist/ e controlla lo SHA-256.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd); cd "$root"
name=${1:?uso: tools/payload.sh <nome>}; ini="payloads/$name/payload.ini"
get() { sed -n "s/^$1 *= *//p" "$ini"; }
[ -n "$(get commit)" ] || { echo "$name: si scarica dall'autore, niente da compilare"; exit 0; }
PS5_PAYLOAD_SDK=$(tools/sdk.sh); export PS5_PAYLOAD_SDK
src=".deps/payload-$name-$(get commit)"
[ -d "$src/.git" ] || git init -q "$src"
git -C "$src" fetch -q --depth 1 "$(get repo)" "$(get commit)"
git -C "$src" checkout -q --detach FETCH_HEAD
mkdir -p dist build
make -C "$src" -j"$(nproc)" "$(get make)" > "build/$name.log" 2>&1 || { tail -20 "build/$name.log" >&2; exit 1; }
elf="dist/${name}_$(get version).elf"
cp "$src/$(get elf)" "$elf"
echo "$(get sha256)  $elf" | sha256sum -c --quiet || { echo "$name: ottenuto $(sha256sum "$elf")" >&2; exit 1; }
echo "$elf"
