"""Erster Turm (docs/story.md): Tor geschlossen und offen aus einem gemalten Bild.

Vorlagen: build/asset_src/elevenlabs/files/tower/{tower,parts}.png. Maße in Vorlagen-Pixeln.
"""
import os

import numpy as np
from PIL import Image, ImageDraw

import pipeline

DIR = os.path.join(pipeline.SRC, "elevenlabs", "files", "tower")
SIZE = (222, 416)  # rund 112 px je Feld bei sprite_size 3.7
PAINTED = 333  # Höhe des gemalten Teils, darüber läuft das Mauerwerk ins Dunkle
DOOR = (384, 1010, 642, 1528)  # Eisenplatte samt Rundbogen
SLOT = (723, 1058, 746, 1364)
CROWN = 46  # oberste Zeilen (glatte Mauer), gespiegelt aneinandergesetzt: Rippen laufen weiter


def _passage():
    """Offener Durchgang: rechte Hälfte des gemalten Gangs gespiegelt (links stünde ein
    Holzflügel mit Ring), dazu die Eisenplatte des Tors nach innen geklappt."""
    sheet = Image.open(os.path.join(DIR, "parts.png")).convert("RGBA").crop((512, 500, 1024, 1024))
    box = sheet.getchannel("A").point(lambda v: 255 * (v > 128)).getbbox()
    gate = sheet.crop(box)
    half = gate.crop((gate.width // 2, 0, gate.width, gate.height))
    gate.paste(half.transpose(Image.FLIP_LEFT_RIGHT), (0, 0))
    gate.paste(half, (gate.width - half.width, 0))
    return gate.resize((DOOR[2] - DOOR[0], DOOR[3] - DOOR[1]), Image.LANCZOS)


def _open(img):
    w, h = DOOR[2] - DOOR[0], DOOR[3] - DOOR[1]
    leaf = img.crop(DOOR).resize((w // 5, h), Image.LANCZOS)
    shade = Image.new("RGBA", leaf.size, (0, 0, 0, 255))
    leaf = Image.blend(leaf, shade, 0.25)
    gate = _passage()
    cut = Image.new("L", leaf.size)  # Kante läuft nach hinten zu: oben und unten schräg
    ImageDraw.Draw(cut).polygon([(0, 0), (leaf.width, h // 6), (leaf.width, h * 11 // 12), (0, h)],
                                fill=255)
    gate.paste(leaf, (0, 0), cut)
    mask = Image.new("L", (w, h))
    d = ImageDraw.Draw(mask)
    d.ellipse([0, 0, w - 1, w * 0.9], fill=255)
    d.rectangle([0, w * 0.45, w - 1, h], fill=255)
    img.paste(gate.convert("RGB"), DOOR[:2], mask)
    # Stab und Lineal füllen die Fuge, in der Mitte die Nahtstelle
    d = ImageDraw.Draw(img)
    x0, y0, x1, y1 = SLOT
    d.rectangle([x0 + 5, y0 + 6, x1 - 3, y1 - 6], fill=(112, 118, 128, 255))
    d.rectangle([x0 + 5, y0 + 6, x0 + 10, y1 - 6], fill=(176, 184, 196, 255))
    d.rectangle([x0 + 5, (y0 + y1) // 2 - 3, x1 - 3, (y0 + y1) // 2 + 3], fill=(18, 19, 24, 255))


def tower(is_open=False):
    img = Image.open(os.path.join(DIR, "tower.png")).convert("RGBA")
    if is_open:
        _open(img)
    extra = round(img.height * (SIZE[1] / PAINTED - 1))
    full = Image.new("RGBA", (img.width, img.height + extra))
    crown = img.crop((0, 0, img.width, CROWN))
    for i in range(-(-extra // CROWN)):
        full.paste(crown if i % 2 else crown.transpose(Image.FLIP_TOP_BOTTOM),
                   (0, extra - (i + 1) * CROWN))
    full.alpha_composite(img, (0, extra))
    a = pipeline.shrink_painted(np.asarray(full).astype(np.float32), *SIZE)
    dark = np.clip(np.arange(SIZE[1]) / (SIZE[1] - PAINTED) * 0.75 + 0.25, 0, 1)
    a[..., :3] = a[..., :3] * dark[:, None, None]
    return pipeline.calm_rim(Image.fromarray(a, "RGBA"), 0.45)
