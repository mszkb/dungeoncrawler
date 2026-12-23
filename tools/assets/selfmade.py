"""Selbst erzeugte Pixelart (Lizenz CC0, Projekt) für Lücken in den offenen Asset-Paketen.

Alles prozedural in Palettenfarben (Resurrect 64, Indizes siehe docs/style-guide.md).
make(name) liefert ein RGBA-Bild; has(path) sagt, ob es für einen Manifest-Pfad einen
Generator gibt. placeholder() erzeugt beschriftete Platzhalter für den Rest.
"""
import math
import os
import random

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
PAL = [tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
       for h in (line.strip() for line in open(os.path.join(ROOT, "assets/palettes/resurrect-64.hex")))
       if h]


def c(i):
    return PAL[i] + (255,)


def new(w=64, h=64, fill=None):
    return Image.new("RGBA", (w, h), c(fill) if fill is not None else (0, 0, 0, 0))


def noise(img, box, colors, weights, seed):
    rnd = random.Random(seed)
    px = img.load()
    x0, y0, x1, y1 = box
    for y in range(y0, y1):
        for x in range(x0, x1):
            px[x, y] = c(rnd.choices(colors, weights)[0])


# ------------------------------------------------------------------ Biom-Flächen

def _foliage(img, seed):
    rnd = random.Random(seed)
    d = ImageDraw.Draw(img)
    for _ in range(90):  # Blattbüschel, horizontal kachelbar (Wrap)
        x, y = rnd.randrange(64), rnd.randrange(64)
        r = rnd.choice((2, 3, 3, 4))
        col = rnd.choices((35, 29, 36, 30, 31), (3, 3, 3, 2, 1))[0]
        for dx in (-64, 0, 64):
            d.ellipse([x + dx - r, y - r, x + dx + r, y + r], fill=c(col))
            d.point((x + dx - 1, y - 1), fill=c(37 if col in (30, 31) else 36))


def _trunk(img, x, w, seed):
    d = ImageDraw.Draw(img)
    rnd = random.Random(seed)
    d.rectangle([x, 0, x + w, 63], fill=c(24))
    d.line([(x + 1, 0), (x + 1, 63)], fill=c(20))
    d.line([(x + w, 0), (x + w, 63)], fill=c(0))
    for _ in range(10):
        y = rnd.randrange(64)
        d.line([(x + 2, y), (x + w - 1, y + 1)], fill=c(0))
    d.polygon([(x - 4, 63), (x, 54), (x + w, 54), (x + w + 4, 63)], fill=c(24))  # Wurzeln


def forest_wall():
    img = new(fill=29)
    _foliage(img, 11)
    _trunk(img, 9, 6, 1)
    _trunk(img, 41, 8, 2)
    _foliage_top(img, 12)
    return img


def forest_wall_2():
    img = new(fill=29)
    _foliage(img, 21)
    _trunk(img, 24, 9, 3)
    _foliage_top(img, 22)
    d = ImageDraw.Draw(img)
    rnd = random.Random(5)
    for _ in range(7):  # Beeren
        x, y = rnd.randrange(2, 62), rnd.randrange(30, 52)
        d.point((x, y), fill=c(15))
    return img


def _foliage_top(img, seed):
    rnd = random.Random(seed)
    d = ImageDraw.Draw(img)
    for _ in range(40):
        x, y = rnd.randrange(64), rnd.randrange(0, 22)
        r = rnd.choice((3, 4, 5))
        col = rnd.choice((29, 30, 36, 35))
        for dx in (-64, 0, 64):
            d.ellipse([x + dx - r, y - r, x + dx + r, y + r], fill=c(col))


# ------------------------------------------------------------------ Deko (Billboards, 64x64)

# ------------------------------------------------------------------ Icons (16x16)

# ------------------------------------------------------------------ VFX (64er-Frames)

# ------------------------------------------------------------------ Register


# ------------------------------------------------------------------ Wetter (#77) und Tageszeit (#76)
# Partikel winzig mit hartem Alpha (CPUParticles2D), HUD-Icons 16×16 wie die übrigen UI-Icons.

def rain(w, h):
    """Regenstreifen, leicht schräg (oben rechts -> unten links), oben blasser."""
    img = new(w, h)
    px = img.load()
    for y in range(h):
        x = (w - 1) - (y * w) // h
        px[x, y] = c(7 if y < h // 3 else (48 if y < h - 2 else 8))
        if w == 3 and 0 < x and y > h // 2:
            px[x - 1, y] = c(47)
    return img


def snow(size, variant):
    """Schneeflocke: 2×2/3×3/5×5, Variante 0 voll bzw. rund, 1 Kreuz bzw. Stern."""
    img = new(size, size)
    d = ImageDraw.Draw(img)
    m = size // 2
    if size == 2:
        pts = [(0, 0), (1, 0), (0, 1), (1, 1)] if variant == 0 else [(0, 0), (1, 1)]
        for pt in pts:
            d.point(pt, fill=c(9 if pt == (0, 0) else 8))
    elif size == 3:
        if variant == 0:
            d.rectangle([0, 0, 2, 2], fill=c(8))
            d.point((1, 1), fill=c(9))
        else:
            d.line([(1, 0), (1, 2)], fill=c(8))
            d.line([(0, 1), (2, 1)], fill=c(8))
            d.point((1, 1), fill=c(9))
    else:
        if variant == 0:
            d.ellipse([0, 0, 4, 4], fill=c(8))
            d.rectangle([1, 1, 3, 3], fill=c(9))
        else:
            d.line([(m, 0), (m, 4)], fill=c(8))
            d.line([(0, m), (4, m)], fill=c(8))
            for pt in ((0, 0), (4, 0), (0, 4), (4, 4)):
                d.point(pt, fill=c(7))
            d.point((m, m), fill=c(9))
    return img


LEAF_COLORS = [(21, 20), (25, 24), (22, 21), (20, 10)]  # (Blatt, Rippe/Schatten)


def leaf(n, frame):
    """Blatt 6×6 im Wind; Frame b ist das gekippte/gespiegelte Blatt (2-Frame-Flattern)."""
    body, dark = LEAF_COLORS[n]
    img = new(6, 6)
    d = ImageDraw.Draw(img)
    if frame == 0:  # flach von oben
        d.polygon([(0, 5), (1, 2), (3, 0), (5, 0), (5, 2), (3, 4)], fill=c(body))
        d.line([(0, 5), (4, 1)], fill=c(dark))
    else:  # hochkant gekippt: schmaler Streifen
        d.line([(1, 1), (4, 4)], fill=c(body), width=2)
        d.line([(0, 0), (5, 5)], fill=c(dark))
    return img


def dust():
    img = new(2, 2)
    img.putpixel((0, 0), c(4))
    img.putpixel((1, 1), c(3))
    return img


def book_page(w=400, h=250):
    """Aufgeschlagenes Forscherbuch (Mitte des Rahmens): Ledereinband, zwei Seiten, Falz.

    Bewusst flach und hell, damit die Tinte darauf lesbar bleibt. Eigene Palette
    (assets/palettes/paper.hex), weil Papier in Resurrect 64 nur grobe Stufen hätte.
    """
    import numpy as np  # noqa: PLC0415
    rnd = np.random.default_rng(81)

    def cloud(cell):
        g = rnd.random((h // cell + 2, w // cell + 2)) * 255
        big = Image.fromarray(g.astype("uint8")).resize(
            ((w // cell + 2) * cell, (h // cell + 2) * cell), Image.BICUBIC)
        return np.asarray(big, dtype=float)[:h, :w] / 255 - 0.5

    y, x = np.mgrid[0:h, 0:w].astype(float)
    light = 1 + cloud(48) * 0.07 + cloud(12) * 0.04 + (rnd.random((h, w)) - 0.5) * 0.025
    edge = np.minimum.reduce([x - 5, w - 6 - x, y - 5, h - 6 - y])
    light -= np.clip(1 - edge / 14, 0, 1) ** 2 * 0.16  # vergilbter Rand
    fold = np.abs(x - (w - 1) / 2)
    light -= np.clip(1 - fold / 12, 0, 1) ** 2 * 0.34  # Falz
    img = np.clip(np.array([212, 190, 150], dtype=float) * light[..., None], 0, 255)
    leather = np.array([74, 46, 32], dtype=float) * (1 + cloud(6) * 0.3)[..., None]
    img[edge < 0] = leather[edge < 0]
    img[(edge >= 0) & (edge < 1)] = (120, 96, 66)  # Schnitt der unteren Blätter
    rim = np.minimum.reduce([x, w - 1 - x, y, h - 1 - y])
    img[rim < 1] = (38, 24, 18)
    with open(os.path.join(ROOT, "assets/palettes/paper.hex"), encoding="utf-8") as f:
        pal = np.array([[int(s[i:i + 2], 16) for i in (0, 2, 4)] for s in f.read().split()])
    near = ((img[:, :, None, :] - pal[None, None]) ** 2).sum(-1).argmin(-1)
    out = np.dstack([pal[near], np.full((h, w), 255)]).astype("uint8")
    return Image.fromarray(out, "RGBA")


def _dark(img, name):
    """Auf eine der dunklen Paletten (assets/palettes/<name>-dark.hex) bringen."""
    import numpy as np  # noqa: PLC0415
    from pipeline import quantize  # noqa: PLC0415
    with open(os.path.join(ROOT, f"assets/palettes/{name}-dark.hex"), encoding="utf-8") as f:
        pal = np.array([[int(s[i:i + 2], 16) for i in (0, 2, 4)] for s in f.read().split()],
                       dtype=np.int32)
    return quantize(img, pal)


def _tex(rel):
    return Image.open(os.path.join(ROOT, "assets/gfx", rel)).convert("RGBA")


def _shade(img, factor):
    """Helligkeit je Pixel: factor(x, y) -> Zahl."""
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = px[x, y]
            k = factor(x, y)
            px[x, y] = (min(255, int(r * k)), min(255, int(g * k)), min(255, int(b * k)), a)
    return img


def iron_item(kind, n=24):
    """Icon: Eisenstab (rundes Ende, hohles Ende) bzw. Lineal (flach, mit Zapfen)."""
    img = Image.new("RGBA", (n, n))
    d = ImageDraw.Draw(img)
    dark, mid, light = (46, 50, 58, 255), (98, 104, 116, 255), (176, 184, 196, 255)
    if kind == "rod":
        d.line([(5, 18), (18, 5)], fill=mid, width=3)
        d.line([(4, 17), (17, 4)], fill=light)
        d.ellipse([15, 3, 20, 8], fill=light)
        d.point([(18, 7), (19, 6)], fill=mid)
        d.rectangle([3, 17, 6, 20], fill=dark)
    else:
        d.polygon([(3, 17), (16, 4), (20, 8), (7, 21)], fill=mid)
        d.line([(3, 17), (16, 4)], fill=light)
        d.line([(7, 21), (20, 8)], fill=(28, 26, 48, 255))
        d.line([(18, 6), (21, 3)], fill=light, width=2)
    px, inside = img.load(), img.getchannel("A").load()
    for x in range(n):  # dunkle Kontur
        for y in range(n):
            near = [(x + i, y + j) for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))]
            if not px[x, y][3] and any(0 <= i < n and 0 <= j < n and inside[i, j] for i, j in near):
                px[x, y] = (10, 9, 12, 255)
    return _dark(img, "ui")


NAMED = {
    "forest_wall": forest_wall, "forest_wall_2": forest_wall_2,
}
G = "res://assets/gfx/"
BY_PATH = {
    G + "weather/rain_1.png": lambda: rain(2, 8),
    G + "weather/rain_2.png": lambda: rain(2, 12),
    G + "weather/rain_3.png": lambda: rain(3, 16),
    G + "weather/dust_1.png": dust,
    G + "ui/book_page.png": book_page,
    G + "icons/items/iron_rod.png": lambda: iron_item("rod"),
    G + "icons/items/iron_ruler.png": lambda: iron_item("ruler"),
}
for _i, (_sz, _v) in enumerate([(2, 0), (2, 1), (3, 0), (3, 1), (5, 0), (5, 1)], 1):
    BY_PATH[G + f"weather/snow_{_i}.png"] = (lambda sz=_sz, v=_v: snow(sz, v))
for _n in range(4):
    for _f, _k in enumerate("ab"):
        BY_PATH[G + f"weather/leaf_{_n + 1}{_k}.png"] = (lambda n=_n, f=_f: leaf(n, f))
OUTLINED = {p for p in BY_PATH if "/icons/" in p and "/iron_" not in p}  # Eisen: eigene Palette


def has(path):
    return path in BY_PATH


def make(name):
    if name in NAMED:
        return NAMED[name]()
    img = BY_PATH[name]()
    if name in OUTLINED:
        from pipeline import add_outline  # noqa: PLC0415
        img = add_outline(img)
    return img


def placeholder(path, size):
    w, h = size
    w = w or h
    img = new(w, h, 5)
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, w - 1, h - 1], outline=c(57))
    d.text((2, 2), os.path.basename(path)[:-4][:10], fill=c(9))
    return img
