#!/usr/bin/env bash
# napoli-vesuvio/plugin/prova.sh   prova la logica del plugin su Linux, con una giacca e una polo finte
set -euo pipefail
qui=$(cd "$(dirname "$0")" && pwd); o=$qui/../../build/napoli-vesuvio/prova; mkdir -p "$o"; o=$(cd "$o" && pwd)
python3 - "$qui/impronte.h" "$o" <<'P'
import random, re, sys
def fnv(b):
    h = 0xcbf29ce484222325
    for x in b: h = (h ^ x) * 0x100000001b3 & (1 << 64) - 1
    return h
t, o = open(sys.argv[1]).read(), sys.argv[2]
r = random.Random(1); g, p = bytearray(r.randbytes(0x2c0000)), r.randbytes(0x2c0000)
def campione(b, lato): return b if lato < 512 else b"".join(b[i:i + 8] for i in range(0, len(b), 1024))
def livello(m):
    d = int(m[2], 16)
    return "{%s, %s, %s, %#x, %#x}" % (*m.groups(), fnv(campione(g[d:d + int(m[3])], int(m[1]))), int.from_bytes(g[d:d + 8], "little"))
t = re.sub(r"\{(\d+), (0x\w+), (\d+), 0x\w+, 0x\w+\}", livello, t)
open(o + "/finte.h", "w").write(t)
open(o + "/giacca.bin", "wb").write(g); open(o + "/polo.bin", "wb").write(p)
P
printf '.section .rodata\n.globl g_polo,g_giacca\n.balign 64\ng_polo:\n.incbin "%s/polo.bin"\ng_giacca:\n.incbin "%s/giacca.bin"\n.section .note.GNU-stack,"",@progbits\n' "$o" "$o" > "$o/dati.s"
clang++-18 -std=c++20 -O1 -g -Wall -Wextra -DPROVA -DIMPRONTE="\"$o/finte.h\"" -Wno-format-security "$qui/prova.cpp" "$o/dati.s" -o "$o/prova"
"$o/prova"
