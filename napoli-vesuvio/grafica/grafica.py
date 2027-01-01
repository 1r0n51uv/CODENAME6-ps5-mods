"""Disegna emblema.png (Vesuvio e mare, originale) e scritta.png."""
import math, sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
Q = Path(__file__).parent
BLU, BIANCO, AZZ, ROSSO = "#12305E", "#FFFFFF", "#3FA9E0", "#E4572E"
def emblema(n=1024):
    k = n * 2; u = lambda *p: [(x * k, y * k) for x, y in p]
    def scudo(m):
        pts = [(m, m), (1 - m, m), (1 - m, .58)]
        pts += [(.5 + (.5 - m) * math.cos(t), .58 + (.42 - m) * math.sin(t)) for t in [i * math.pi / 60 for i in range(61)]]
        return u(*pts, (m, .58))
    im = Image.new("RGBA", (k, k)); d = ImageDraw.Draw(im)
    d.polygon(scudo(.02), fill=BIANCO); d.polygon(scudo(.055), fill=BLU)
    s = Image.new("RGBA", (k, k)); e = ImageDraw.Draw(s)
    e.ellipse([.36 * k, .13 * k, .64 * k, .41 * k], fill=ROSSO)                 # sole
    e.polygon(u((.02, .62), (.20, .50), (.33, .32), (.39, .29), (.44, .33), (.50, .31),
                (.57, .40), (.64, .37), (.70, .41), (.82, .54), (.98, .62)), fill=BIANCO)  # due cime
    e.rectangle([0, .60 * k, k, k], fill=AZZ)
    for j, y in enumerate((.665, .755, .845)):                                     # onde
        e.line([(x / 200 * k, (y + .018 * math.sin(x / 200 * 8 * math.pi + j * 1.6)) * k) for x in range(201)],
               fill=BIANCO, width=int(.028 * k), joint="curve")
    m = Image.new("L", (k, k)); ImageDraw.Draw(m).polygon(scudo(.055), fill=255)
    im.paste(s, (0, 0), Image.composite(s.getchannel("A"), Image.new("L", (k, k)), m))
    return im.resize((n, n), Image.LANCZOS)
def scritta(t, font, h=600, spazio=.10):
    f = ImageFont.truetype(font, h); x = 60; im = Image.new("RGBA", (h * len(t) * 2, h * 2)); d = ImageDraw.Draw(im)
    for c in t:
        d.text((x, h // 4), c, font=f, fill=BIANCO, stroke_width=h // 28, stroke_fill=BLU); x += f.getlength(c) + h * spazio
    return im.crop(im.getbbox())
if __name__ == "__main__":
    emblema().save(Q / "emblema.png"); scritta("NAPOLI", sys.argv[1]).save(Q / "scritta.png")
