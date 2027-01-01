# CODENAME6 – mod PS5

Mod per GTA VI su PS5, scritte in Lua e caricate da [VIModLoader](https://github.com/flashierpeak/VIModLoader) con ViceLua ([ViceHook](https://github.com/0x000NULL/vicehook)). Ogni mod ha la sua cartella.

| Mod | Cosa fa | Versione | Stato |
|---|---|---|---|
| [gps-hud](gps-hud/) | Il percorso della minimappa sulla strada: frecce a lato, da regolare con un menu in gioco | 0.7.0 | 0.6.0 provata su console; 0.7.0 da confermare |
| [napoli-vesuvio](napoli-vesuvio/) | Polo azzurra per Jason, con il Vesuvio sul petto e NAPOLI sulla schiena | plugin 0.1.2 | 0.1.1 provata su console; non ancora nella sorgente |
| [_modello](_modello/) | Punto di partenza per una mod nuova | 0.1.0 | solo test simulati |

Solo per giocatore singolo, su una console con jailbreak e con la propria copia del gioco. **Mai online.** Fai un backup dei salvataggi prima di provare: il gioco può chiudersi.

## Iniziare

Servono Linux o macOS (provato solo su Linux), `bash`, `git`, un compilatore C e Python 3. Le mod non si compilano.

```sh
tools/setup.sh             # scarica i riferimenti ai commit fissati e compila Lua 5.4 in .deps/
tools/test.sh              # prova tutte le mod su un gioco simulato
tools/package.sh gps-hud   # prova e crea dist/GpsHudPS5-<versione>.zip
```

Estrai lo zip e copia la cartella in `/data/GTAVI-MODS/`, insieme a `ViceLua.asi` (0.31 o successiva), che si scarica dalle release di ViceHook.

### Da Payload Manager, senza copiare file

In [Payload Manager](https://github.com/itsPLK/ps5-payload-manager): **Settings → Manage Sources → Add Source**, e incolla:

```
https://github.com/1r0n51uv/CODENAME6-ps5-mods/releases/download/payload-manager/payloads.json
```

Ogni mod appare come un ELF. A gioco chiuso, installalo e lancialo una volta: copia la mod in `/data/GTAVI-MODS/` e mostra una notifica. Quando esce una versione nuova, Payload Manager la segnala: aggiorna e rilancia. `ViceLua.asi` e VIModLoader si installano a parte.

Se avevi modificato `config.lua`, la tua copia resta accanto come `config.lua.bak`. Una mod spenta da VIModLoader resta spenta.

L'installatore delle mod è provato solo su computer: su console da confermare.

Nella stessa sorgente ci sono anche [payload di altri autori](payloads/): PS5 Exporter, PS5 Home Assistant, Prospero Gallery e WFM 7zip Helper. Ogni cartella spiega come si configura.

## Cosa c'è

| Percorso | Contenuto |
|---|---|
| `<mod>/` | la mod: cartella da copiare sulla console, `test.lua`, `README.md`, `CHANGELOG.md` |
| `tools/versions.env` | tutte le versioni e i commit usati |
| `tools/native.py` | cerca una funzione del gioco e dice se c'è su PS5 |
| `tools/testkit.lua`, `tools/preview.py` | base dei test e immagini di ciò che la mod disegna |
| `installer/`, `tools/installer.sh` | l'ELF che installa una mod, per Payload Manager (`tools/test_installer.sh` lo prova) |
| `payloads/`, `tools/payload.sh` | i payload di altri autori: da dove vengono, come si configurano, come si ricompilano |
| `tools/publish.sh`, `tools/catalog.py` | pubblicano gli ELF e `payloads.json`; li lancia GitHub Actions a ogni modifica di `main` |
| `docs/ps5.md` | cosa sappiamo della piattaforma, e quanto ne siamo sicuri |
| `AGENTS.md` | regole per chi (persona o agente) aggiunge o cambia una mod |
