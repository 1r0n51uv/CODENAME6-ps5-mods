# Da fare

I dati tecnici sono in [`docs/ps5.md`](../docs/ps5.md), sezione "Vestiti e texture".

## 1. Provare il plugin 0.1.0 (serve la console)

- [ ] Backup del salvataggio, console offline, gioco chiuso. Chiedere prima a chi possiede la console.
- [ ] `plugin/compila.sh`, poi copiare `PoloNapoli.asi` in `/data/GTAVI-MODS/`, accanto a `ViceLua.asi`.
- [ ] Partita con Jason, polo `9f2b55c2` addosso, touchpad + triangolo. Il giro in memoria può durare diversi secondi.
- [ ] Nel log le righe `Polo Napoli:` dicono ogni passo.

## 2. Cosa non sappiamo finché non si prova

- Se la polo accetta un'immagine 2048×2048 al posto della sua, che è 512×512.
- Se i pixel stanno in memoria scrivibile dal plugin, nello stesso ordine del file.
- Se il gioco, prima di disegnare, copia i vestiti in un'altra texture: in quel caso ridipingere non basta.
- Se NAPOLI si legge dritto o specchiato (`SPECCHIO` in `grafica/crea_polo.py`).
- Se qualche passante indossa la stessa polo o la giacca di cui usiamo l'immagine: la vedrebbe cambiare anche lui.

## 3. Prima di pubblicarla

- [ ] Cambio abito, ricarica della partita, riavvio del gioco.
- [ ] Gli strumenti pubblicano ogni cartella con un `test.lua`: su `main` così com'è uscirebbe la sonda. Va esclusa, e `tools/` deve saper impacchettare un `.asi`.

## Da non fare

- Non installare KRM Streetwear V1 sulla 01.003.001: i suoi indirizzi sono della 01.002.001 e il gioco o la console possono bloccarsi.
- Non caricare qui texture originali, `eboot.bin`, log della console o indirizzi di rete: la repo è pubblica.
