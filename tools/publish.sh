#!/usr/bin/env bash
# tools/publish.sh <owner/repo>   lo lancia GitHub Actions: pubblica gli ELF nuovi e poi payloads.json.
# Un ELF gia' pubblicato non si tocca: per far arrivare una modifica si alza la versione della mod.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd); cd "$root"
repo=${1:?uso: tools/publish.sh <owner/repo>}; tag=payload-manager
gh release view "$tag" -R "$repo" >/dev/null 2>&1 || gh release create "$tag" -R "$repo" --latest=false \
  --title "Sorgente per Payload Manager" --notes "ELF e \`payloads.json\`, aggiornati da soli. Come si usa: README."
published=$(gh release view "$tag" -R "$repo" --json assets --jq '.assets[].name')
publish() {  # comando che crea l'ELF e ne scrive il percorso sull'ultima riga
  local log elf name
  log=$("$@"); elf=$(tail -1 <<<"$log"); name=$(basename "$elf")
  if grep -qxF "$name" <<<"$published"; then
    gh release download "$tag" -R "$repo" -p "$name" -O "$elf" --clobber; echo "$name: gia' pubblicato"
  else
    gh release upload "$tag" -R "$repo" "$elf"; echo "$name: pubblicato"
  fi
}
for mod in [!_]*/test.lua; do [ -e "$(dirname "$mod")/BOZZA" ] || publish tools/installer.sh "$(dirname "$mod")"; done
for ini in payloads/*/payload.ini; do publish tools/payload.sh "$(basename "$(dirname "$ini")")"; done
tools/catalog.py "$repo" "$tag"
gh release upload "$tag" -R "$repo" dist/icons.json dist/payloads.json --clobber
