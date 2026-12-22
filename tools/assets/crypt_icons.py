#!/usr/bin/env python3
"""Item-Icons der Gruft (Paket A): Umfärbungen vorhandener Icons mit Resurrect 64.

Aufruf im Projektverzeichnis: python3 tools/assets/crypt_icons.py
Der dunkle Umriss bleibt, die übrigen Farben werden nach Helligkeit auf eine
Farbrampe (dunkel nach hell) gelegt. Alpha und Form bleiben unverändert.
"""
from pathlib import Path

from PIL import Image

ICONS = Path("assets/gfx/icons/items")
OUTLINE_MAX = 60  # Helligkeit, bis zu der ein Pixel als Umriss gilt
PATINA = ["0b5e65", "0b8a8f", "30e1b9", "8ff8e2"]
BRONZE = ["4c3e24", "676633", "a2a947", "d5e04b"]
# Ziel: (Vorlage, Rampe)
RECIPES = {
    "crypt_mace": ("mace", PATINA),
    "crypt_key": ("rusty_key", BRONZE),
    "crypt_ring": ("ring_vigor", PATINA),
}


def luminance(c):
    return 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]


def recolor(src, ramp):
    img = Image.open(src).convert("RGBA")
    colors = [tuple(bytes.fromhex(h)) for h in ramp]
    px = img.load()
    lums = [luminance(c) for _, c in img.getcolors() if c[3] and luminance(c) > OUTLINE_MAX]
    low, high = min(lums), max(lums)
    for y in range(img.height):
        for x in range(img.width):
            c = px[x, y]
            if not c[3] or luminance(c) <= OUTLINE_MAX:
                continue
            t = (luminance(c) - low) / max(1.0, high - low)
            px[x, y] = colors[min(len(colors) - 1, int(t * len(colors)))] + (255,)
    return img


if __name__ == "__main__":
    for name, (source, ramp) in RECIPES.items():
        recolor(ICONS / f"{source}.png", ramp).save(ICONS / f"{name}.png")
        print("saved", name)
