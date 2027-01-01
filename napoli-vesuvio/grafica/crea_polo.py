#!/usr/bin/env python3
"""Crea build/napoli-vesuvio/polo.bin: la texture della polo, 2048x2048 BC1 nel formato esatto della PS5, e grafica/anteprima_polo.png.
crea_polo.py [disegno.png]: con un PNG quadrato usa quello al posto del disegno scritto qui (modello e guida: modello.py).
Serve Pillow e numpy. Le zone vengono dal rilievo della polo del gioco (misure a occhio su 512 px): se in gioco sono spostate, si cambiano qui."""
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
import ps5tex as p
Q = Path(__file__).parent; O = Q.parents[1] / "build/napoli-vesuvio"; O.mkdir(parents=True, exist_ok=True)
AZZURRO, BLU, BIANCO = (63, 169, 224), (18, 48, 94), (236, 240, 244)
N, K = 2048, 4                                                        # K: pixel nostri per ogni pixel della mappa a 512
SPECCHIO = False                                                      # True se in gioco NAPOLI si legge al contrario
LIVELLI = {2048: 0xb0000, 1024: 0x30000, 512: 0x10000, 256: 0x8000, 128: 0x4000, 64: 0x2000, 32: 0x1000, 16: 0x800, 8: 0x600, 4: 0x500}
TUTTO = 0x2c0000

def polo():
    im = Image.new("RGB", (N, N), AZZURRO); d = ImageDraw.Draw(im)
    R = lambda x0, y0, x1, y1, c: d.rectangle([x0 * K, y0 * K, x1 * K - 1, y1 * K - 1], fill=c)
    R(268, 166, 504, 221, BLU); R(52, 165, 224, 195, BLU)             # colletto sopra e sotto, striscia interna
    R(113, 190, 148, 312, BIANCO); R(115, 190, 146, 310, BLU)         # abbottonatura
    for x in (105, 420): R(x - 16, 0, x - 14, 167, BIANCO); R(x - 14, 0, x + 6, 167, BLU)   # orlo delle maniche
    im = im.convert("RGBA")
    def metti(f, x, y, l):                                            # centro e larghezza, in pixel della mappa a 512
        g = Image.open(Q / f).convert("RGBA"); w = l * K; g = g.resize((w, round(w * g.height / g.width)), Image.LANCZOS)
        if SPECCHIO: g = g.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        im.alpha_composite(g, (round(x * K - w / 2), round(y * K - g.height / 2)))
    metti("emblema.png", 185, 265, 34); metti("scritta.png", 388, 300, 160); metti("emblema.png", 388, 250, 26)
    return im.convert("RGB")

def piccolo(o): n = o.size; return o[p.BY[:n], p.BX[:n]].astype("<u8").tobytes()
if __name__ == "__main__":
    im = polo()
    if len(sys.argv) > 1:
        g = Image.open(sys.argv[1]).convert("RGBA")
        if g.width != g.height: sys.exit(f"serve un PNG quadrato, meglio {N}x{N}: questo e' {g.width}x{g.height}")
        im = Image.new("RGBA", g.size, AZZURRO); im.alpha_composite(g); im = im.convert("RGB").resize((N, N), Image.LANCZOS)   # dove e' trasparente resta azzurro
    out = bytearray(TUTTO)
    out[:8] = b"POLONAP1"                                             # la firma che il plugin cerca in polo.bin
    for w, da in LIVELLI.items():
        e = p.codifica(np.asarray(im if w == N else im.resize((w, w), Image.BOX)))
        b = p.arrotola(e) if w >= 512 else piccolo(e); assert da + len(b) <= TUTTO; out[da:da + len(b)] = b
    a = p.decodifica(p.srotola(bytes(out[0xb0000:0x2b0000]), N, N))
    err = float(np.abs(a.astype(int) - np.asarray(im).astype(int)).mean()); assert len(sys.argv) > 1 or err < 5, err
    (O / "polo.bin").write_bytes(out); Image.fromarray(a).resize((1024, 1024), Image.LANCZOS).save(Q / "anteprima_polo.png", optimize=True)
    print("build/napoli-vesuvio/polo.bin, errore medio", round(err, 2))
