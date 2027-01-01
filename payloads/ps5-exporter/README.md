# PS5 Exporter

Espone temperature, consumi, ventola, spazio e giochi della PS5 in formato Prometheus. Non serve configurarlo.

- Valori: `http://IP_DELLA_PS5:9100/metrics`
- Prometheus: aggiungi `IP_DELLA_PS5:9100` ai `targets`. La dashboard per Grafana è nella repo dell'autore.
- Chiunque sia nella rete di casa può leggere i valori. Non aprire la porta verso internet.

Di Marice, GPL-3.0: [codice e guida dell'autore](https://github.com/Marice/ps5-exporter).
 Ricompilato senza modifiche al codice, con un SDK che supporta il firmware 14.42. Commit e SDK esatti sono in `payload.ini` e `tools/versions.env`.
