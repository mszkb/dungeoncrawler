"""Erster Turm, der Kölner Dom (docs/story.md): Tor zu und offen aus einem gemalten Bild.

Vorlagen: build/asset_src/elevenlabs/files/tower/{dom,parts}.png. Maße in Vorlagen-Pixeln.
"""
import os

import numpy as np
from PIL import Image, ImageDraw

import pipeline

DIR = os.path.join(pipeline.SRC, "elevenlabs", "files", "tower")
SIZE = (280, 416)  # rund 141 px je Feld bei sprite_size 2.95
GROUND = 1520  # Unterkante des Bauwerks
DOOR = (429, 1142, 590, GROUND)  # Eisenplatte samt Spitzbogen
SPRING = 108  # Höhe des Spitzbogens über dem geraden Teil
SLOT = (695, 1246, 710, 1420)
LIGHT = 1.35  # Ruß bleibt dunkel, hebt sich aber von den Bäumen ab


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
    radius = (SPRING ** 2 + (w / 2) ** 2) / w
    for y in range(h):
        half = w / 2
        if y < SPRING:
            half += (radius ** 2 - (SPRING - y) ** 2) ** 0.5 - radius
        d.line([(w / 2 - half, y), (w / 2 + half, y)], fill=255)
    inside = Image.new("RGBA", (w, h), (4, 3, 5, 255))
    inside.alpha_composite(gate)
    img.paste(inside, DOOR[:2], mask)
    # Stab und Lineal füllen die Fuge, in der Mitte die Nahtstelle
    d = ImageDraw.Draw(img)
    x0, y0, x1, y1 = SLOT
    d.rectangle([x0 + 2, y0 + 8, x1 - 2, y1 - 8], fill=(112, 118, 128, 255))
    d.rectangle([x0 + 2, y0 + 8, x0 + 6, y1 - 8], fill=(176, 184, 196, 255))
    d.rectangle([x0 + 2, (y0 + y1) // 2 - 3, x1 - 2, (y0 + y1) // 2 + 3], fill=(18, 19, 24, 255))


def tower(is_open=False):
    img = Image.open(os.path.join(DIR, "dom.png")).convert("RGBA")
    if is_open:
        _open(img)
    img = img.crop((0, 0, img.width, GROUND))
    out = pipeline.shrink_painted(np.asarray(img).astype(np.float32), *SIZE)
    out[..., :3] = np.clip(out[..., :3] * LIGHT, 0, 255)
    return pipeline.calm_rim(Image.fromarray(out, "RGBA"), 0.45)
