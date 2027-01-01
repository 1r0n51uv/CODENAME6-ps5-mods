#!/usr/bin/env python3
"""Crea in build/napoli-vesuvio/ il modello per disegnare la polo: modello.png (il disegno di ora, 2048x2048) e guida.png (le zone con i nomi).
I contorni sono ricalcati a mano sulle forme della polo del gioco: precisi a pochi pixel."""
from PIL import Image, ImageDraw, ImageFont
import crea_polo as c
K, N = c.K, c.N
ZONE = [  # nome, colore, contorno in millesimi del lato
    ("MANICA 1", (190, 110, 0), "115,5 206,5 206,320 115,320 40,230 10,185 10,120 45,60"), ("MANICA 2", (190, 110, 0), "725,5 818,5 818,320 712,320 650,230 632,185 632,130 660,70"),
    ("DAVANTI", (0, 110, 60), "15,403 480,403 468,435 432,540 440,580 500,645 492,990 8,990 2,640 36,612 48,570 38,490"),
    ("DIETRO", (150, 0, 110), "710,425 815,425 945,522 948,590 995,640 995,990 510,990 515,658 555,600 563,525"),
    ("COLLETTO", (200, 30, 30), "540,335 967,335 967,382 540,382"), ("sotto il colletto", (200, 30, 30), "530,384 980,384 925,430 590,430"),
    ("INTERNO COLLO", (200, 30, 30), "120,340 418,340 418,376 120,376"), ("BOTTONI", (200, 30, 30), "226,376 286,376 286,606 226,606")]
def guida():
    im = Image.new("RGB", (N, N), (226, 230, 234)); d = ImageDraw.Draw(im)
    f = lambda s: ImageFont.truetype("DejaVuSans-Bold.ttf", s)
    for i in range(0, N, 256): d.line([(i, 0), (i, N)], fill=(205, 210, 215), width=2); d.line([(0, i), (N, i)], fill=(205, 210, 215), width=2)
    for nome, col, punti in ZONE:
        p = [tuple(int(v) * N / 1000 for v in q.split(",")) for q in punti.split()]; xs, ys = zip(*p)
        d.polygon(p, fill=tuple(round(255 - (255 - v) * .18) for v in col)); d.line(p + p[:2], fill=col, width=7, joint="curve")
        cx, cy, w, h = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2, max(xs) - min(xs), max(ys) - min(ys)
        if nome == "BOTTONI":
            t = Image.new("RGBA", (420, 70)); ImageDraw.Draw(t).text((210, 35), nome, font=f(56), fill=col, anchor="mm"); t = t.rotate(90, expand=True)
            im.paste(t, (round(cx - t.width / 2), round(cy - t.height / 2)), t); continue
        d.text((cx, cy + (150 if h > 1000 else 0)), nome, font=f(min(90, round(w / len(nome) * 1.15), round(h * .8))), fill=col, anchor="mm")
        if "MANICA" in nome: d.text((cx, cy + 80), "orlo a destra \u2192", font=f(32), fill=col, anchor="mm")
    d.line([(0, 420 * K), (N, 420 * K)], fill=(80, 80, 80), width=6); d.text((20, 420 * K + 12), "sotto questa linea evita scritte: è il bordo in basso", font=f(40), fill=(80, 80, 80))
    for nome, x, y, l, h in (("emblema", 185, 265, 34, 34), ("scritta", 388, 300, 160, 28), ("emblema", 388, 250, 26, 26)):
        d.rectangle([(x - l / 2) * K, (y - h / 2) * K, (x + l / 2) * K, (y + h / 2) * K], outline=(30, 30, 30), width=5); d.text((x * K, y * K), nome, font=f(28), fill=(30, 30, 30), anchor="mm")
    return im
if __name__ == "__main__": c.polo().save(c.O / "modello.png", optimize=True); guida().save(c.O / "guida.png", optimize=True)
