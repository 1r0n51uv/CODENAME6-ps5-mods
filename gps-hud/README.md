# GPS HUD PS5

![Logo](GpsHudPS5/scripts/gpshud/logo.png)

Porta sulla strada il percorso della minimappa, per segnaposto e missioni. Ispirata a [GPS HUD](https://github.com/garuspl/gta6-gps-hud) di garuspl (MIT), riscritta in Lua perché l'originale legge indirizzi di memoria della versione PC.

Le frecce stanno sul lato destro, puntano in alto se si va dritto e si girano prima delle svolte. Dal menu si cambiano dimensione, posizione, colore e orientamento:

- **Ruota:** nel piano della freccia, come la lancetta di un orologio.
- **Gira verso la strada:** come una porta.
- **Inclina in avanti:** a 90° è sdraiata con la punta in avanti, a 180° è capovolta.

## Comandi

| Tasti | Azione |
|---|---|
| touchpad + ✕ | apre e chiude il menu |
| freccette | scelgono e cambiano una voce, ○ chiude |
| touchpad + □ | accende e spegne le frecce |

Le modifiche dal menu si salvano da sole. `config.lua` contiene i valori di partenza.

## Installazione

```
/data/GTAVI-MODS/GpsHudPS5/mods/scripts/gpshud/main.lua
```

Nella repo la cartella è `scripts/`: `tools/package.sh` e l'installatore la mettono in `mods/scripts/`.

Serve anche `ViceLua.asi` 0.31 o successiva.

## Com'è fatta

| File | Compito |
|---|---|
| `main.lua` | ciclo per fotogramma, punti sulla strada, disegno, tasti |
| `gps.lua` | legge il percorso dal gioco |
| `route.lua` | geometria del percorso, senza chiamate al gioco |
| `camera.lua` | dal mondo allo schermo |
| `settings.lua`, `menu.lua` | valori, salvataggio, menu |

## Limiti noti

- Mancano i cartelli "tieni la destra/sinistra" (vedi `docs/ps5.md`).
- Da confermare su console: avviso all'avvio, logo, salvataggio, tasti tolti al gioco.
