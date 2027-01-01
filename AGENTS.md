# Regole per lavorare in questa repo

Leggi anche `docs/ps5.md` prima di toccare una mod: dice cosa è provato sulla console e cosa è solo dedotto.

## Non inventare

- **Funzioni del gioco:** id e argomenti si cercano con `tools/native.py`. Se la riga `PS5:` dice `NESSUNA`, non si può usare. Se non trovi la funzione, dillo: non indovinare un id.
- **API `vh.*`:** la documentazione è in `.deps/vicehook/docs/wiki/lua-*.md`. Esserci in ViceHook non basta: controlla che il loader la offra, in `.deps/vimodloader/port/pe/vicehook*.cpp`.
- **Niente indirizzi di memoria della versione PC.** Su PS5 sono diversi. Si passa dalle funzioni del gioco.
- **Versioni:** quelle di `tools/versions.env`. Per aggiornarne una: cambia il commit, `tools/setup.sh`, `tools/test.sh`, e annota in `docs/ps5.md` cosa è cambiato.

## Ciclo di lavoro

1. `tools/setup.sh` (una volta, o dopo un cambio di versioni).
2. Modifica la mod e aggiungi un test in `<mod>/test.lua` per ogni comportamento nuovo.
3. `tools/test.sh <mod>`. Se disegna qualcosa: `tools/preview.py build/<mod>/*.tsv` e guarda le immagini.
4. Alza `version` in `manifest.ini` e il nome mostrato dalla mod, aggiorna `CHANGELOG.md` e la tabella in `README.md`.
5. `tools/package.sh <mod>` crea lo zip da provare sulla console.
6. Quando la modifica arriva su `main`, GitHub Actions pubblica l'installatore per Payload Manager. Una versione già pubblicata non viene sostituita: senza il passo 4 chi usa la mod non riceve niente. Una cartella con un file `BOZZA` non viene pubblicata. Il nome della cartella `<nome-mod>` è l'`id` in Payload Manager: non cambiarlo.

I test girano su un gioco finto: dimostrano la logica, non che funzioni su PS5. Scrivi "provata su console" solo quando qualcuno l'ha fatto, con versione e data.

## Mod nuova

Copia `_modello/` in `<nome-mod>/`, rinomina `Modello/scripts/modello` e cambia `id` e `name` nel manifest. La forma è sempre questa, perché gli script la danno per scontata:

```
<nome-mod>/
  README.md  CHANGELOG.md  test.lua
  <Cartella>/scripts/<id>/main.lua  manifest.ini  ...
```

## Regole per il codice

- Tutto ciò che gira a ogni fotogramma sta in un `pcall`; l'errore si mostra a schermo e la mod si ferma. Chi prova non ha una console di debug.
- Poche chiamate per fotogramma: suolo e raggi vanno a turno, non tutti insieme.
- Prima di una funzione che scrive in un buffer, mettici un NaN: così si capisce se non ha scritto niente.
- Gli slot GPS vanno da 0 a 7 e il gioco non controlla: fuori da lì può chiudersi.
- Codice di altri: solo se la licenza lo permette, con l'avviso dentro la cartella della mod. VIModLoader è GPL-3.0: si consulta, non si copia.
- Niente funzioni per l'online.
