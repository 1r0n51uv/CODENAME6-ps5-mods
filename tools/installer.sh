#!/usr/bin/env bash
# tools/installer.sh <mod>   prova la mod e crea dist/<Cartella>-<versione>-r<INSTALLER_REV>.elf, per Payload Manager.
# Serve anche cio' che chiede tools/sdk.sh
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd); cd "$root"
source tools/versions.env
mod=${1:?uso: tools/installer.sh <mod>}; mod=${mod%/}
tools/test.sh "$mod"
sdk=$(tools/sdk.sh)
dir=$(dirname "$(ls -d "$mod"/*/scripts)")
manifest=$(ls "$dir"/scripts/*/manifest.ini)
version=$(sed -n 's/^version *= *//p' "$manifest" | tr -d '\r')
build="build/$mod/installer"; mkdir -p "$build" dist
python3 tools/mod_header.py "$dir" "$manifest" "$build/mod.h"
elf="dist/$(basename "$dir")-$version-r$INSTALLER_REV.elf"
PS5_PAYLOAD_SDK="$sdk" "$sdk/bin/prospero-clang" -O2 -Wall -Wextra -Werror -I "$build" -o "$elf" installer/main.c
echo "$elf"
