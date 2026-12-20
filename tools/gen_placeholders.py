#!/usr/bin/env python3
"""Erzeugt Platzhalter-Texturen (64x64, Resurrect-64-Palette) für die drei Biome.

Lizenz der Ausgabe: CC0 (selbst generiert). Wird durch echte Assets (#11–#15) ersetzt.
Aufruf:  python3 tools/gen_placeholders.py   (benötigt Pillow)
"""
import os
import random

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PAL_FILE = os.path.join(ROOT, "assets/palettes/resurrect-64.hex")
OUT = os.path.join(ROOT, "assets/gfx/placeholder")
S = 64

PAL = [tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
       for h in (line.strip() for line in open(PAL_FILE)) if h]


def c(i, a=255):
    return PAL[i] + (a,)


def noise_fill(img, colors, seed, weights=None):
    rnd = random.Random(seed)
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            px[x, y] = c(rnd.choices(colors, weights)[0])


def bricks(seed, base, light, dark, mortar, bw=16, bh=8):
    img = Image.new("RGBA", (S, S))
    noise_fill(img, [base, base, light, dark], seed, [5, 3, 1, 1])
    d = ImageDraw.Draw(img)
    for row in range(S // bh):
        y = row * bh
        d.line([(0, y), (S, y)], fill=c(mortar))
        off = (bw // 2) if row % 2 else 0
        for x in range(-off, S, bw):
            d.line([(x, y), (x, y + bh - 1)], fill=c(mortar))
            d.line([(x + 1, y + 1), (x + bw - 2, y + 1)], fill=c(light))
    return img


def flagstones(seed, base, light, dark, gap):
    img = Image.new("RGBA", (S, S))
    noise_fill(img, [base, base, light, dark], seed, [6, 2, 1, 1])
    d = ImageDraw.Draw(img)
    for i in range(0, S, 16):
        d.line([(i, 0), (i, S)], fill=c(gap))
        d.line([(0, i), (S, i)], fill=c(gap))
    return img


def door(seed, wood, wood_l, wood_d, iron, frame):
    img = Image.new("RGBA", (S, S))
    noise_fill(img, [frame], seed)
    d = ImageDraw.Draw(img)
    d.rectangle([8, 6, 55, 63], fill=c(wood))
    for x in range(8, 56, 8):
        d.line([(x, 6), (x, 63)], fill=c(wood_d))
        d.line([(x + 1, 6), (x + 1, 63)], fill=c(wood_l))
    for y in (16, 48):
        d.rectangle([8, y, 55, y + 3], fill=c(iron))
    d.rectangle([46, 32, 49, 35], fill=c(iron))
    return img


def door_frame(base, light, dark):
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, S - 1, 5], fill=c(base))
    d.rectangle([0, 0, 7, S - 1], fill=c(base))
    d.rectangle([S - 8, 0, S - 1, S - 1], fill=c(base))
    d.line([(7, 6), (7, S - 1)], fill=c(dark))
    d.line([(S - 8, 6), (S - 8, S - 1)], fill=c(dark))
    d.line([(0, 0), (S - 1, 0)], fill=c(light))
    return img


def grate(bar, bar_l):
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for x in range(4, S, 10):
        d.rectangle([x, 0, x + 2, S - 1], fill=c(bar))
        d.line([(x, 0), (x, S - 1)], fill=c(bar_l))
    for y in (6, 30, 56):
        d.rectangle([0, y, S - 1, y + 2], fill=c(bar))
    return img


def stairs_down(base_img, dark):
    img = base_img.copy()
    d = ImageDraw.Draw(img)
    for i, y in enumerate(range(10, 56, 9)):
        d.rectangle([10, y, 53, y + 8], fill=c(dark if i % 2 else 0))
    return img


def hole(base_img):
    img = base_img.copy()
    d = ImageDraw.Draw(img)
    d.ellipse([10, 10, 53, 53], fill=c(0))
    return img


def rune(img, color):
    d = ImageDraw.Draw(img)
    d.line([(32, 18), (32, 46)], fill=c(color), width=2)
    d.line([(24, 24), (40, 40)], fill=c(color), width=2)
    d.line([(24, 40), (40, 24)], fill=c(color))
    return img


def trees(seed):
    img = Image.new("RGBA", (S, S))
    noise_fill(img, [29, 35, 36, 30], seed, [4, 3, 2, 1])
    d = ImageDraw.Draw(img)
    for x in (6, 30, 50):
        d.rectangle([x, 20, x + 7, S - 1], fill=c(24))
        d.line([(x, 20), (x, S - 1)], fill=c(25))
    rnd = random.Random(seed + 1)
    for _ in range(40):
        x, y = rnd.randrange(S), rnd.randrange(0, 30)
        d.point((x, y), fill=c(31))
    return img


def sprite_barrel():
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse([16, 20, 47, 63], fill=c(20))
    d.rectangle([16, 26, 47, 58], fill=c(20))
    for y in (28, 50):
        d.rectangle([16, y, 47, y + 2], fill=c(2))
    d.line([(24, 22), (24, 62)], fill=c(21))
    return img


def sprite_monster():
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    bone, shade = 8, 7
    d.ellipse([24, 4, 39, 19], fill=c(bone))
    d.rectangle([28, 12, 30, 14], fill=c(0))
    d.rectangle([33, 12, 35, 14], fill=c(0))
    d.rectangle([30, 20, 33, 44], fill=c(bone))
    for y in range(24, 40, 4):
        d.line([(22, y), (41, y)], fill=c(shade))
    d.line([(22, 22), (14, 40)], fill=c(bone), width=2)
    d.line([(41, 22), (49, 40)], fill=c(bone), width=2)
    d.line([(30, 44), (24, 63)], fill=c(bone), width=2)
    d.line([(33, 44), (39, 63)], fill=c(bone), width=2)
    return img


def sprite_sign():
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([16, 20, 47, 40], fill=c(24))
    d.rectangle([18, 22, 45, 38], fill=c(21))
    for y in (26, 30, 34):
        d.line([(21, y), (42, y)], fill=c(24))
    return img


def save(img, name):
    img.save(os.path.join(OUT, name))


def main():
    os.makedirs(OUT, exist_ok=True)
    # Palette als 64x1-Textur (für Palette-Shader)
    pal = Image.new("RGBA", (len(PAL), 1))
    for i in range(len(PAL)):
        pal.putpixel((i, 0), c(i))
    pal.save(os.path.join(ROOT, "assets/palettes/resurrect-64.png"))

    # Keller: Ziegel, grau/ocker
    floor = flagstones(2, 34, 2, 1, 0)
    ceil = flagstones(3, 1, 34, 0, 0)
    save(bricks(1, 3, 4, 5, 34), "cellar_wall.png")
    save(floor, "cellar_floor.png")
    save(ceil, "cellar_ceiling.png")
    save(door(4, 20, 21, 10, 2, 34), "cellar_door.png")
    save(door_frame(3, 4, 5), "cellar_door_open.png")
    save(grate(2, 7), "cellar_grate.png")
    save(stairs_down(floor, 1), "cellar_stairs_down.png")
    save(hole(ceil), "cellar_stairs_up.png")
    save(hole(floor), "cellar_pit.png")

    # Wald: Bäume/Hecken, Gras
    gfloor = flagstones(12, 35, 36, 29, 35)
    save(trees(11), "forest_wall.png")
    save(gfloor, "forest_floor.png")
    save(door(14, 24, 25, 0, 34, 29), "forest_door.png")
    save(door_frame(24, 25, 0), "forest_door_open.png")
    save(grate(24, 25), "forest_grate.png")
    save(stairs_down(gfloor, 24), "forest_stairs_down.png")
    save(hole(gfloor), "forest_pit.png")

    # Gewölbe: blau/violett, Runen
    vwall = bricks(21, 45, 46, 44, 0, bw=32, bh=16)
    vfloor = flagstones(22, 44, 45, 1, 0)
    vceil = flagstones(23, 44, 1, 0, 0)
    save(rune(vwall.copy(), 42), "vault_wall_rune.png")
    save(vwall, "vault_wall.png")
    save(vfloor, "vault_floor.png")
    save(vceil, "vault_ceiling.png")
    save(door(24, 45, 46, 44, 6, 0), "vault_door.png")
    save(door_frame(45, 46, 44), "vault_door_open.png")
    save(grate(6, 7), "vault_grate.png")
    save(stairs_down(vfloor, 44), "vault_stairs_down.png")
    save(hole(vceil), "vault_stairs_up.png")
    save(hole(vfloor), "vault_pit.png")

    save(sprite_barrel(), "barrel.png")
    save(sprite_monster(), "monster.png")
    save(sprite_sign(), "sign.png")


if __name__ == "__main__":
    main()
