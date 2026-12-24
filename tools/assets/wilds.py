"""Nordpass und Moor ohne neue Generierung: schwarzes Moorwasser aus dem Seewasser und der
Bohlensteg aus dem Holz des Stadttors. Rezepte `bog_water` und `planks` (pipeline.py).
"""
import os

import numpy as np
from PIL import Image

import pipeline

GFX = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/gfx")
GATE = os.path.join(pipeline.SRC, "elevenlabs", "files", "town", "parts.png")


def bog_water(name, n):
    """Seewasser fast schwarz, die hellen Kämme nur noch als fahler Schimmer."""
    a = np.array(Image.open(os.path.join(GFX, "water", name + ".png")).convert("RGB"))
    lum = a.astype(np.float32) @ pipeline.LUM / 255
    lum = np.clip((lum - 0.3) / 0.6, 0, 1) ** 1.6
    out = np.array([11, 13, 12]) + lum[..., None] * np.array([44, 50, 40])
    img = Image.fromarray(out.astype(np.uint8), "RGB").convert("RGBA")
    return img.resize((n, n), Image.NEAREST)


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
