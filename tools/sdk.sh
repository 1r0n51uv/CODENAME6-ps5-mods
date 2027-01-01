#!/usr/bin/env bash
# tools/sdk.sh   compila il PS5 Payload SDK in .deps/, se manca, e ne scrive il percorso. Servono clang 18, lld 18 e make.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd); source "$root/tools/versions.env"
sdk="$root/.deps/ps5-sdk-${PS5SDK_COMMIT:0:12}"; src="$root/.deps/ps5-sdk-src"
if [ ! -e "$sdk/.pronto" ]; then
  { [ -d "$src/.git" ] || git init -q "$src"
    git -C "$src" fetch -q --depth 1 "$PS5SDK_REPO" "$PS5SDK_COMMIT"
    git -C "$src" checkout -q --detach FETCH_HEAD
    make -C "$src" -j"$(nproc)" DESTDIR="$sdk" install
    touch "$sdk/.pronto"; } > "$root/.deps/ps5-sdk.log" 2>&1 || { tail -20 "$root/.deps/ps5-sdk.log" >&2; exit 1; }
fi
echo "$sdk"
