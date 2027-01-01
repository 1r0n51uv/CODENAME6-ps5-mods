# Cosa sappiamo di PS5 + VIModLoader + ViceLua

Ultimo aggiornamento: 1 gennaio 2027. Console di prova: firmware 14.42, gioco 01.003.001, VIModLoader 0.36.1.

**Console** = visto sulla console di prova. **Codice** = letto nei sorgenti fissati in `tools/versions.env`, mai verificato da noi sulla console.

## Percorso GPS

| Cosa | Fonte |
|---|---|
| `0x5A9D873E78161EBA (slot) -> int`: quanti punti ha il percorso | Console (gps-hud 0.1.1) |
| `0xD60E129B40A3CD50 (slot, int* indice, Vector3* punto) -> BOOL`: un punto, indice da 0. L'indice passa per puntatore | Console (gps-hud 0.1.1) |
| Gli slot sono 8. Il numero non viene controllato dal gioco | Codice |
| Lo slot 0 è il segnaposto del giocatore, gli altri le missioni | Codice |
| Il gioco toglie i punti già superati: conta dalla destinazione, che resta ferma | Codice |
| Le indicazioni "tieni la destra/sinistra" stanno solo in memoria: su PS5 l'indirizzo non è noto | Codice |

## Disegnare

- `vh.draw.*` disegna **sopra** l'immagine: niente viene coperto da auto e palazzi. Console.
- Per nascondere ciò che è coperto: `vh.raycast` dalla telecamera al punto. Il loader lo offre. Codice; su console non confermato in modo esplicito.
- `camera.lua` di gps-hud porta un punto del mondo sullo schermo. Le frecce cadono al posto giusto sulla strada. Console.
- Le frecce delle gare (`_CREATE_MARKER`, `0x3EE3A8EDB00C611A`) vogliono una struttura con un puntatore. Mai provate su PS5: gps-hud le ha avute nella 0.3.0, spente, e le ha tolte nella 0.4.0.
- Il colore del percorso si chiede con `HUD::_GET_COLOR_FROM_NAME`: `COLOR_PERSONAL` segnaposto, `COLOR_PINK` missioni. Codice.

## Controller

`F7` e simili arrivano da touchpad tenuto premuto + un tasto. Touchpad + ✕ = F7 è visto su console, il resto viene dal README del loader.

| Tasto | Touchpad + | Tasto | Touchpad + | Tasto | Touchpad + |
|---|---|---|---|---|---|
| F1 | su | F6 | ○ | F11 | L2 |
| F2 | destra | F7 | ✕ | F12 | R2 |
| F3 | giù | F8 | □ | Insert | L3 |
| F4 | sinistra | F9 | L1 | Home | R3 |
| F5 | △ | F10 | R1 | H | Options |

- `vh.pad()` legge il controller con i nomi Xbox: `a` è ✕, `b` è ○.
- `vh.block_pad(...)` toglie i tasti al gioco, ma **non le levette**: il loader le lascia passare. Codice.
- `vh.page` e `vh.settings` non danno errore, ma il loader registra le pagine senza disegnarle (`port/pe/vicehook_menu.cpp`): a mostrarle su PC è ViceMenu. Serve un menu proprio, vedi `gps-hud/GpsHudPS5/scripts/gpshud/menu.lua`. Codice.

## Vestiti e texture

Per `napoli-vesuvio`. **KRM** = letto nei sorgenti di [KRM Streetwear V1](https://github.com/Kr1mX06/krm-streetwear), che vale per la 01.002.001.

| Cosa | Fonte |
|---|---|
| Le texture dei vestiti stanno in `app0/data/ttdb/peds/ttdb_peds_0_3.ttpf` ... `3_3.ttpf`, leggibili via FTP sotto `/mnt/sandbox/<titolo>_000/` a gioco aperto | Console |
| `ttdb_peds_0_3` (2787090432 byte) e `2_3` (2717089792) hanno la stessa dimensione attesa da KRM. Le 6 righe d'archivio controllate coincidono. Il resto del contenuto non è confrontato | Console |
| `.ttpf`: `ETPF`, a +8 il numero di texture, da +16 righe di 16 byte. Nella riga: lati nella prima parola, formato nella seconda (bit 3-9; 71 = BC1, 72 = BC1 sRGB), pagina da 4096 byte nella terza (bit 0-20) | Codice, console (formato) |
| Giacca: 2048×2048 BC1 a `0x5d37a000` di `0_3`, 2883584 byte. Pantaloni: 1024×1024 BC1 a `0x3c93a000`, 786432 byte | KRM |
| Livelli dal più piccolo al più grande. Giacca a blocchi da 64 KB: 4 px a `0x500`, 8 `0x600`, 16 `0x800`, 32 `0x1000`, 64 `0x2000`, 128 `0x4000`, 256 `0x8000`, 512 `0x10000`, 1024 `0x30000`, 2048 `0xb0000`. Pantaloni a blocchi da 4 KB: 4 px a `0x300`, 8 `0x400`, 16 `0x500`, 32 `0x600`, 64 `0x800`, 128 `0x1000`, 256 `0x3000`, 512 `0xb000`, 1024 `0x2b000` | Ricavato dai dati di KRM |
| Ordine nel blocco (elementi da 8 byte, dal bit più basso): `xyyxxyxyxyxyx`; nei blocchi da 4 KB i primi 9 | Ricavato dai dati di KRM |
| Scheda di un capo, 0x58 byte: nome +0, madre +4, posti +8, numero di stati +0xc, puntatore agli stati +0x10, categoria +0x18, palette +0x1c, strato +0x24. Stato, 0xb8 byte: nome +0, immagine +0x10, rilievo +0x18, materiale +0x20 | KRM |
| Giacca `c7192c60`, stato chiuso `668eb5c3`, madre `ea96a76d`; pantaloni `f2038834`. Palette `fcef23e3` = senza tinta | KRM |
| Nomi delle immagini ridipinte: giacca `8fa8e2faab6f1938`, pantaloni `5b728d013b8d84e8` | KRM |
| L'oggetto che contiene le schede era a `0xe95fb08`. Nella 01.003.001 dovrebbe essere a `0xe87c1d8` o `0xe87c208`: **stima** dai dati vicini che il loader conosce in entrambe le versioni | Dedotto |
| Il loader offre ai plugin `pedWorn`, `pedWornKeys`, `pedWornEquip`, `pedWornRemove`, `memRead`, `memWrite`; non offre `textureReplace` né `textureSwapAdd`. ViceLua ha `vh.mem_read`, non la scrittura | Codice |
| `vh.mem_read` su un indirizzo non leggibile dà `nil`, senza chiudere il gioco | Codice |

## Trappole

- **ViceLua prima della 0.31** non allinea i buffer a 16 byte: alcune funzioni con un `Vector3*` falliscono. Si riconosce perché a `vh.buffer` manca `set_entity`.
- **`vh.version()`** dà la versione che dichiara il loader, non quella di ViceLua.
- **Pausa:** `0x720E1FEEB8C2F549` dà dei flag e il loader guarda solo il byte basso. ViceLua lo legge come vero/falso su 32 bit, quindi può dire "pausa" per sbaglio: gps-hud lo ignora se l'auto si muove.
- **File salvati:** il loader conserva i file scritti dalle mod (`guardado:` nel log). Dopo aver cambiato a mano un `.ini` può vincere ancora quello vecchio: nella pagina del loader, Delete → **Reset**. Su Homestead il Reset cancella le case.
- **"There is nothing here VIModLoader can use":** nella cartella non c'è nessun file che il loader sappia caricare.
- **Mod PC che non vanno:** quelle legate a DirectX 12 o DXGI, quelle che controllano il codice della build PC, quelle che leggono indirizzi fissi non tradotti dal loader.

## Leggere `VIModLoader.log`

È in `/data/GTAVI-MODS/` ed è in spagnolo.

| Riga | Significato |
|---|---|
| `consola: firmware ...`, `version del juego` | versioni di console, loader e gioco |
| `mods: N (...)` | le mod `.asi`/`.dll` trovate. Per le nostre deve esserci `ViceLua.asi` |
| `las ultimas 3 veces el juego no llego a durar` | il gioco si è chiuso presto nelle ultime partite |
| `sin juego` dopo una serie di `no la encuentro` | il gioco si è chiuso mentre il loader lavorava: gli errori appena prima sono una conseguenza |

Il 31 dicembre 2026 il gioco si è chiuso mentre veniva caricata Homestead 0.5.7, prima che partisse qualsiasi mod. La causa non è accertata.
