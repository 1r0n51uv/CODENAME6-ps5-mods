#!/usr/bin/env python3
"""Cerca negli archivi della console le righe (16 byte) che descrivono le texture di giacca e pantaloni.
PS5_IP=<indirizzo> strumenti/righe.py      a gioco aperto, solo lettura. MAI PROVATO: la console si e' spenta prima."""
import struct, console
ZONE = {"ttdb_peds_0_3.ttpf": {"giacca 2048": 0x5d37a000, "pantaloni 1024": 0x3c93a000}}
for nome, zone in ZONE.items():
    testa = console.leggi(console.PEDS + nome, 0, 16); assert testa[:4] == b"ETPF"
    n = struct.unpack_from("<I", testa, 8)[0]; t = console.leggi(console.PEDS + nome, 16, n * 16)
    righe = [struct.unpack_from("<4I", t, i * 16) for i in range(n)]
    for cosa, da in zone.items():
        # l'inizio dei dati puo' essere spostato rispetto alla pagina 0: si mostrano le righe piu' vicine
        for i in sorted(range(n), key=lambda i: abs((righe[i][2] & 0x1fffff) * 4096 - da))[:3]:
            a, b, c, d = righe[i]
            print(cosa, "riga", i, "scarto", hex(da - (c & 0x1fffff) * 4096), "lati", (a & 0x3fff) + 1, (a >> 14 & 0x3fff) + 1, "formato", b >> 3 & 0x7f, [hex(x) for x in righe[i]])
