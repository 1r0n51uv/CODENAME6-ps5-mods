# Da fare

**Dal 2027-01-01 l'obiettivo è una polo.** Dove sotto si parla di giacca e pantaloni, restano validi il metodo e il formato delle schede, non i nomi dei capi: quelli della polo li dà la sonda 0.3.0. Poi va trovata la sua texture e la grafica va disposta di nuovo.

In ordine: ogni passo dipende da quello prima. I dati tecnici sono in [`docs/ps5.md`](../docs/ps5.md), sezione "Vestiti e texture".

## 1. Far girare la sonda (serve la console)

- [ ] `tools/package.sh napoli-vesuvio`, poi copiare `NapoliSonda/` in `/data/GTAVI-MODS/` a gioco chiuso. Chiedere prima a chi possiede la console.
- [ ] Aprire il gioco con VIModLoader, caricare la partita con Jason, aspettare la notifica "Napoli Sonda".
- [ ] `PS5_IP=... napoli-vesuvio/strumenti/rapporto.sh`. La cartella in cui il loader salva `rapporto.txt` non è accertata: le righe importanti sono anche in `VIModLoader.log`, con davanti `sonda:`.
- [ ] A gioco aperto: `PS5_IP=... napoli-vesuvio/strumenti/righe.py`.

**Riuscito se** il rapporto contiene `SCHEDA` per giacca `c7192c60` e pantaloni `f2038834`.
**Se non le trova:** la tabella forse non è ordinata per nome. Ripartire dai byte `ZONA` del rapporto.

**Dai giri della 0.1.0 e 0.2.0 (console, 2027-01-01, 01.003.001):** oggetto delle schede a `0xe87c1c8`; `+8` posti (35000), `+0xc` schede presenti (circa 22000, cambia durante il gioco), `+0x10` puntatore alle schede in fila da 0x58 byte, `+0x20` puntatore a una tabella con voci da 12 byte: nome, posto della scheda, contatore. Il significato del posto è **dedotto** dai byte. Il codice del gioco (`0x7c6a30`) non è leggibile dalla sonda.

## 2. Controllare le schede

- [ ] Confrontarle con quelle che si aspetta KRM sulla 01.002.001: giacca con madre `ea96a76d`; pantaloni con madre `555a7174` e strato `90627b3b`, senza stati.
- [ ] Se un campo è diverso, fermarsi e capire perché. Mai scrivere su una scheda che non è esattamente quella attesa.

## 3. Scegliere come mettere la grafica in memoria

ViceLua sa leggere la memoria (`vh.mem_read`) ma non scriverla: serve un plugin `.asi`, che dal loader ha `memWrite` e `pedWornEquip`. Da decidere:

- [ ] Come trovare la texture caricata a partire dal suo nome. Il loader lo fa per quelle dell'interfaccia (`host/ui/`): non si sa se vale per i vestiti.
- [ ] Se basta riscrivere i pixel o va cambiato anche il formato: le texture usate sono BC1 lineari (71) e KRM le porta a sRGB (72).
- [ ] Cosa succede quando il gioco scarica e ricarica la texture: probabilmente va riscritta ogni volta.

**Alternativa**, se la memoria non va: la sovrapposizione su disco di KRM (`libSceAmpr.sprx` modificato). Scartata per ora: quel file serve a tutti i giochi avviati con ShadowMountPlus, e c'è una [segnalazione di crash](https://github.com/drakmor/ShadowMountPlus/issues/277) con fakelib, GTA VI 01.003.001 e firmware 14.42.

## 4. Scrivere il plugin

- [ ] Prima versione: solo far indossare a Jason la giacca del gioco, senza grafica.
- [ ] Poi la grafica della giacca, poi i pantaloni.
- [ ] Solo per Jason; un tasto per mettere e togliere; nessuna scrittura se un controllo fallisce.
- [ ] Il plugin va compilato: le mod di questa repo finora no. Decidere compilatore e aggiornare `README.md`, `AGENTS.md` e `tools/`.

## 5. Provare e rifinire

- [ ] Backup del salvataggio, console offline.
- [ ] Guardare polsini, orlo, zip ed emblema: le posizioni vengono dalla mappa della texture e non sono mai state viste in gioco.
- [ ] Guardare se cambia anche qualche passante: le texture sono prese da capi poco usati.
- [ ] Cambio abito, ricarica della partita, riavvio del gioco.

## Da non fare

- Non installare KRM Streetwear V1 sulla 01.003.001: i suoi indirizzi sono della 01.002.001 e il gioco o la console possono bloccarsi.
- Non usare gli indirizzi stimati dallo spostamento fra le due versioni senza averli verificati: la sonda li usa solo per leggere.
- Non caricare qui texture originali, `eboot.bin`, log della console o indirizzi di rete: la repo è pubblica.
