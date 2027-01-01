#!/usr/bin/env bash
# Prova installer/main.c su questo computer, con una cartella finta al posto di /data. Non dimostra che vada su PS5.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd); cd "$root"
t=$(mktemp -d)
src=$t/GpsHudPS5; cfg=mods/scripts/gpshud/config.lua; main=mods/scripts/gpshud/main.lua; repo=gps-hud/GpsHudPS5
mkdir -p "$src/mods"; cp -R "$repo/." "$src/"; mv "$src/scripts" "$src/mods/"   # come deve risultare sulla console
python3 tools/mod_header.py "$repo" "$repo/scripts/gpshud/manifest.ini" "$t/mod.h"
echo 'int sceKernelSendNotificationRequest(int d, void *n, unsigned long s, int b) { (void)d; (void)n; (void)s; (void)b; return 0; }' > "$t/fake.c"
build() { "${CC:-cc}" -Wall -Wextra -Werror -fsanitize=address,undefined -I "$t" -DDATA="\"$1\"" ${2:+"$2"} -o "$t/run" installer/main.c "$t/fake.c"; }

mkdir "$t/data"; build "$t/data"; on="$t/data/GTAVI-MODS/GpsHudPS5"; off="$t/data/GTAVI-MODS-apagados"
"$t/run" >/dev/null; diff -r "$src" "$on"; echo "ok: console vuota"
"$t/run" >/dev/null; diff -r "$src" "$on"; echo "ok: rilanciato, non cambia niente"
echo "-- mio" >> "$on/$cfg"; cp "$on/$cfg" "$t/mio"; echo vecchio > "$on/$main"
"$t/run" >/dev/null; cmp "$on/$cfg.bak" "$t/mio"; diff -r -x config.lua.bak "$src" "$on"; echo "ok: aggiorna e tiene config.lua.bak"
mkdir "$t/data3"; build "$t/data3"; v="$t/data3/GTAVI-MODS/GpsHudPS5"; mkdir -p "$v"; cp -R "$repo/." "$v/"; echo "-- mio" >> "$v/scripts/gpshud/config.lua"
cp "$v/scripts/gpshud/config.lua" "$t/mio"; "$t/run" >/dev/null; [ ! -e "$v/scripts" ]; cmp "$v/$cfg.bak" "$t/mio"; diff -r -x config.lua.bak "$src" "$v"; echo "ok: sposta la 0.5.0 da scripts/ a mods/scripts/"
build "$t/data"
mkdir "$off"; mv "$on" "$off/"; echo vecchio > "$off/GpsHudPS5/$main"
"$t/run" | grep -q spenta; diff -r -x config.lua.bak "$src" "$off/GpsHudPS5"; [ ! -e "$on" ]; echo "ok: una mod spenta resta spenta"
: > "$t/file"; build "$t/file"
if "$t/run" > "$t/out"; then echo "doveva fallire"; exit 1; fi
grep -q "non riuscita" "$t/out"; echo "ok: l'errore si vede"

mkdir -p "$t/wfm/licenze" "$t/data2"; echo elf > "$t/wfm/modulo.elf"; echo testo > "$t/wfm/licenze/a.txt"
python3 tools/mod_header.py "$t/wfm" payloads/wfm-7zip-helper/payload.ini "$t/mod.h"
build "$t/data2" '-DINSTALL_ROOT=""'; "$t/run" >/dev/null; diff -r "$t/wfm" "$t/data2/wfm"; echo "ok: cartella fissa, fuori da GTAVI-MODS"
