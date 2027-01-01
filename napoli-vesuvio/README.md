# Napoli Vesuvio

Polo per Jason: azzurra, con emblema del Vesuvio sul petto e "NAPOLI" sulla schiena.

**Stato: funziona su console** (dalla 0.1.0 alla 0.1.3, 01.003.001, 2027-01-01), ma l'immagine tarda ad arrivare. La 0.1.4 è da provare. La grafica compare su una polo che Jason ha già, "Polo" `9f2b55c2`. Parte da sola con il gioco; touchpad + triangolo la spegne e la riaccende.

![Polo](grafica/anteprima_polo.png)

La mappa: maniche in alto, colletto al centro, davanti a sinistra, dietro a destra. Cosa resta da vedere in gioco è in [DA-FARE.md](DA-FARE.md).

## Usare un disegno proprio

1. Partire da `modello.png` e tenere le zone dove sono (`guida.png`). PNG quadrato, 2048×2048.
2. `python3 napoli-vesuvio/grafica/crea_polo.py disegno.png` crea `build/napoli-vesuvio/polo.bin`.
3. A gioco chiuso copiarlo in `/data/GTAVI-MODS/PoloNapoli/polo.bin`. `PoloNapoli.asi` resta fuori, in `/data/GTAVI-MODS/`; dalla 0.1.3 anche `polo.bin` può stare lì.

## Scelte già fatte

- **Emblema e scritta inventati.** Niente stemma del club, sponsor o marchi reali.
- **Polo, non tuta** (2027-01-01). La tuta era un ripiego, perché la mod di partenza non ha polo. Si parte da una polo del gioco, trovata con la sonda.
- **Nessun file del gioco modificato** e nessun `libSceAmpr.sprx` sostituito: si passa da VIModLoader.

## File

| Percorso | Cosa fa | Stato |
|---|---|---|
| `plugin/` | `PoloNapoli.asi`: `compila.sh` lo crea in `dist/PoloNapoli/`, `prova.sh` ne prova la logica su Linux | 0.1.3 provata su console, 0.1.4 no |
| `grafica/crea_polo.py` | crea `polo.bin`, la grafica della polo nel formato della PS5 | provato su PC |
| `grafica/modello.py` | crea il modello da disegnare e la guida con le zone | provato su PC |
| `NapoliSonda/` | mod Lua in sola lettura: legge la scheda della polo che Jason indossa | provata su console (0.3.0) |
| `grafica/crea_texture.py` | crea `giacca.bin` e `pantaloni.bin` nel formato della PS5, in `build/napoli-vesuvio/` | provato su PC |
| `grafica/grafica.py` | ridisegna `emblema.png` e `scritta.png` | provato su PC |
| `grafica/ps5tex.py` | legge e scrive le texture BC1 della PS5 | provato su PC |
| `strumenti/rapporto.sh` | scarica dalla console log e rapporto della sonda | mai provato |
| `strumenti/righe.py` | trova le righe d'archivio delle due texture | mai provato |
| `LICENZE.txt` | licenza della mod da cui si parte | |

```sh
tools/test.sh napoli-vesuvio
napoli-vesuvio/plugin/prova.sh && napoli-vesuvio/plugin/compila.sh   # clang-18 e lld-18
python3 -m pip install pillow numpy && python3 napoli-vesuvio/grafica/crea_texture.py
```

Gli strumenti per la console vogliono `PS5_IP=<indirizzo>` e leggono soltanto.
