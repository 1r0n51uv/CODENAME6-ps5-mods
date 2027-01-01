#!/usr/bin/env bash
# tools/installer.sh <mod>   prova la mod e crea dist/<Cartella>-<versione>.elf, l'installatore per Payload Manager.
# Serve anche clang 18 e lld 18. La prima volta scarica il PS5 Payload SDK in .deps/
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd); cd "$root"
source tools/versions.env
mod=${1:?uso: tools/installer.sh <mod>}; mod=${mod%/}
tools/test.sh "$mod"
sdk="$root/.deps/ps5-sdk-$PS5SDK_VERSION"
if [ ! -d "$sdk" ]; then
  tmp="$root/.deps/sdk-tmp"; mkdir -p "$tmp"
  curl -fsSL -o "$tmp/sdk.zip" "$PS5SDK_REPO/releases/download/$PS5SDK_VERSION/ps5-payload-sdk.zip"
  echo "$PS5SDK_SHA256  $tmp/sdk.zip" | sha256sum -c --quiet
  unzip -qo "$tmp/sdk.zip" -d "$tmp"; mv "$tmp/ps5-payload-sdk" "$sdk"
fi
dir=$(dirname "$(ls -d "$mod"/*/scripts)")
manifest=$(ls "$dir"/scripts/*/manifest.ini)
version=$(sed -n 's/^version *= *//p' "$manifest" | tr -d '\r')
build="build/$mod/installer"; mkdir -p "$build" dist
python3 tools/mod_header.py "$dir" "$manifest" "$build/mod.h"
elf="dist/$(basename "$dir")-$version.elf"
PS5_PAYLOAD_SDK="$sdk" "$sdk/bin/prospero-clang" -O2 -Wall -Wextra -Werror -I "$build" -o "$elf" installer/main.c
echo "$elf"
