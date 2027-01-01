#!/usr/bin/env bash
# tools/package.sh <mod>   prova la mod e crea dist/<Cartella>-<versione>.zip, da estrarre in /data/GTAVI-MODS
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd); cd "$root"
mod=${1:?uso: tools/package.sh <mod>}; mod=${mod%/}
tools/test.sh "$mod"
dir=$(basename "$(dirname "$(ls -d "$mod"/*/scripts)")")
version=$(sed -n 's/^version *= *//p' "$mod/$dir"/scripts/*/manifest.ini | tr -d '\r')
mkdir -p dist; rm -f "dist/$dir-$version.zip"
python3 -c 'import shutil,sys; shutil.make_archive(sys.argv[1], "zip", sys.argv[2], sys.argv[3])' "dist/$dir-$version" "$mod" "$dir"
echo "dist/$dir-$version.zip"
