# PS5 Home Assistant

La PS5 compare da sola come dispositivo in Home Assistant, tramite MQTT.

## Configurazione

1. In Home Assistant installa **Mosquitto broker** e crea un utente per la console, per esempio `ps5`.
2. Copia [config.example.json](config.example.json) sulla console come `/data/ps5-homeassistant/config.json` e metti indirizzo del broker, utente e password.
3. Avvia prima PS5 Exporter: molti valori arrivano da lì. Poi avvia questo payload. Il file si legge all'avvio.

| Voce | Significato |
|---|---|
| `host`, `port` | broker MQTT: nome o IPv4, e porta |
| `username`, `password` | utente MQTT; senza virgolette né `\` |
| `interval` | secondi fra due letture, da 5 a 300 |
| `power_actions` | `true` aggiunge i pulsanti di riposo e spegnimento. **Spegnere toglie il jailbreak** |

La configurazione sta fuori dalla cartella del payload, quindi resta dopo un aggiornamento. Contiene la password in chiaro: **non metterla mai in questa repo**, che è pubblica.

Di Marice, GPL-3.0: [codice e guida dell'autore](https://github.com/Marice/ps5-homeassistant).
 Ricompilato senza modifiche al codice, con un SDK che supporta il firmware 14.42. Commit e SDK esatti sono in `payload.ini` e `tools/versions.env`.
