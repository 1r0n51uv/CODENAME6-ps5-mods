# Da fare

I dati tecnici sono in [`docs/ps5.md`](../docs/ps5.md), sezione "Vestiti e texture".

## 1. Provare il plugin 0.1.2 (serve la console)

- [ ] Gioco chiuso, sostituire `/data/GTAVI-MODS/PoloNapoli.asi`. Chiedere prima a chi possiede la console.
- [ ] Mettere la polo al primo tentativo, toglierla, rimetterla.
- [ ] Il gioco non deve rallentare durante la ricerca.
- [ ] Un `polo.bin` in `/data/GTAVI-MODS/PoloNapoli/`: leggerlo passa dal disco del loader, mai provato.
- [ ] Cambio abito, ricarica della partita, riavvio del gioco.
- [ ] Guardare se qualche passante indossa la stessa polo o la giacca di cui usiamo l'immagine: la vedrebbe cambiare anche lui.

## 2. Prima di pubblicarla

- [ ] `tools/` deve saper impacchettare un `.asi`: ora impacchetterebbe la sonda. Solo dopo si toglie il file `BOZZA`.

## Da non fare

- Non installare KRM Streetwear V1 sulla 01.003.001: i suoi indirizzi sono della 01.002.001 e il gioco o la console possono bloccarsi.
- Non caricare qui texture originali, `eboot.bin`, log della console o indirizzi di rete: la repo è pubblica.
