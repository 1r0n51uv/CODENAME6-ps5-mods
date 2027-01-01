#!/usr/bin/env python3
"""tools/preview.py build/<mod>/*.tsv   fa un PNG accanto a ogni file. Serve Pillow. Approssima: lo sfondo e' finto."""
import glob, sys
from PIL import Image, ImageDraw, ImageFont
W, H = 1280, 720
fonts = [p for p in glob.glob("/usr/share/fonts/**/*.ttf", recursive=True) if p.endswith(("DejaVuSans.ttf", "LiberationSans-Regular.ttf"))]
def rgba(c): c = int(c); return (c >> 24 & 255, c >> 16 & 255, c >> 8 & 255, c & 255)
def font(px): return ImageFont.truetype(fonts[0], px) if fonts else ImageFont.load_default()
for path in sys.argv[1:] or sys.exit(__doc__):
    im = Image.new("RGBA", (W, H), (60, 62, 70, 255))
    ImageDraw.Draw(im).rectangle((0, 0, W, int(H * .38)), fill=(140, 170, 200, 255))
    for line in open(path, encoding="utf-8"):
        v = line.rstrip("\n").split("\t")
        layer = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(layer)
        if v[0] == "P":
            p = [float(x) for x in v[1].split()]
            d.polygon([(p[i] * W, p[i + 1] * H) for i in range(0, len(p), 2)], fill=rgba(v[2]))
        elif v[0] == "R":
            x, y, w, h = map(float, v[1:5]); d.rectangle((x * W, y * H, (x + w) * W, (y + h) * H), fill=rgba(v[5]))
        elif v[0] == "I":
            pic = Image.open(v[5]).convert("RGBA"); w = int(float(v[3]) * W); pic = pic.resize((w, w * pic.height // pic.width))
            pic.putalpha(pic.getchannel("A").point(lambda a: int(a * float(v[4])))); layer.paste(pic, (int(float(v[1]) * W), int(float(v[2]) * H)))
        else:
            f = font(int(float(v[3]) * H)); x = float(v[1]) * W - d.textlength(v[6], font=f) * float(v[5]) / 2
            d.text((x, float(v[2]) * H), v[6], font=f, fill=rgba(v[4]))
        im = Image.alpha_composite(im, layer)
    im.convert("RGB").save(path.rsplit(".", 1)[0] + ".png"); print(path.rsplit(".", 1)[0] + ".png")
