"""Waldtor der Stadt von außen, ohne neue Generierung: gate_view(), Rezept `town_gate` (pipeline.py).
Fernsicht der Stadt: horizon.py.
"""
import os

import numpy as np
from PIL import Image

DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/gfx/biomes/town")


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
