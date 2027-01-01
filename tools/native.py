#!/usr/bin/env python3
"""Cerca una funzione nativa del gioco per nome o per id e dice se c'e' su PS5.

  tools/native.py gps_slot          tutte quelle con quel testo nel nome
  tools/native.py 0xD60E129B40A3CD50

Per ogni risultato: id, in quali versioni PS5 VIModLoader la conosce, la firma (romevi, build PC 1.0.2.1) e quella che
ViceLua usa quando la chiami. Se ViceLua non la conosce va chiamata per id, e il risultato e' un intero grezzo.
"""
import pathlib, re, sys

deps = pathlib.Path(__file__).resolve().parent.parent / ".deps"
if len(sys.argv) != 2:
    sys.exit(__doc__)
if not (deps / "romevi").exists():
    sys.exit("Prima lancia tools/setup.sh")

found = {}
for line in (deps / "romevi/crates/romevi-natives/data/natives.tsv").read_text(encoding="utf-8").splitlines():
    if line.startswith("#"):
        continue
    c = line.split("\t") + [""] * 12
    found[int(c[0], 16)] = {"names": [f"{c[2]}::{c[3]}"] + [a for a in c[7].split(",") if a],
                            "sig": f"{c[5]} ({c[6]})", "sure": c[4], "notes": " ".join(x for x in c[8:11] if x), "vh": ""}
for name, ident, sig in re.findall(r'\{"([^"]+)", 0x([0-9A-Fa-f]+)ull, "(\w*)"\}', (deps / "vicehook/menu/luanatives.h").read_text(encoding="utf-8")):
    e = found.setdefault(int(ident, 16), {"names": [], "sig": "?", "sure": "?", "notes": "", "vh": ""})
    e["vh"] = f'{name} "{sig}"'
ps5 = {d.name: {int(x, 16) for x in re.findall(r"\{0x([0-9a-f]+)ull,", (d / "host_all_natives.h").read_text())}
       for d in sorted((deps / "vimodloader/game").glob("0*"))}

want = sys.argv[1].lower()
exact = int(want, 16) if re.fullmatch(r"(0x)?[0-9a-f]{13,16}", want) else None
hits = [i for i, e in found.items() if (i == exact if exact is not None else want in (" ".join(e["names"]) + e["vh"]).lower())]
for i in sorted(hits, key=lambda i: (found[i]["names"] or [found[i]["vh"]])[0]):
    e = found[i]
    there = ", ".join(v for v, ids in ps5.items() if i in ids) or "NESSUNA"
    print(f"0x{i:016X}  {' / '.join(e['names']) or '(senza nome)'}\n    PS5: {there}\n    firma: {e['sig']}  [{e['sure']}] {e['notes']}\n    ViceLua: {e['vh'] or 'solo per id'}")
if not hits:
    sys.exit("Niente. Non inventare l'id: cerca un altro pezzo del nome.")
