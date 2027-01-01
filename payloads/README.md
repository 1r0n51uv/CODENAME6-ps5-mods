# Payload di altri autori

Ogni cartella ha `payload.ini` (da dove viene e cosa deve risultare) e un `README.md` con la configurazione. Payload Manager mostra quel README.

- Con `commit` e `make`: GitHub Actions compila il codice dell'autore e pubblica l'ELF **solo se lo SHA-256 è quello scritto**.
- Con `url`: la sorgente punta al file dell'autore.

Per aggiornarne uno: cambia `commit` o `url`, `version`, `date` e `sha256` (`tools/payload.sh <nome>` mostra quello ottenuto). Il nome della cartella è l'`id` in Payload Manager: non cambiarlo.
