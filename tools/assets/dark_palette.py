"""Erzeugt die dunklen Paletten aus den gemalten Bildern (#80), je 128 Farben mit einem fast
schwarzen Grundton: assets/palettes/monster-dark.hex, deco-dark.hex (NPC-Figuren, Deko)
interior-dark.hex (Keller, Gewölbe), town-dark.hex (Stadt), wilds-dark.hex (Pass, Moor),
ui-dark.hex (Porträts, Icons) und vfx-dark.hex (Effekte).
Nur nach neuen Bögen nötig, danach `pipeline.py build <Filter>`.
Aufruf: python3 tools/assets/dark_palette.py monster-dark|deco-dark|interior-dark|ui-dark|vfx-dark"""
import os
import sys

import numpy as np

import manifest
import pipeline
import recipes

COLORS = 128
BLACK = [4, 3, 5]


def cells(name):
    if name in ("interior-dark", "ui-dark", "vfx-dark", "tower-dark", "town-dark",
                "wilds-dark"):
        return
    if name == "monster-dark":
        for path, (sheet, grid, cell) in recipes.MONSTER_CELLS.items():
            size = manifest.MONSTER_SIZE.get(path.split("/")[1], 96)
            yield "monsters/" + sheet, cell, size, grid, {}
    else:
        for sheet, grid, cell, place in recipes.SCENE_CELLS.values():
            yield sheet, cell, 96, grid, place


def main(name):
    seen = []
    for sheet, cell, size, grid, place in cells(name):
        src = os.path.join(pipeline.SRC, "elevenlabs", "files", sheet + ".png")
        a = np.array(pipeline.painted_cell(src, cell, size, grid, **place))
        # je Figur jede Farbe nur einmal, damit seltene Töne (Moos, Runen, Blut) nicht untergehen
        seen.append(np.unique(a[a[..., 3] > 0][:, :3] // 6 * 6, axis=0))
    if name == "interior-dark":  # Keller und Gewölbe: ganze Flächen statt Figuren
        for spec in recipes.INTERIOR.values():
            a = np.array(pipeline.interior(spec, 128))
            seen.append(np.unique(a[a[..., 3] > 0][:, :3] // 6 * 6, axis=0))
    if name == "tower-dark":
        import tower  # noqa: PLC0415
        parts = os.path.join(pipeline.SRC, "elevenlabs", "files", "tower", "parts.png")
        imgs = [tower.tower(), tower.tower(True)]
        imgs += [pipeline.painted_cell(parts, c, 96, 2, **p)
                 for c, p in recipes.TOWER_PARTS.values()]
        imgs += [pipeline.interior(spec, 128) for spec in recipes.TOWER_INTERIOR.values()]
        for a in map(np.array, imgs):
            seen.append(np.unique(a[a[..., 3] > 0][:, :3] // 6 * 6, axis=0))
    if name == "town-dark":
        parts = os.path.join(pipeline.SRC, "elevenlabs", "files", "town", "parts.png")
        imgs = [pipeline.painted_cell(parts, c, 96, 3, **p) for c, p in recipes.TOWN_PARTS.values()]
        imgs += [pipeline.interior(spec, 128) for spec in recipes.TOWN_SURFACES.values()]
        for a in map(np.array, imgs):
            seen.append(np.unique(a[a[..., 3] > 0][:, :3] // 6 * 6, axis=0))
    if name == "wilds-dark":
        import wilds  # noqa: PLC0415
        sheet = os.path.join(pipeline.SRC, "elevenlabs", "files", "wilds", "creatures.png")
        imgs = [pipeline.painted_cell(sheet, c, n, 2) for c, n in set(recipes.WILD_PARTS.values())]
        imgs += [pipeline.interior(spec, 128) for spec in recipes.WILD_SURFACES.values()]
        imgs += [wilds.bog_water("water_1", 128), wilds.planks(128)]
        imgs += [wilds.ground(g, 128) for g in wilds.GROUNDS]
        for a in map(np.array, imgs):
            seen.append(np.unique(a[a[..., 3] > 0][:, :3] // 6 * 6, axis=0))
    if name == "ui-dark":
        for spec in recipes.RECIPES.values():
            kind = next((k for k in ("dark_portrait", "dark_icon") if k in spec), None)
            if kind:
                src = os.path.join(pipeline.SRC, "elevenlabs", "files", spec[kind].split(":")[1])
                make, n = ((pipeline.dark_portrait, 64) if kind == "dark_portrait"
                           else (pipeline.dark_icon, 24))
                a = np.array(make(src, spec["cell"], n, **spec.get("look", {})))
                seen.append(np.unique(a[a[..., 3] > 0][:, :3] // 6 * 6, axis=0))
    if name == "vfx-dark":
        for spec in recipes.RECIPES.values():
            if "effect" in spec:
                src = os.path.join(pipeline.SRC, "elevenlabs", "files", spec["effect"].split(":")[1])
                a = np.array(pipeline.effect_strip(src, spec["row"], 64, gain=spec["gain"]))
                seen.append(np.unique(a[a[..., 3] > 0][:, :3] // 6 * 6, axis=0))
    rng = np.random.default_rng(3)
    # jede Figur zählt gleich viel, egal wie groß sie ist
    def pick(s):
        if name != "ui-dark":
            return s[rng.choice(len(s), min(700, len(s)), replace=False)]
        # Porträts und Icons: kräftige Farben häufiger ziehen, sonst wird Violett zu Grau
        w = 1.0 + (np.ptp(s.astype(np.float32), axis=1) / 12) ** 2
        return s[rng.choice(len(s), min(400, len(s)), p=w / w.sum(), replace=False)]

    px = np.concatenate([pick(s) for s in seen])
    px = px.astype(np.float32)
    mid = px[rng.choice(len(px), COLORS - 1, replace=False)]
    for _ in range(30):
        near = ((px[:, None] - mid[None]) ** 2).sum(axis=-1).argmin(axis=1)
        for i in range(len(mid)):
            if (near == i).any():
                mid[i] = px[near == i].mean(axis=0)
    pal = np.unique(np.vstack([[BLACK], mid.round()]).astype(int), axis=0)
    pal = pal[np.argsort(pal @ np.array([0.3, 0.59, 0.11]))]
    out = os.path.join(pipeline.DARK_DIR, name + ".hex")
    with open(out, "w", encoding="ascii") as f:
        f.writelines("%02x%02x%02x\n" % tuple(c) for c in pal)
    print(len(pal), "Farben ->", out)


if __name__ == "__main__":
    main(sys.argv[1])
