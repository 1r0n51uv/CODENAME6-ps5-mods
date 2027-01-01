#!/usr/bin/env python3
"""Crea build/napoli-vesuvio/giacca.bin e pantaloni.bin: le texture nel formato esatto della PS5.
Scarica KRM Streetwear V1 di Rim-K06510 (MIT): i pantaloni partono dai suoi. Serve Pillow e numpy."""
import hashlib, io, struct, urllib.request, zipfile
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
import ps5tex as p
Q = Path(__file__).parent; O = Q.parents[1] / "build/napoli-vesuvio"; O.mkdir(parents=True, exist_ok=True)
URL = "https://github.com/Kr1mX06/krm-streetwear/releases/download/V1/KRM_Streetwear_by_Rim-K06510_V1.zip"
SHA = "46a3f727c43bc81be0c38e2bb5030bba01834fd09c5f6e8725f58c0ddee60f25"
PAK = "KRM_Streetwear_V1/1_copy_to_data/homebrew/backports/PPSA38500/krm_clothes.pak"
AZZURRO, BLU, BIANCO = (63, 169, 224), (18, 48, 94), (236, 240, 244)
GIACCA, PANT = 26, 23                                                 # zone del .pak: tuta "marine blanc rouge"

def base():
    z = O / "krm.zip"
    if not z.exists() or hashlib.sha256(z.read_bytes()).hexdigest() != SHA: z.write_bytes(urllib.request.urlopen(URL, timeout=60).read())
    d = z.read_bytes(); assert hashlib.sha256(d).hexdigest() == SHA, "la base scaricata non e' quella attesa"
    return zipfile.ZipFile(io.BytesIO(d)).read(PAK)
CORPO = base(); Z = p.zone(CORPO)
def leggi4k(d, w):                                                    # texture 1024: blocchi da 4 KB (32x16 elementi)
    n = w // 128; m = w // 64; e = np.frombuffer(d, "<u8", n * m * 512).reshape(m, n, 512); o = np.zeros((w // 4, w // 4), "<u8")
    for r in range(m):
        for c in range(n): o[r * 16 + p.BY[:512], c * 32 + p.BX[:512]] = e[r, c]
    return o
def scrivi4k(o):
    h, w = o.shape; return b"".join(o[r * 16 + p.BY[:512], c * 32 + p.BX[:512]].astype("<u8").tobytes() for r in range(h // 16) for c in range(w // 32))
def piccolo(o):                                                       # livelli nella coda
    n = o.size; return o[p.BY[:n], p.BX[:n]].astype("<u8").tobytes()
def livelli(im):
    w = im.width; r = {}
    while w >= 4: r[w] = p.codifica(np.asarray(im.resize((w, w), Image.BOX) if w != im.width else im)); w //= 2
    return r

def giacca():
    n = 2048; k = 2; im = Image.new("RGB", (n * k, n * k), AZZURRO); d = ImageDraw.Draw(im)
    R = lambda x0, y0, x1, y1, c: d.rectangle([x0 * n * k, y0 * n * k, x1 * n * k - 1, y1 * n * k - 1], fill=c)
    for s in (0, .5):                                                 # maniche: fascia bianca e polsini blu
        R(s + .435, 0, s + .445, .302, BIANCO); R(s + .445, 0, s + .5, .302, BLU)
    R(.03, .302, .5, .370, BLU); R(.20, .370, .315, .430, BLU)        # colletto fuori e dentro
    R(0, .955, 1, .963, BIANCO); R(0, .963, 1, 1, BLU)                # orlo
    R(.2425, .43, .2555, 1, BLU)                                      # zip
    im = im.resize((n, n), Image.LANCZOS).convert("RGBA")
    def metti(f, x, y, l):
        g = Image.open(Q / f).convert("RGBA"); w = round(l * n); g = g.resize((w, round(w * g.height / g.width)), Image.LANCZOS)
        im.alpha_composite(g, (round(x * n - w / 2), round(y * n - g.height / 2)))
    metti("emblema.png", .345, .515, .055); metti("scritta.png", .748, .50, .28); metti("emblema.png", .748, .405, .05)
    return im.convert("RGB")
def pantaloni(o):
    a = p.decodifica(o).astype(np.float32); navy = np.median(a.reshape(-1, 3), 0)
    r = np.clip((a[..., 0] - navy[0]) / 110, 0, 1) * (a[..., 0] > a[..., 1] * 1.5)   # righe rosse -> azzurre
    h, w = r.shape; yy, xx = np.nonzero((a[..., 1] - a[..., 0] > 35))               # il coccodrillo verde
    box = (xx.min() - 14, yy.min() - 14, xx.max() + 15, yy.max() + 15); print("marchio sui pantaloni in", box)
    assert box[2] - box[0] < 130 and box[3] - box[1] < 130
    r[max(0, box[1]):box[3], max(0, box[0]):box[2]] = 0; r = r[..., None]
    return Image.fromarray((np.array(BLU) * (1 - r) + np.array(AZZURRO) * r).round().astype(np.uint8))


def componi(zona, pezzi):                                             # dove non si scrive restano gli zeri della base
    s, n = Z[zona][3], Z[zona][2]; out = bytearray(CORPO[s:s + n])
    for da, dati in pezzi: assert da + len(dati) <= n; out[da:da + len(dati)] = dati
    return bytes(out)
g = giacca(); L = livelli(g)
G = componi(GIACCA, [(da, p.arrotola(L[w])) for w, da in ((2048, 0xb0000), (1024, 0x30000), (512, 0x10000))] +
            [(da, piccolo(L[w])) for w, da in ((256, 0x8000), (128, 0x4000), (64, 0x2000), (32, 0x1000), (16, 0x800), (8, 0x600), (4, 0x500))])
s = Z[PANT][3]; pa = pantaloni(leggi4k(CORPO[s + 0x2b000:s + 0xab000], 1024)); L = livelli(pa)
P = componi(PANT, [(da, scrivi4k(L[w])) for w, da in ((1024, 0x2b000), (512, 0xb000), (256, 0x3000), (128, 0x1000))] +
            [(da, piccolo(L[w])) for w, da in ((64, 0x800), (32, 0x600), (16, 0x500), (8, 0x400), (4, 0x300))])
for nome, im, a in (("giacca", g, p.decodifica(p.srotola(G[0xb0000:0x2b0000], 2048, 2048))), ("pantaloni", pa, p.decodifica(leggi4k(P[0x2b000:0xab000], 1024)))):
    e = float(np.abs(a.astype(int) - np.asarray(im).astype(int)).mean()); assert e < 5, (nome, e)
    Image.fromarray(a).save(Q / f"anteprima_{nome}.png"); print(nome, "errore medio dopo la rilettura", round(e, 2))
# la stessa lettura e scrittura sulla base deve ridare gli stessi byte
s = Z[GIACCA][3]; q = CORPO[s + 0xb0000:s + 0x2b0000]; assert p.arrotola(p.srotola(q, 2048, 2048)) == q
s = Z[PANT][3]; q = CORPO[s + 0x2b000:s + 0xab000]; assert scrivi4k(leggi4k(q, 1024)) == q
(O / "giacca.bin").write_bytes(G); (O / "pantaloni.bin").write_bytes(P); print("scritti in", O)
