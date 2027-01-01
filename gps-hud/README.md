# GPS HUD PS5

Porta sulla strada il percorso della minimappa, per segnaposto e missioni. Ispirata a [GPS HUD](https://github.com/garuspl/gta6-gps-hud) di garuspl (MIT), riscritta in Lua perché l'originale legge indirizzi di memoria della versione PC.

- **Frecce:** in piedi sul lato destro, puntano in alto se si va dritto e si girano prima delle svolte.
- **Linea:** continua, stesa sull'asfalto.

## Comandi

| Tasti | Azione |
|---|---|
| touchpad + ✕ | apre e chiude il menu |
| freccette | scelgono e cambiano una voce, ○ chiude |
| touchpad + □ | frecce → linea → spento |

Le modifiche dal menu si salvano da sole. `config.lua` contiene i valori di partenza.

## Installazione

```
/data/GTAVI-MODS/GpsHudPS5/scripts/gpshud/main.lua
```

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
- Da confermare su console: menu, salvataggio, modo linea, frecce in piedi, tasti tolti al gioco.
