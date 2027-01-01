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
livelli, ancore = t.split("constexpr Ancora ANCORE")
livelli = re.sub(r"\{(\d+), (0x\w+), (\d+), 0x\w+\}", lambda m: "{%s, %s, %s, %#x}" % (*m.groups(), fnv(g[int(m[2], 16):int(m[2], 16) + int(m[3])])), livelli)
def ancora(m):
    d = int(m[2], 16)
    return "{%s, %s, %#x, %s}" % (m[1], m[2], int.from_bytes(g[d:d + 8], "little"), "0" if m[3] == "0" else "%#x" % fnv(g[d:d + 4096]))
ancore = re.sub(r"\{(\d), (0x\w+), 0x\w+, (\w+)\}", ancora, ancore)
open(o + "/finte.h", "w").write(livelli + "constexpr Ancora ANCORE" + ancore)
open(o + "/giacca.bin", "wb").write(g); open(o + "/polo.bin", "wb").write(p)
P
printf '.section .rodata\n.globl g_polo,g_giacca\n.balign 64\ng_polo:\n.incbin "%s/polo.bin"\ng_giacca:\n.incbin "%s/giacca.bin"\n.section .note.GNU-stack,"",@progbits\n' "$o" "$o" > "$o/dati.s"
clang++-18 -std=c++20 -O1 -g -Wall -Wextra -DPROVA -DIMPRONTE="\"$o/finte.h\"" -Wno-format-security "$qui/prova.cpp" "$o/dati.s" -o "$o/prova"
"$o/prova"
