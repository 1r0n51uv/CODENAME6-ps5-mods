# Versioni

## Plugin 0.1.4 – 2027-01-01
Da provare su console.
- Parte da sola: cambia la polo mentre il gioco si carica, così Jason la indossa già con la nostra grafica. Touchpad + triangolo la spegne e la riaccende.
- Se Jason cambia maglia resta pronta, e vale di nuovo quando rimette la polo.
- Ricerca con molte meno letture: una ogni 4 MB, nella zona dove l'immagine è sempre stata.

## Plugin 0.1.3 – 2027-01-01
**Provata su console** (01.003.001): legge `polo.bin`. L'immagine arriva dopo 40 secondi in un avvio; nell'altro non risultava dipinta dopo un minuto e mezzo.
- Ricerca molto più corta: guarda solo i multipli di 2 MB, dove l'immagine stava in tutti gli avvii, e dei livelli grandi controlla un campione. Se non la trova passa alla ricerca completa.
- `polo.bin` va bene anche accanto al plugin, non solo nella cartella `PoloNapoli`.

## Plugin 0.1.2 – 2027-01-01
**Provata su console** (01.003.001): nessun blocco evidente, ma la ricerca dura quasi due minuti. Un `polo.bin` messo accanto al plugin non veniva letto.
- La ricerca non rallenta più il gioco: lavora al massimo 0,7 millisecondi per fotogramma, guarda un punto ogni 64 KB invece che ogni 4 KB e parte dalla zona dove stava l'immagine.
- Un disegno proprio si mette in `PoloNapoli/polo.bin`, accanto al plugin. Se manca o non va bene si usa quello incluso.

## Plugin 0.1.1 – 2027-01-01
**Provata su console** (01.003.001): la grafica appare, ma la ricerca rallenta il gioco (fermi fino a 113 ms).
- Se il gioco tarda a rimettere la polo, riprova fino a tre volte prima di rinunciare.
- Ricerca più veloce: non si ferma più un fotogramma per ogni zona di memoria, e finisce appena l'immagine è dipinta. Un avviso dice che sta cercando.
- Togliendola e rimettendola subito la ritrova nei posti di prima.

## Plugin 0.1.0 – 2027-01-01
**Provata su console** (01.003.001): la grafica si vede bene. Il primo tentativo è fallito perché il gioco non ha rimesso la polo in tempo; la ricerca è durata circa un minuto. È la prima versione che scrive nella memoria del gioco.
- Touchpad + triangolo mette la grafica del Napoli sulla polo `9f2b55c2`, e la toglie.
- Scrive solo se scheda e texture sono esattamente quelle attese; altrimenti rimette com'era e avvisa.
- Ridipinge se il gioco ricarica la texture; se Jason cambia maglia rimette la scheda originale.

## 0.3.0 – 2027-01-01
**Provata su console:** ha letto la polo indossata.
- L'obiettivo è una polo, non più la tuta.
- La sonda legge la scheda della maglia che Jason ha addosso (t-shirt e camicie, dove dovrebbero stare le polo) e quelle da cui eredita. Si può cambiare maglia mentre gira.
- Legge le schede nel modo visto con la 0.2.0: la tabella dei nomi dà il posto, poi si va alla scheda.

## 0.2.0 – 2027-01-01
**Provata su console:** gira senza errori. Non trova giacca e pantaloni perché leggeva solo una parte delle schede, ma mostra come sono disposte.
- La sonda parte dall'oggetto delle schede (`0xe87c1c8`) e dice "trovati" solo per giacca e pantaloni con la madre giusta.
- Riprova fino a tre volte, a un minuto l'una dall'altra.

## 0.1.0 – 2027-01-01
**Provata su console:** gira senza errori, ma non trova giacca e pantaloni. "Capi trovati" indicava solo i vestiti già indossati.
- Sonda in sola lettura per trovare le schede dei capi nella 01.003.001.
- Grafica di giacca e pantaloni e generatore delle texture.
