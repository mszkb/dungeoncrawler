"""Erzeugt die Wasser-Platzhalter (#81) in der Resurrect-64-Palette, kachelbar 64x64.

Eigenes Werk (CC0). Wird durch die Texturen der Assets-Session (Phase 4) ersetzt.
Aufruf: python3 tools/gen_water_placeholder.py
"""

import math
import random

from PIL import Image

N = 64


def rgb(h):
    return tuple(int(h[i : i + 2], 16) for i in (0, 2, 4))


def make(path, cols, hi, seed):
    random.seed(seed)
    im = Image.new("RGBA", (N, N))
    ph = [random.random() * 6.28 for _ in range(6)]
    for y in range(N):
        for x in range(N):
            u = 2 * math.pi * x / N
            v = 2 * math.pi * y / N
            w = (
                math.sin(u * 2 + math.sin(v + ph[0]) * 1.3 + ph[1]) * 0.5
                + math.sin(v * 3 + math.sin(u * 2 + ph[2]) * 0.9 + ph[3]) * 0.35
                + math.sin(u + v * 2 + ph[4]) * 0.25
            )
            w = (w + 1.1) / 2.2
            col = cols[min(len(cols) - 1, max(0, int(w * len(cols))))]
            if w > 0.93 or (w > 0.86 and (x + y) % 3 == 0):
                col = hi
            im.putpixel((x, y), rgb(col) + (255,))
    im.save(path)


make(
    "assets/gfx/placeholder/water.png",
    ["323353", "484a77", "4d65b4", "4d65b4", "484a77"],
    "4d9be6",
    3,
)
make(
    "assets/gfx/placeholder/water_shallow.png",
    ["0b5e65", "0b8a8f", "4d9be6", "0b8a8f"],
    "8fd3ff",
    7,
)
