#!/usr/bin/env bash
# PS5_IP=<indirizzo> strumenti/rapporto.sh   cerca sulla console il rapporto della sonda e mostra il log del loader (solo lettura)
set -euo pipefail
b="ftp://${PS5_IP:?manca PS5_IP}:${PS5_FTP:-2121}/data/GTAVI-MODS"; out=$(cd "$(dirname "$0")/../.." && pwd)/build/napoli-vesuvio; mkdir -p "$out"
curl -s -m 20 "$b/VIModLoader.log" -o "$out/VIModLoader.log"; grep -iE "napoli|rapporto" "$out/VIModLoader.log" || echo "nessuna riga della sonda nel log"
for p in NapoliSonda/scripts/napolisonda NapoliSonda/scripts/.data/napolisonda scripts/.data/napolisonda; do
  if curl -s -f -m 20 "$b/$p/rapporto.txt" -o "$out/rapporto.txt"; then echo "$out/rapporto.txt"; exit 0; fi
done
echo "rapporto.txt non trovato nei posti provati: cercalo nelle righe 'guardado:' del log"; exit 1
