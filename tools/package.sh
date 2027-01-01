#!/usr/bin/env bash
# tools/package.sh <mod>   prova la mod e crea dist/<Cartella>-<versione>.zip, da estrarre in /data/GTAVI-MODS
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd); cd "$root"
mod=${1:?uso: tools/package.sh <mod>}; mod=${mod%/}
tools/test.sh "$mod"
dir=$(basename "$(dirname "$(ls -d "$mod"/*/scripts)")")
version=$(sed -n 's/^version *= *//p' "$mod/$dir"/scripts/*/manifest.ini | tr -d '\r')
mkdir -p dist; rm -f "dist/$dir-$version.zip"
python3 - "$mod/$dir" "dist/$dir-$version.zip" <<'P'   # scripts/ diventa mods/scripts/, come in tools/mod_header.py
import pathlib, sys, zipfile
folder = pathlib.Path(sys.argv[1])
with zipfile.ZipFile(sys.argv[2], "w", zipfile.ZIP_DEFLATED) as z:
    for p in sorted(folder.rglob("*")):
        inner = p.relative_to(folder)
        if p.is_file(): z.write(p, pathlib.Path(folder.name, *(["mods"] if inner.parts[0] == "scripts" else []), inner))
P
echo "dist/$dir-$version.zip"
