# Versioni

## 0.3.0 – 2027-01-01
Da provare su console.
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
