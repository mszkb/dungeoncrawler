"""Ferne Waldsilhouette für das Panorama (Test, Paket Fernsicht), ohne neue KI-Bilder:
Umrisse der vorhandenen Bäume in drei Reihen, 1600×160, horizontal nahtlos.
Rot = Reihe (0 = nah/dunkel … 255 = fern/hell); die Farbe macht der Shader je Tageszeit.
Aufruf: python3 tools/assets/far_forest.py"""
import os
import random

import numpy as np
from PIL import Image

W7 = os.path.join(os.path.dirname(__file__), "../../assets/gfx/biomes/forest/w7/")
W, H = 1600, 160


def main():
    rnd = random.Random(7)
    trees = [Image.open(W7 + f"tree_{i}.png").convert("RGBA").getchannel("A") for i in range(1, 9)]
    trees = [t.crop(t.getbbox()) for t in trees]
    out = np.zeros((H, W, 4), np.uint8)
    # Zwei Reihen, vor allem Nadelbäume, dicht und unregelmäßig, kein Baum als Blickfang
    conifers = [t for t in trees if t.width < 0.62 * t.height] or trees
    for tone, foot, low, high, step in [(205, 26, 62, 80, 9), (105, 6, 46, 66, 12)]:
        x = 0
        drift = 0.0
        while x < W:
            t = rnd.choice(conifers if rnd.random() < 0.8 else trees)
            drift += rnd.uniform(-0.3, 0.3) - drift * 0.1
            h = int(min(high, max(low, (low + high) / 2 + drift * 14 + rnd.randint(-5, 5))))
            w = max(6, round(t.width * h / t.height))
            m = np.array(t.resize((w, h), Image.LANCZOS)) > 100
            y0 = H - foot - h
            for dy in range(h):
                xs = (np.nonzero(m[dy])[0] + x) % W
                out[y0 + dy, xs] = [tone, 0, 0, 255]
            x += step + rnd.randint(-5, 6)
        out[H - foot - low // 2:, :] = [tone, 0, 0, 255]
        for _ in range(2):  # kleine Himmelslöcher in den Kronen schließen
            a = (out[..., 3] > 0).astype(int)
            n = sum(np.roll(np.roll(a, i, 0), j, 1) for i in (-1, 0, 1) for j in (-1, 0, 1)) - a
            out[(a == 0) & (n >= 6)] = [tone, 0, 0, 255]
    Image.fromarray(out, "RGBA").save(W7 + "far_silhouette.png")


if __name__ == "__main__":
    main()
