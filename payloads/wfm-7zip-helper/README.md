# WFM 7zip Helper

Il modulo che permette a [PS5 Web File Manager](https://github.com/owendswang/ps5-web-file-manager) (wfm) di estrarre 7z, RAR, ZIP e altri archivi. Senza wfm non serve.

1. Lancia questo payload una volta per versione, quando wfm non sta estraendo niente. Copia il modulo in `/data/wfm/wfm-7zip-helper.elf` e mostra una notifica.
2. Chiudi e riavvia wfm: all'avvio fa partire lui il modulo. Non serve metterlo nell'autoload né configurarlo.

Il modulo è quello ufficiale, preso dalla release 1.19 di wfm senza modifiche: qui c'è solo l'installatore che lo copia.

## Licenza

Di owendswang: [codice sorgente](https://github.com/owendswang/wfm-7zip-helper/tree/v26.06-1). È basato su 7-Zip (LGPL-2.1 o successiva, con parti BSD) e su UnRAR di RARLAB, che ha una licenza propria: **non si può usare per ricreare l'algoritmo di compressione RAR**. I testi completi sono in [file/wfm-7zip-helper-licenze](file/wfm-7zip-helper-licenze/) e vengono copiati sulla console accanto al modulo.
