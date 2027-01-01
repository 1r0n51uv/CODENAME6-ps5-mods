# Napoli Vesuvio

Tuta per Jason: giacca azzurra con emblema del Vesuvio e "NAPOLI" sulla schiena, pantaloni blu con riga azzurra.

**Stato: non ancora giocabile.** La grafica è pronta; manca il plugin che la mette addosso a Jason. Qui dentro c'è la sonda in sola lettura che serve per scriverlo. Il lavoro rimasto è in [DA-FARE.md](DA-FARE.md).

![Giacca](grafica/anteprima_giacca.png)

La mappa: maniche in alto, colletto al centro, davanti a sinistra, dietro a destra.

## Scelte già fatte

- **Emblema e scritta inventati.** Niente stemma del club, sponsor o marchi reali.
- **Tuta, non polo.** All'inizio l'idea era una polo, ma la base disponibile ha il modello di una giacca con zip a maniche lunghe.
- **Nessun file del gioco modificato** e nessun `libSceAmpr.sprx` sostituito: si passa da VIModLoader.

## File

| Percorso | Cosa fa | Stato |
|---|---|---|
| `NapoliSonda/` | mod Lua in sola lettura: cerca in memoria le schede di giacca e pantaloni | solo test simulati |
| `grafica/crea_texture.py` | crea `giacca.bin` e `pantaloni.bin` nel formato della PS5, in `build/napoli-vesuvio/` | provato su PC |
| `grafica/grafica.py` | ridisegna `emblema.png` e `scritta.png` | provato su PC |
| `grafica/ps5tex.py` | legge e scrive le texture BC1 della PS5 | provato su PC |
| `strumenti/rapporto.sh` | scarica dalla console log e rapporto della sonda | mai provato |
| `strumenti/righe.py` | trova le righe d'archivio delle due texture | mai provato |
| `LICENZE.txt` | licenza della mod da cui si parte | |

```sh
tools/test.sh napoli-vesuvio
python3 -m pip install pillow numpy && python3 napoli-vesuvio/grafica/crea_texture.py
```

Gli strumenti per la console vogliono `PS5_IP=<indirizzo>` e leggono soltanto.
