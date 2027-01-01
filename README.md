# CODENAME6 – mod PS5

Mod per GTA VI su PS5, scritte in Lua e caricate da [VIModLoader](https://github.com/flashierpeak/VIModLoader) con ViceLua ([ViceHook](https://github.com/0x000NULL/vicehook)). Ogni mod ha la sua cartella.

| Mod | Cosa fa | Versione | Stato |
|---|---|---|---|
| [gps-hud](gps-hud/) | Il percorso della minimappa sulla strada: frecce in piedi o linea, con menu in gioco | 0.5.0 | 0.3.0 provata su console; 0.4.0 e 0.5.0 da confermare |
| [napoli-vesuvio](napoli-vesuvio/) | Tuta azzurra "Napoli" per Jason. Per ora solo grafica e sonda: [cosa manca](napoli-vesuvio/DA-FARE.md) | 0.1.0 | non giocabile; solo test simulati |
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

## Cosa c'è

| Percorso | Contenuto |
|---|---|
| `<mod>/` | la mod: cartella da copiare sulla console, `test.lua`, `README.md`, `CHANGELOG.md` |
| `tools/versions.env` | tutte le versioni e i commit usati |
| `tools/native.py` | cerca una funzione del gioco e dice se c'è su PS5 |
| `tools/testkit.lua`, `tools/preview.py` | base dei test e immagini di ciò che la mod disegna |
| `docs/ps5.md` | cosa sappiamo della piattaforma, e quanto ne siamo sicuri |
| `AGENTS.md` | regole per chi (persona o agente) aggiunge o cambia una mod |
