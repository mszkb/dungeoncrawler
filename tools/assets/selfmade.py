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

def _bars(dark, mid, light, rivet, seed=0):
    img = new()
    d = ImageDraw.Draw(img)
    for y in (10, 50):  # Querstreben
        d.rectangle([0, y, 63, y + 4], fill=c(mid))
        d.line([(0, y), (63, y)], fill=c(light))
        d.line([(0, y + 4), (63, y + 4)], fill=c(dark))
    for x in range(3, 64, 10):  # Stäbe
        d.rectangle([x, 0, x + 3, 63], fill=c(mid))
        d.line([(x, 0), (x, 63)], fill=c(light))
        d.line([(x + 3, 0), (x + 3, 63)], fill=c(dark))
        for y in (12, 52):
            d.point((x + 1, y), fill=c(rivet))
    for x in range(5, 64, 10):  # Spitzen unten
        d.polygon([(x - 2, 60), (x + 1, 63), (x + 4, 60)], fill=c(mid))
    return img


def grate_iron():
    return _bars(0, 2, 7, 8)


def grate_rune():
    img = _bars(44, 45, 47, 42)
    d = ImageDraw.Draw(img)
    for x in range(4, 64, 10):  # leuchtende Runenkerben
        d.line([(x + 1, 24), (x + 1, 30)], fill=c(41))
        d.point((x + 1, 36), fill=c(42))
    return img


def grate_wood():
    img = new()
    d = ImageDraw.Draw(img)
    for x in range(2, 64, 12):
        d.rectangle([x, 0, x + 5, 63], fill=c(20))
        d.line([(x, 0), (x, 63)], fill=c(21))
        d.line([(x + 5, 0), (x + 5, 63)], fill=c(24))
    for y in (8, 46):
        d.rectangle([0, y, 63, y + 5], fill=c(21))
        d.line([(0, y), (63, y)], fill=c(22))
        d.line([(0, y + 5), (63, y + 5)], fill=c(24))
    return img


def hatch_overlay():
    """Deckenloch mit Leiter (über Decken-Textur gelegt)."""
    img = new()
    d = ImageDraw.Draw(img)
    d.rectangle([12, 12, 51, 51], fill=c(20))
    d.rectangle([14, 14, 49, 49], fill=c(0))
    d.line([(12, 12), (51, 12)], fill=c(22))
    d.line([(12, 12), (12, 51)], fill=c(21))
    for x in (22, 41):
        d.line([(x, 14), (x, 49)], fill=c(4))
    for y in range(18, 50, 7):
        d.line([(22, y), (41, y)], fill=c(3))
    return img


def pit_hole():
    """Grube: unregelmäßiges dunkles Loch mit hellerer Abbruchkante (über Boden gelegt)."""
    img = new()
    d = ImageDraw.Draw(img)
    rnd = random.Random(8)
    pts = []
    for k in range(14):
        a = math.radians(k * 360 / 14)
        r = 22 + rnd.randrange(-3, 4)
        pts.append((32 + r * math.cos(a), 32 + r * math.sin(a)))
    d.polygon(pts, fill=c(2))
    inner = [(32 + (x - 32) * 0.86, 33 + (y - 32) * 0.86) for x, y in pts]
    d.polygon(inner, fill=c(1))
    inner2 = [(32 + (x - 32) * 0.7, 35 + (y - 32) * 0.66) for x, y in pts]
    d.polygon(inner2, fill=c(0))
    return img


def rune_overlay():
    """Leuchtende Runen (Türkis 41/42/43) für die Gewölbe-Wandvariante."""
    img = new()
    d = ImageDraw.Draw(img)
    glyphs = [
        [(0, 0), (0, 10), (5, 5), (10, 10), (10, 0)],
        [(5, 0), (5, 10), (0, 4), (10, 4)],
        [(0, 10), (5, 0), (10, 10), (2, 6), (8, 6)],
    ]
    for gi, x0 in enumerate((8, 27, 46)):
        pts = [(x0 + x, 26 + y) for x, y in glyphs[gi]]
        d.line(pts, fill=c(40), width=3)
        d.line(pts, fill=c(42), width=1)
        d.point(pts[0], fill=c(43))
    d.line([(6, 42), (58, 42)], fill=c(41))
    return img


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


def forest_gate():
    img = new()
    d = ImageDraw.Draw(img)
    for x in range(0, 64, 8):  # Palisaden-Bretter
        d.rectangle([x, 4, x + 7, 63], fill=c(20))
        d.line([(x, 4), (x, 63)], fill=c(21))
        d.line([(x + 7, 4), (x + 7, 63)], fill=c(24))
        d.polygon([(x, 4), (x + 3, 0), (x + 4, 0), (x + 7, 4)], fill=c(20))
    for y in (14, 46):
        d.rectangle([0, y, 63, y + 4], fill=c(20))
        d.line([(0, y), (63, y)], fill=c(22))
    d.line([(2, 44), (61, 18)], fill=c(20), width=3)  # Diagonalstrebe
    for x in (6, 30, 54):
        d.point((x, 16), fill=c(7))
        d.point((x, 48), fill=c(7))
    return img


def forest_gate_open():
    img = new()
    d = ImageDraw.Draw(img)
    for x0 in (0, 56):  # Torpfosten
        d.rectangle([x0, 0, x0 + 7, 63], fill=c(24))
        d.line([(x0 + 1, 0), (x0 + 1, 63)], fill=c(20))
    d.rectangle([0, 0, 63, 5], fill=c(24))
    d.line([(0, 1), (63, 1)], fill=c(20))
    return img


# ------------------------------------------------------------------ Deko (Billboards, 64x64)

def _wood_plate(d, box):
    x0, y0, x1, y1 = box
    d.rectangle(box, fill=c(21))
    d.rectangle(box, outline=c(0))
    d.line([(x0 + 1, y0 + 1), (x1 - 1, y0 + 1)], fill=c(22))
    for y in range(y0 + 5, y1, 5):
        d.line([(x0 + 1, y), (x1 - 1, y)], fill=c(20))


def sign():  # Wand-Schild
    img = new()
    d = ImageDraw.Draw(img)
    _wood_plate(d, (14, 18, 49, 40))
    for y in (24, 29, 34):
        d.line([(19, y), (44 - (y % 7), y)], fill=c(0))
    for x in (16, 47):
        d.point((x, 20), fill=c(7))
    return img


def _lever(up):
    img = new()
    d = ImageDraw.Draw(img)
    d.rectangle([24, 26, 39, 47], fill=c(2), outline=c(0))
    d.line([(25, 27), (38, 27)], fill=c(7))
    if up:
        d.line([(31, 38), (31, 14)], fill=c(4), width=3)
        d.ellipse([28, 10, 35, 17], fill=c(15), outline=c(0))
    else:
        d.line([(31, 36), (31, 58)], fill=c(4), width=3)
        d.ellipse([28, 55, 35, 62], fill=c(15), outline=c(0))
    d.ellipse([29, 34, 34, 39], fill=c(1), outline=c(0))
    return img


def torch_wall():
    img = new()
    d = ImageDraw.Draw(img)
    d.rectangle([29, 30, 34, 50], fill=c(20), outline=c(0))
    d.rectangle([27, 28, 36, 31], fill=c(2), outline=c(0))
    d.polygon([(26, 28), (31, 8), (32, 8), (37, 28)], fill=c(16))
    d.polygon([(28, 28), (31, 14), (33, 14), (35, 28)], fill=c(18))
    d.polygon([(30, 28), (32, 20), (33, 28)], fill=c(28))
    return img


def button():
    img = new()
    d = ImageDraw.Draw(img)
    d.rectangle([24, 24, 39, 39], fill=c(2), outline=c(0))
    d.ellipse([27, 27, 36, 36], fill=c(11), outline=c(0))
    d.point((30, 29), fill=c(13))
    return img


def keyhole():
    img = new()
    d = ImageDraw.Draw(img)
    d.rectangle([24, 22, 39, 43], fill=c(34), outline=c(0))
    d.line([(25, 23), (38, 23)], fill=c(7))
    d.ellipse([29, 27, 34, 32], fill=c(0))
    d.polygon([(30, 31), (33, 31), (34, 38), (29, 38)], fill=c(0))
    return img


def stump():
    img = new()
    d = ImageDraw.Draw(img)
    d.ellipse([12, 54, 52, 63], fill=c(24))
    d.rectangle([18, 34, 46, 58], fill=c(20), outline=c(0))
    d.ellipse([18, 30, 46, 39], fill=c(22), outline=c(0))
    d.ellipse([25, 32, 39, 37], outline=c(21))
    for x in (23, 30, 39):
        d.line([(x, 40), (x, 56)], fill=c(24))
    return img


def campfire():
    img = new()
    d = ImageDraw.Draw(img)
    d.line([(14, 60), (48, 50)], fill=c(20), width=5)
    d.line([(16, 50), (50, 60)], fill=c(24), width=5)
    for x, y in ((12, 58), (22, 61), (42, 61), (52, 58)):
        d.ellipse([x - 3, y - 2, x + 3, y + 2], fill=c(2), outline=c(0))
    d.polygon([(18, 54), (26, 30), (32, 18), (38, 30), (46, 54)], fill=c(16))
    d.polygon([(24, 54), (29, 36), (32, 28), (35, 36), (40, 54)], fill=c(18))
    d.polygon([(28, 54), (32, 40), (36, 54)], fill=c(28))
    return img


def signpost():
    img = new()
    d = ImageDraw.Draw(img)
    d.rectangle([29, 20, 34, 63], fill=c(20), outline=c(0))
    d.polygon([(14, 18), (44, 18), (52, 24), (44, 30), (14, 30)], fill=c(21), outline=c(0))
    d.line([(18, 24), (42, 24)], fill=c(0))
    return img


def barrel():
    img = new()
    d = ImageDraw.Draw(img)
    d.ellipse([16, 54, 48, 63], fill=c(0))
    d.rounded_rectangle([17, 24, 47, 61], radius=8, fill=c(21), outline=c(0))
    for x in (24, 32, 40):
        d.line([(x, 26), (x, 59)], fill=c(20))
    for y in (30, 54):
        d.line([(18, y), (46, y)], fill=c(2), width=2)
    d.ellipse([19, 21, 45, 28], fill=c(22), outline=c(0))
    return img


def shelf():
    img = new()
    d = ImageDraw.Draw(img)
    d.rectangle([10, 8, 53, 63], fill=c(24), outline=c(0))
    rnd = random.Random(3)
    for y in (22, 38, 54):
        d.rectangle([11, y, 52, y + 2], fill=c(21))
        x = 13
        while x < 48:
            w = rnd.choice((3, 4, 5))
            h = rnd.choice((6, 8, 10))
            d.rectangle([x, y - h, x + w, y - 1], fill=c(rnd.choice((11, 30, 46, 23, 3))))
            x += w + 2
    return img


def cobweb():  # Wand-Sprite (obere Ecke)
    img = new()
    d = ImageDraw.Draw(img)
    for a in range(0, 91, 18):
        t = math.radians(a)
        d.line([(0, 0), (int(60 * math.cos(t)), int(60 * math.sin(t)))], fill=c(8))
    for r in (12, 24, 36, 48):
        pts = [(int(r * math.cos(math.radians(a))), int(r * math.sin(math.radians(a))))
               for a in range(0, 91, 18)]
        d.line(pts, fill=c(7))
    return img


def bottles():
    img = new()
    d = ImageDraw.Draw(img)
    for x, col, h in ((18, 30, 20), (28, 11, 26), (38, 46, 18), (46, 29, 22)):
        d.rectangle([x, 63 - h, x + 6, 62], fill=c(col), outline=c(0))
        d.rectangle([x + 2, 63 - h - 6, x + 4, 63 - h], fill=c(col), outline=c(0))
        d.line([(x + 1, 64 - h), (x + 1, 58)], fill=c(8))
    return img


def bones():
    img = new()
    d = ImageDraw.Draw(img)
    for (x0, y0, x1, y1) in ((14, 58, 40, 50), (24, 61, 50, 55), (18, 52, 30, 60)):
        d.line([(x0, y0), (x1, y1)], fill=c(8), width=3)
        for x, y in ((x0, y0), (x1, y1)):
            d.ellipse([x - 2, y - 2, x + 2, y + 2], fill=c(8), outline=c(0))
    d.ellipse([34, 40, 48, 52], fill=c(8), outline=c(0))  # Schädel
    d.point((38, 45), fill=c(0))
    d.point((43, 45), fill=c(0))
    d.line([(39, 49), (43, 49)], fill=c(2))
    return img


# ------------------------------------------------------------------ Icons (16x16)

def _icon():
    return new(16, 16)


def icon_torch():
    img = _icon()
    d = ImageDraw.Draw(img)
    d.line([(4, 14), (10, 6)], fill=c(20), width=2)
    d.ellipse([8, 1, 13, 7], fill=c(16))
    d.ellipse([9, 2, 12, 5], fill=c(18))
    return img


def icon_wood():
    img = _icon()
    d = ImageDraw.Draw(img)
    for y in (5, 10):
        d.rectangle([2, y, 13, y + 3], fill=c(21))
        d.line([(2, y), (13, y)], fill=c(22))
        d.ellipse([11, y, 14, y + 3], fill=c(23))
    return img


def icon_stone():
    img = _icon()
    d = ImageDraw.Draw(img)
    d.polygon([(3, 12), (4, 6), (8, 3), (12, 5), (13, 11), (9, 13)], fill=c(2))
    d.line([(5, 6), (8, 4)], fill=c(7))
    d.point((9, 9), fill=c(1))
    return img


def icon_herb():
    img = _icon()
    d = ImageDraw.Draw(img)
    d.line([(8, 14), (8, 5)], fill=c(30))
    for x, y in ((5, 6), (11, 5), (5, 10), (11, 9), (8, 3)):
        d.ellipse([x - 2, y - 1, x + 2, y + 1], fill=c(31))
    return img


def icon_pelt():
    img = _icon()
    d = ImageDraw.Draw(img)
    d.polygon([(2, 4), (6, 3), (10, 3), (14, 4), (12, 8), (14, 13), (8, 12), (2, 13),
               (4, 8)], fill=c(21))
    d.line([(5, 6), (11, 6)], fill=c(22))
    return img


def icon_mp():
    img = _icon()
    d = ImageDraw.Draw(img)
    d.polygon([(8, 1), (13, 9), (8, 14), (3, 9)], fill=c(46))
    d.ellipse([3, 6, 13, 14], fill=c(46))
    d.point((6, 8), fill=c(48))
    return img


def icon_xp():
    img = _icon()
    d = ImageDraw.Draw(img)
    pts = []
    for i in range(10):
        r = 7 if i % 2 == 0 else 3
        a = math.radians(-90 + i * 36)
        pts.append((8 + r * math.cos(a), 8 + r * math.sin(a)))
    d.polygon(pts, fill=c(18))
    d.point((7, 6), fill=c(28))
    return img


# ------------------------------------------------------------------ VFX (64er-Frames)

def _strip(frames):
    img = new(64 * len(frames), 64)
    for i, f in enumerate(frames):
        img.alpha_composite(f, (i * 64, 0))
    return img


def vfx_slash():
    frames = []
    for i in range(4):
        f = new()
        d = ImageDraw.Draw(f)
        a0, a1 = -150 + i * 35, -60 + i * 35
        d.arc([8, 8, 56, 56], a0, a1, fill=c(9), width=4 - i)
        d.arc([12, 12, 52, 52], a0 + 10, a1 - 5, fill=c(8), width=2)
        frames.append(f)
    return _strip(frames)


def vfx_hit():
    frames = []
    for i, r in enumerate((8, 16, 22)):
        f = new()
        d = ImageDraw.Draw(f)
        pts = []
        for k in range(16):
            rr = r if k % 2 == 0 else r * 0.45
            a = math.radians(k * 22.5 + i * 10)
            pts.append((32 + rr * math.cos(a), 32 + rr * math.sin(a)))
        d.polygon(pts, fill=c(18 if i < 2 else 16))
        d.ellipse([32 - r // 3, 32 - r // 3, 32 + r // 3, 32 + r // 3], fill=c(9 if i < 2 else 28))
        frames.append(f)
    return _strip(frames)


def _particles(colors, n, seed, rise):
    frames = []
    rnd = random.Random(seed)
    parts = [(rnd.randrange(12, 52), rnd.randrange(30, 60), rnd.choice(colors)) for _ in range(n)]
    for i in range(4):
        f = new()
        d = ImageDraw.Draw(f)
        for x, y, col in parts:
            yy = y - i * rise
            xx = x + int(3 * math.sin(i + x))
            if 0 <= yy < 64:
                d.rectangle([xx, yy, xx + 1, yy + 1], fill=c(col))
                if (x + i) % 3 == 0:
                    d.point((xx, yy - 2), fill=c(col))
        frames.append(f)
    return _strip(frames)


def vfx_nature():
    return _particles((30, 31, 32, 33), 26, 4, 7)


def vfx_buff():
    return _particles((18, 23, 28, 42), 22, 9, 8)


def vfx_lightning():
    frames = []
    rnd = random.Random(7)
    for i in range(3):
        f = new()
        d = ImageDraw.Draw(f)
        x, pts = 32 + rnd.randrange(-6, 7), []
        for y in range(0, 65, 8):
            pts.append((x, y))
            x += rnd.randrange(-7, 8)
        d.line(pts, fill=c(47), width=5)
        d.line(pts, fill=c(48), width=3)
        d.line(pts, fill=c(9), width=1)
        frames.append(f)
    return _strip(frames)


def _ring(colors, seed):
    frames = []
    rnd = random.Random(seed)
    for i in range(4):
        f = new()
        d = ImageDraw.Draw(f)
        r = 8 + i * 7
        for k in range(14):
            a = math.radians(k * 360 / 14 + i * 12)
            x, y = 32 + r * math.cos(a), 32 + r * math.sin(a) * 0.8
            col = colors[(k + i) % len(colors)]
            s = 2 if rnd.random() < 0.6 else 1
            d.rectangle([x - s, y - s, x + s, y + s], fill=c(col))
        d.ellipse([28 - i, 28 - i, 36 + i, 36 + i], outline=c(colors[0]))
        frames.append(f)
    return _strip(frames)


def vfx_arcane():
    return _ring((52, 51, 53, 9), 3)


def vfx_holy():
    frames = []
    for i in range(4):
        f = new()
        d = ImageDraw.Draw(f)
        w = 6 + i * 4
        d.rectangle([32 - w // 2, 0, 32 + w // 2, 63], fill=c(23))
        d.rectangle([32 - w // 4, 0, 32 + w // 4, 63], fill=c(28))
        for k in range(6):
            y = (k * 11 + i * 5) % 64
            d.point((32 - w + (k * 7) % (2 * w), y), fill=c(9))
        frames.append(f)
    return _strip(frames)


def mushrooms():
    img = new()
    d = ImageDraw.Draw(img)
    for x, h, r, col in ((22, 14, 9, 11), (38, 20, 11, 12), (50, 10, 6, 11)):
        d.rectangle([x - 2, 63 - h, x + 2, 62], fill=c(8), outline=c(0))
        d.pieslice([x - r, 63 - h - r, x + r, 63 - h + r], 180, 360, fill=c(col), outline=c(0))
        d.point((x - r // 2, 63 - h - r // 2), fill=c(9))
        d.point((x + r // 3, 63 - h - r // 3), fill=c(9))
    return img


def icon_sling():
    img = _icon()
    d = ImageDraw.Draw(img)
    d.arc([2, 1, 14, 13], 200, 340, fill=c(21))
    d.line([(3, 9), (7, 14)], fill=c(21))
    d.line([(13, 9), (9, 14)], fill=c(21))
    d.ellipse([6, 11, 10, 14], fill=c(20))
    d.point((8, 12), fill=c(2))
    return img


def icon_bone():
    img = _icon()
    d = ImageDraw.Draw(img)
    d.line([(4, 12), (12, 4)], fill=c(8), width=2)
    for x, y in ((3, 11), (5, 13), (11, 3), (13, 5)):
        d.ellipse([x - 1, y - 1, x + 1, y + 1], fill=c(8))
    return img


# ------------------------------------------------------------------ Register

def _hatch_on(base):
    def gen():
        img = Image.open(os.path.join(ROOT, base)).convert("RGBA")
        img = img.resize((64, 64), Image.NEAREST)
        img.alpha_composite(hatch_overlay())
        return img
    return gen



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


def _sun(d, cx, cy, r, body, rays):
    for a in range(0, 360, 45):
        x = cx + round(math.cos(math.radians(a)) * (r + 2))
        y = cy + round(math.sin(math.radians(a)) * (r + 2))
        d.point((x, y), fill=c(rays))
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=c(body))


def _horizon_sun(body, rim, sky):
    img = _icon()
    d = ImageDraw.Draw(img)
    d.rectangle([1, 6, 14, 10], fill=c(sky))
    d.pieslice([3, 4, 12, 13], 180, 360, fill=c(body))
    d.line([(1, 11), (14, 11)], fill=c(rim))
    d.line([(3, 13), (12, 13)], fill=c(rim))
    return img


def icon_time_dawn():
    return _horizon_sun(17, 21, 62)


def icon_time_dusk():
    return _horizon_sun(12, 19, 55)


def icon_time_day():
    img = _icon()
    _sun(ImageDraw.Draw(img), 8, 8, 3, 18, 23)
    return img


def icon_time_night():
    img = _icon()
    d = ImageDraw.Draw(img)
    d.ellipse([3, 3, 12, 12], fill=c(8))
    d.ellipse([6, 2, 14, 10], fill=(0, 0, 0, 0))
    for pt in ((12, 12), (13, 4)):
        d.point(pt, fill=c(28))
    return img


def _cloud(d, y=3, col=7, dark=6):
    d.ellipse([2, y + 2, 8, y + 7], fill=c(col))
    d.ellipse([5, y, 12, y + 7], fill=c(col))
    d.ellipse([9, y + 3, 14, y + 7], fill=c(col))
    d.line([(3, y + 7), (13, y + 7)], fill=c(dark))


def icon_weather_clear():
    img = _icon()
    d = ImageDraw.Draw(img)
    _sun(d, 8, 8, 4, 18, 17)
    d.point((7, 7), fill=c(28))
    return img


def icon_weather_wind():
    img = _icon()
    d = ImageDraw.Draw(img)
    for y, x1, curl in ((4, 11, True), (8, 14, True), (12, 9, False)):
        d.line([(1, y), (x1, y)], fill=c(8))
        if curl:
            d.point((x1 + 1, y - 1), fill=c(8))
            d.point((x1, y - 2), fill=c(7))
    return img


def icon_weather_rain():
    img = _icon()
    d = ImageDraw.Draw(img)
    _cloud(d, 1)
    for x in (4, 8, 12):
        d.line([(x, 11), (x - 1, 14)], fill=c(47))
    return img


def icon_weather_snow():
    img = _icon()
    d = ImageDraw.Draw(img)
    _cloud(d, 1)
    for x, y in ((4, 12), (8, 14), (12, 12)):
        d.point((x, y), fill=c(9))
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            d.point((x + dx, y + dy), fill=c(8))
    return img


NAMED = {
    "grate_iron": grate_iron, "grate_rune": grate_rune, "grate_wood": grate_wood,
    "hatch_cellar": _hatch_on("assets/gfx/biomes/cellar/ceiling.png"),
    "hatch_vault": _hatch_on("assets/gfx/biomes/vault/ceiling.png"),
    "forest_wall": forest_wall, "forest_wall_2": forest_wall_2,
    "forest_gate": forest_gate, "pit_hole": pit_hole, "rune_overlay": rune_overlay, "forest_gate_open": forest_gate_open,
}
G = "res://assets/gfx/"
BY_PATH = {
    G + "deco/common/sign.png": sign,
    G + "deco/common/lever_up.png": lambda: _lever(True),
    G + "deco/common/lever_down.png": lambda: _lever(False),
    G + "deco/common/torch_wall.png": torch_wall,
    G + "deco/common/button.png": button,
    G + "deco/common/keyhole.png": keyhole,
    G + "deco/forest/stump.png": stump,
    G + "deco/forest/campfire.png": campfire,
    G + "deco/forest/signpost.png": signpost,
    G + "deco/cellar/barrel.png": barrel,
    G + "deco/cellar/shelf.png": shelf,
    G + "deco/cellar/cobweb.png": cobweb,
    G + "deco/cellar/bottles.png": bottles,
    G + "deco/cellar/bones.png": bones,
    G + "deco/vault/bones.png": bones,
    G + "icons/items/torch.png": icon_torch,
    G + "icons/items/wood.png": icon_wood,
    G + "icons/items/stone.png": icon_stone,
    G + "icons/items/herb.png": icon_herb,
    G + "icons/items/pelt.png": icon_pelt,
    G + "icons/ui/mp.png": icon_mp,
    G + "icons/ui/xp.png": icon_xp,
    G + "vfx/slash.png": vfx_slash,
    G + "vfx/hit.png": vfx_hit,
    G + "vfx/nature.png": vfx_nature,
    G + "vfx/buff.png": vfx_buff,
    G + "vfx/lightning.png": vfx_lightning,
    G + "vfx/arcane.png": vfx_arcane,
    G + "vfx/holy.png": vfx_holy,
    G + "deco/forest/mushrooms.png": mushrooms,
    G + "icons/items/bone.png": icon_bone,
    G + "icons/items/sling.png": icon_sling,
    G + "weather/rain_1.png": lambda: rain(2, 8),
    G + "weather/rain_2.png": lambda: rain(2, 12),
    G + "weather/rain_3.png": lambda: rain(3, 16),
    G + "weather/dust_1.png": dust,
    G + "icons/ui/time_dawn.png": icon_time_dawn,
    G + "icons/ui/time_day.png": icon_time_day,
    G + "icons/ui/time_dusk.png": icon_time_dusk,
    G + "icons/ui/time_night.png": icon_time_night,
    G + "icons/ui/weather_clear.png": icon_weather_clear,
    G + "icons/ui/weather_wind.png": icon_weather_wind,
    G + "icons/ui/weather_rain.png": icon_weather_rain,
    G + "icons/ui/weather_snow.png": icon_weather_snow,
}
for _i, (_sz, _v) in enumerate([(2, 0), (2, 1), (3, 0), (3, 1), (5, 0), (5, 1)], 1):
    BY_PATH[G + f"weather/snow_{_i}.png"] = (lambda sz=_sz, v=_v: snow(sz, v))
for _n in range(4):
    for _f, _k in enumerate("ab"):
        BY_PATH[G + f"weather/leaf_{_n + 1}{_k}.png"] = (lambda n=_n, f=_f: leaf(n, f))
OUTLINED = {p for p in BY_PATH if "/icons/" in p}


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
