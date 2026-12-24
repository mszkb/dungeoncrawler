"""Nordpass und Moor ohne neue Generierung: schwarzes Moorwasser aus dem Seewasser und der
Bohlensteg aus dem Holz des Stadttors. Dazu die Untergründe aller Karten
(GROUNDS). Rezepte `wilds` (pipeline.py).
"""
import os

import numpy as np
from PIL import Image

import pipeline

GFX = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/gfx")
GATE = os.path.join(pipeline.SRC, "elevenlabs", "files", "town", "parts.png")


def bog_water(name, n, base=(11, 13, 12), crest=(44, 50, 40)):
    """Seewasser fast schwarz, die hellen Kämme nur noch als fahler Schimmer (`crest`)."""
    a = np.array(Image.open(os.path.join(GFX, "water", name + ".png")).convert("RGB"))
    lum = a.astype(np.float32) @ pipeline.LUM / 255
    lum = np.clip((lum - 0.3) / 0.6, 0, 1) ** 1.6
    out = np.array(base) + lum[..., None] * np.array(crest)
    img = Image.fromarray(out.astype(np.uint8), "RGB").convert("RGBA")
    return img.resize((n, n), Image.NEAREST)


def river_water(name, n):
    """Fluss unter der Südbrücke: braun, mit hellen Kämmen."""
    return bog_water(name, n, (26, 25, 20), (104, 100, 84))


def foam(n):
    """Schaumstreifen auf schnellem Wasser, längs der Strömung (Ost-West), sonst durchsichtig."""
    rnd = np.random.default_rng(8)
    out = np.zeros((n, n, 4), np.uint8)
    for _ in range(26):
        y, x, long = rnd.uniform(4, n - 4), int(rnd.integers(0, n)), int(rnd.integers(14, 60))
        tone = rnd.choice([(150, 152, 140), (104, 106, 98), (72, 72, 64)])
        for i in range(long):
            if rnd.random() < 0.85 and 0 <= x + i < n:
                yy = int(np.clip(y + 2.5 * np.sin((x + i) * 0.09), 0, n - 1))
                out[yy:yy + (2 if 6 < i < long - 6 else 1), x + i] = (*tone, 255)
    return Image.fromarray(out, "RGBA")


# Untergründe aus den gemalten Flächen: Bogen, Feld, Raster, Helligkeit, Farbe (R, G, B), Kontrast
GROUNDS = {
    "earth": ("wilds/surfaces.png", 2, 2, 0.225, (1.18, 1.0, 0.76), 0.75),
    "mud": ("wilds/surfaces.png", 3, 2, 0.14, (1.15, 1.0, 0.8), 0.6),
    "grass": ("wilds/surfaces.png", 3, 2, 0.15, (0.85, 1.12, 0.62), 0.85),
    "rock": ("wilds/surfaces.png", 0, 2, 0.19, (1.0, 1.0, 1.0), 0.8),
    "rubble": ("wilds/surfaces.png", 2, 2, 0.21, (1.0, 1.0, 1.02), 1.0),
}


def ground(name, n):
    """Weiterer Untergrund (GROUNDS), kachelbar."""
    sheet, cell, grid, bright, color, contrast = GROUNDS[name]
    path = os.path.join(pipeline.SRC, "elevenlabs", "files", sheet)
    a = np.asarray(pipeline.surface_tile(path, cell, n, bright, grid)).astype(np.float32)
    rgb = a[..., :3]
    lum = (rgb @ pipeline.LUM)[..., None]
    soft = lum.mean() + (lum - lum.mean()) * contrast
    out = soft * (0.45 * rgb / np.maximum(lum, 1) + 0.55) * np.array(color)
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGB").convert("RGBA")


def planks(n):
    """Quer liegende Bohlen von oben, eine fehlt halb; dazwischen und am Rand durchsichtig."""
    door = pipeline.painted_cell(GATE, 0, 256, 3, fill=256).convert("RGB")
    wood = door.crop((56, 106, 200, 146)).rotate(90, expand=True).resize((n, n * 3), Image.LANCZOS)
    wood = np.asarray(wood).astype(np.float32)
    rnd = np.random.default_rng(5)
    out = np.zeros((n, n, 4), np.uint8)
    rows = 8
    h = n // rows
    for i in range(rows):
        left, right = rnd.integers(10, 19), n - rnd.integers(10, 19)
        if i == 5:
            right = n * 3 // 5
        y0 = i * h + 1
        part = wood[i * n // 3:i * n // 3 + h - 2] * rnd.uniform(0.75, 1.05)
        part[0] *= 1.25
        part[-2:] *= 0.45
        out[y0:y0 + h - 2, left:right, :3] = np.clip(part[:, left:right] * 0.8, 0, 255)
        out[y0:y0 + h - 2, left:right, 3] = 255
    return Image.fromarray(out, "RGBA")
