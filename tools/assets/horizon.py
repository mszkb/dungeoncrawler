"""Fernsicht je Himmelsrichtung, selbst gezeichnet (CC0): Stadt, Nordpass, Moor, Südbrücke.

    python3 tools/assets/horizon.py   -> assets/gfx/biomes/{town,pass,moor,bridge}/skyline.png

Ein Viertel der Breite je Richtung, von links Nord, Ost, Süd, West, am Rand nahtlos. Rot = Reihe
(wie far_silhouette.png: klein = nah und dunkel, groß = fern), Farben setzt backdrop_panorama.
Der Dom ist nur von der Stadt aus im Osten zu sehen, dort liegt er (docs/weltplan.md).
"""
import os

import numpy as np
from PIL import Image

GFX = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/gfx")
W, H, Q = 1600, 160, 400
X = np.arange(W)
GROUND = 24  # Höhe des Horizonts über der Unterkante


def waves(seed, sizes):
    """Nahtlose Wellenlinie um 0: sizes = [(Perioden über die Breite, Höhe in px)]."""
    rnd = np.random.default_rng(seed)
    return sum(a * np.sin(2 * np.pi * (X * n / W + rnd.random())) for n, a in sizes)


def peaks(seed, count, low, high):
    """Schroffe Bergkette: Dreiecke, dazu kleine Zacken; nahtlos."""
    rnd = np.random.default_rng(seed)
    out = np.zeros(W)
    for i in range(count):
        at, top = (i + rnd.uniform(0.1, 0.9)) * W / count, rnd.uniform(low, high)
        d = np.abs((X - at + W / 2) % W - W / 2)
        out = np.maximum(out, top - d * rnd.uniform(0.5, 0.85))
    return out + np.repeat(rnd.integers(-2, 3, W // 4), 4)


def side(quarter, soft=70):
    """1 im Blickfeld einer Richtung (0 = Nord), außerhalb weich auf 0."""
    d = np.abs((X - (quarter + 0.5) * Q + W / 2) % W - W / 2)
    return np.clip((Q / 2 + soft - d) / soft, 0, 1)


def fill(a, height, tone):
    """Fläche von der Unterkante bis `height` (px je Spalte)."""
    y = np.arange(H)[:, None]
    a[y >= H - np.round(height)[None]] = (tone, 0, 0, 255)


def trees(seed, height, sharp=True):
    """Kronenlinie: Spitzen (Tannen) oder Kuppen."""
    rnd = np.random.default_rng(seed)
    out, x = np.zeros(W), 0
    while x < W:
        w = min(int(rnd.integers(7, 17)), W - x)
        t = np.abs(np.linspace(-1, 1, w))
        out[x:x + w] = height * rnd.uniform(0.6, 1) * ((1 - t) if sharp else np.sqrt(1 - t * t * 0.9))
        x += w
    return out


def forest_line(tone, drop):
    """Kronenlinie einer Reihe aus dem Waldpanorama, um `drop` px gesenkt."""
    img = np.asarray(Image.open(os.path.join(GFX, "biomes/forest/w7/far_silhouette.png")).convert("RGBA"))
    row = (img[..., 3] > 0) & (img[..., 0] <= tone)
    return np.where(row.any(axis=0), H - row.argmax(axis=0), 0) - drop


def dom(a, center, height, tone):
    """Umriss des Doms aus dem Waldbild."""
    img = Image.open(os.path.join(GFX, "deco/forest/tower.png")).getchannel("A")
    img = img.crop(img.getbbox())
    img = img.resize((round(img.width * height / img.height), height), Image.BOX)
    m = np.asarray(img) > 110
    x, y = center - m.shape[1] // 2, H - GROUND - height
    a[y:y + height, x:x + m.shape[1]][m] = (tone, 0, 0, 255)


def bare_tree(a, x, base, size, tone, rnd):
    """Kahler Baum: Stamm und ein paar krumme Äste."""
    def limb(px, py, dx, dy, n, thick):
        for _ in range(n):
            px, py = px + dx + rnd.uniform(-0.5, 0.5), py + dy
            x0, y0 = int(px) % W, H - int(py)
            if 0 <= y0 < H:
                a[y0, [(x0 + k) % W for k in range(thick)]] = (tone, 0, 0, 255)
    limb(x, base, 0, 1, size, 2)
    for _ in range(5):
        limb(x, base + size * rnd.uniform(0.4, 0.95), rnd.choice([-1, 1]) * rnd.uniform(0.5, 1.2),
             rnd.uniform(0.3, 0.9), size // 3, 1)


def roofs(a, quarter, height, tone):
    """Stadt von außen: Mauer mit Zinnen, dahinter Giebel, keine Türme."""
    rnd = np.random.default_rng(9)
    line = np.zeros(W)
    x = quarter * Q + 40
    while x < (quarter + 1) * Q - 60:
        w = int(rnd.integers(26, 48))
        t = np.abs(np.linspace(-1, 1, w))
        line[x:x + w] = height + rnd.uniform(6, 16) + (1 - t) * rnd.uniform(8, 16)
        x += w
    fill(a, line, tone + 40)
    wall = np.zeros(W)
    wall[quarter * Q + 20:(quarter + 1) * Q - 20] = height
    fill(a, wall + 4 * (wall > 0) * (X // 5 % 2), tone)


def bridge(a, quarter, tone):
    """Brücke über den Fluss, die Mitte fehlt."""
    mid = quarter * Q + Q // 2
    for x in range(mid - 120, mid + 121):
        d = abs(x - mid)
        if d < 26 + (x % 5):
            continue
        arch = abs((d - 26) % 44 - 22)
        bottom = GROUND + (13 if arch < 17 else 0)
        a[H - GROUND - 18:H - bottom, x] = (tone, 0, 0, 255)


def town():
    a = np.zeros((H, W, 4), np.uint8)
    n, e, s, w = (side(i) for i in range(4))
    fill(a, GROUND + n * peaks(3, 17, 62, 112), 235)
    fill(a, GROUND + n * peaks(4, 23, 34, 74), 185)
    fill(a, GROUND + w * (30 + waves(5, [(5, 9), (9, 5)])), 215)
    fill(a, GROUND + w * (14 + waves(6, [(7, 7), (13, 3)])) + 3, 150)
    fill(a, GROUND + e * (forest_line(205, 34) - GROUND), 205)
    dom(a, Q + Q // 2 + 24, 122, 150)
    fill(a, GROUND + e * (forest_line(105, 28) - GROUND), 105)
    fill(a, GROUND + s * (8 + waves(11, [(6, 3)])), 215)
    river = (s > 0.99)
    a[H - GROUND - 5:H - GROUND + 6, river] = (255, 0, 0, 255)
    bridge(a, 2, 130)
    fill(a, GROUND - 5 + np.where(river, 0, 5) + trees(12, 4) * (1 - s), 105)
    return a


def mountains():
    a = np.zeros((H, W, 4), np.uint8)
    s = side(2)
    fill(a, GROUND + (1 - 0.8 * s) * peaks(21, 19, 74, 122), 240)
    fill(a, GROUND + (1 - 0.8 * s) * peaks(22, 25, 44, 86), 195)
    fill(a, GROUND + (1 - s) * peaks(23, 34, 14, 42) + s * 3, 120)
    roofs(a, 2, GROUND + 10, 130)
    return a


def river():
    """Von der Südbrücke: Fluss nach Osten und Westen, Hügel am anderen Ufer."""
    a = np.zeros((H, W, 4), np.uint8)
    e, s, w = (side(i) for i in (1, 2, 3))
    fill(a, GROUND + side(0) * peaks(3, 17, 40, 74), 240)
    fill(a, GROUND + s * (30 + waves(41, [(5, 9), (9, 5)])) + (e + w) * 9, 220)
    fill(a, GROUND + s * (15 + waves(42, [(7, 6), (13, 3)])) + trees(43, 7) * (e + w).clip(0, 1), 160)
    fill(a, GROUND + s * (5 + trees(44, 9)), 110)
    return a


def moor():
    a = np.zeros((H, W, 4), np.uint8)
    n = side(0)
    rnd = np.random.default_rng(31)
    fill(a, GROUND + 9 + waves(32, [(5, 3), (11, 2)]) + trees(33, 4, False), 235)
    fill(a, GROUND + n * peaks(3, 17, 40, 74), 240)
    roofs(a, 0, GROUND + 22, 150)
    for i in range(34):
        x = int((i + rnd.random()) * W / 34)
        if n[x] < 0.5:
            far = i % 3 > 0
            bare_tree(a, x, GROUND + 2, int(rnd.integers(12, 24) if far else rnd.integers(26, 44)),
                      200 if far else 120, rnd)
    fill(a, GROUND + 1 + waves(34, [(9, 2), (17, 1)]) + trees(35, 5), 110)
    return a


if __name__ == "__main__":
    for name, make in {"town": town, "pass": mountains, "moor": moor, "bridge": river}.items():
        Image.fromarray(make(), "RGBA").save(os.path.join(GFX, "biomes", name, "skyline.png"))
