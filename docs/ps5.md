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

## Installare da Payload Manager

- Accetta solo `.elf` e `.bin`, quindi ogni mod viaggia dentro un piccolo ELF (`installer/main.c`) che ne copia i file. Codice (Payload Manager `79252753`).
- Gli ELF si compilano con PS5 Payload SDK `ca939c8`. Con la v0.50 l'avvio fallisce su 14.42, firmware che quella versione non conosce (`crt/kernel.c`): il primo installatore di GPS HUD 0.5.0 era così, sostituito da `-r2`. Codice; `-r2` mai lanciato su console.
- PS5 Exporter, PS5 Home Assistant e Prospero Gallery sono il codice degli autori, senza modifiche: ricompilati da zero, hanno lo stesso SHA-256 degli ELF presi dalla console il 1 gennaio 2027.
- VIModLoader tiene le mod spente in `/data/GTAVI-MODS-apagados`: l'installatore aggiorna la mod dove la trova. Codice.

## Vestiti e texture

Gioco 01.003.001. Letto sulla console con NapoliSonda 0.3.0, salvo dove è scritto "dedotto".

- **Oggetto delle schede** a `0xe87c1c8` (vale solo per questa versione): `+8` posti (35000), `+0xc` schede presenti, `+0x10` puntatore alle schede in fila, `+0x20` puntatore alla tabella dei nomi, voci da 12 byte: nome, posto, contatore.
- **Scheda** (0x58 byte): nome `+0`, madre `+4`, numero di stati `+8` e `+0xc`, puntatore agli stati `+0x10`, categoria `+0x18`, tavolozza `+0x1c`, tinte `+0x20`, strato `+0x24`. Senza stati eredita quelli della madre (dedotto).
- **Stato** (0xb8 byte): nome `+0`, immagine `+0x10`, rilievo `+0x18`, materiale `+0x20`.
- **Polo** `9f2b55c2`, madre `a3f5b74c`: nessuno stato suo. L'immagine della madre è una maschera per la tinta, non il colore vero.
- **`.ttpf`**: intestazione di 16 byte, N righe da 16, poi N nomi da 8. I livelli piccoli vengono prima di quelli grandi.
- **`textureReplace` del loader** vale solo per le immagini dell'interfaccia.
- **Cambiare la grafica di un capo funziona** (PoloNapoli 0.1.0, console, 2027-01-01): la polo ha ricevuto due stati suoi con un'immagine 2048×2048 di un altro capo, poi i pixel di quell'immagine sono stati riscritti in memoria. I livelli stanno in un blocco solo, nello stesso ordine del file, in memoria scrivibile dal plugin.
- **`pedWornEquip`** la prima volta può dire di no perché il capo non è ancora caricato: riprovare.
- **Dove sta la texture in memoria:** in quattro avvii, fra `0x80064000000` e `0x8013d400000`, sempre a un multiplo di 4 MB. Una lettura da lì costa circa 20 microsecondi (stima dai tempi dei log): contano il numero di letture e un limite a tempo per fotogramma.
- **`QueryPerformanceCounter` in un plugin** ferma lo script dopo 1 ms per fotogramma: per misurare tempi brevi si usa `rdtsc`.
- **Gli script partono prima della partita**, circa 20 secondi dopo l'apertura del gioco. `PLAYER_PED_ID` dà già un personaggio vestito, ma non ancora con i vestiti del salvataggio.
- **Plugin `.asi`**: può scrivere con `memWrite`, al massimo 4096 byte per volta; da Lua si legge soltanto.

## Trappole

- **"Lua mods: 0 of 0 running" nel log:** ViceLua cerca in `mods\scripts`, accanto a sé. Fino alla 0.36.1 VIModLoader, se quella cartella mancava, leggeva `scripts`; la 0.36.2 non lo fa più (`port/pe/win_path.cpp`). Le mod Lua vanno quindi in `<Cartella>/mods/scripts/<id>/`. Il messaggio è visto su console il 1 gennaio 2027; la causa è Codice.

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
