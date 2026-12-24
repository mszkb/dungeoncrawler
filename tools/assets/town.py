"""Stadt Hagenbrück ohne neue Generierung: Dächer als Fernsicht und das Waldtor von außen.

    python3 tools/assets/town.py   -> assets/gfx/biomes/town/skyline.png (wie far_silhouette.png:
                                      Rot = Reihe, 105 nah, 205 fern; Farben setzt der Shader)
gate_view() nutzt das Rezept `town_gate` (pipeline.py).
"""
import os
import random

import numpy as np
from PIL import Image, ImageDraw

DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/gfx/biomes/town")
W, H = 1600, 160
NEAR, FAR = (105, 0, 0, 255), (205, 0, 0, 255)


def _wall(d):
    """Ferne Reihe: Stadtmauer mit Zinnen, dazwischen Türme mit spitzem Dach."""
    top = H - 78
    d.rectangle((0, top, W, H), fill=FAR)
    for x in range(0, W, 16):
        d.rectangle((x, top - 5, x + 8, top), fill=FAR)
    for x, w, up in ((150, 40, 26), (530, 34, 18), (790, 46, 34), (1180, 36, 22), (1420, 40, 28)):
        d.rectangle((x, top - up, x + w, top), fill=FAR)
        d.polygon([(x - 5, top - up), (x + w + 5, top - up), (x + w // 2, top - up - w)], fill=FAR)


def _roofs(d, rnd):
    """Nahe Reihe: Giebel und Traufen, mal ein Schornstein; am Rand nahtlos."""
    x = 0
    while x < W:
        w = min(rnd.randint(46, 92), W - x)
        if W - x - w < 46:
            w = W - x
        eave = H - rnd.randint(46, 62)
        ridge = eave - rnd.randint(18, 34)
        d.rectangle((x, eave, x + w, H), fill=NEAR)
        if rnd.random() < 0.5:  # Giebel zur Straße
            d.polygon([(x - 3, eave), (x + w + 3, eave), (x + w // 2, ridge)], fill=NEAR)
        else:  # Traufe zur Straße
            d.polygon([(x - 3, eave), (x + w + 3, eave), (x + w - 9, ridge + 6), (x + 9, ridge + 6)],
                      fill=NEAR)
        if rnd.random() < 0.6:
            cx = x + rnd.randint(w // 4, 3 * w // 4)
            d.rectangle((cx, ridge - 4, cx + 6, eave), fill=NEAR)
        x += w


def skyline():
    img = Image.new("RGBA", (W, H))
    d = ImageDraw.Draw(img)
    _wall(d)
    _roofs(d, random.Random(11))
    return img


def gate_view(n):
    """Offenes Tor, dahinter dunkel die Gasse: Pflaster, Hauswand und Obergeschoss."""
    def tile(name, size, gain):
        a = np.array(Image.open(os.path.join(DIR, name + ".png")).convert("RGBA").resize(size))
        a[..., :3] = (a[..., :3] * gain).astype(np.uint8)
        return Image.fromarray(a, "RGBA")

    img = Image.new("RGBA", (n, n), (4, 3, 5, 255))
    half = n // 2
    for x in (0, half):
        img.paste(tile("upper", (half, half), 0.4), (x, -8))
        img.paste(tile("wall_2" if x else "wall_3", (half, half), 0.45), (x, half - 8))
    for x in range(0, n, 32):
        img.paste(tile("floor", (32, 12), 0.7), (x, n - 12))
    img.alpha_composite(Image.open(os.path.join(DIR, "door_open.png")).convert("RGBA"))
    return img


if __name__ == "__main__":
    skyline().save(os.path.join(DIR, "skyline.png"))
