"""Mock-Ansicht Innenraum-W7-Spike: einfacher Raycaster (400×250, FOV 60°), Gang 1 breit.

Nur zur Vorschau (kein Renderer): python3 tools/assets/mock_interior.py cellar torch out.png
"""
import sys
import numpy as np
from PIL import Image

W, H, HOR = 400, 250, 125
F = 200 / np.tan(np.radians(30))
WALL_H, CAM_Y, DEPTH = 1.5, 0.6, 4.5


def load(p):
    return np.array(Image.open(p).convert("RGBA")).astype(np.float32)


def render(biome, light, out):
    base = f"assets/gfx/biomes/{biome}/"
    wall = load(base + "w7/wall.png")
    floor = load(base + "floor.png")
    ceil = load(base + "ceiling.png") if __import__("os").path.exists(base + "ceiling.png") else floor * 0.6
    u, v = np.meshgrid(np.arange(W) + 0.5, np.arange(H) + 0.5)
    dx, dy = (u - W / 2) / F, (HOR - v) / F
    big = 1e9
    with np.errstate(divide="ignore", invalid="ignore"):
        t_side = np.where(dx != 0, 0.5 / np.abs(dx), big)
        t_floor = np.where(dy < 0, -CAM_Y / dy, big)
        t_ceil = np.where(dy > 0, (WALL_H - CAM_Y) / dy, big)
    t_back = np.full_like(dx, DEPTH)
    t = np.minimum.reduce([t_side, t_floor, t_ceil, t_back])
    img = np.zeros((H, W, 4), np.float32)

    def tex(texarr, a, b, mask, scale=128):
        th, tw = texarr.shape[:2]
        ia = (np.floor(a * scale).astype(int)) % tw
        ib = (np.floor(b * scale).astype(int)) % th
        img[mask] = texarr[ib[mask], ia[mask]]

    y = CAM_Y + dy * t
    x = dx * t
    m = t == t_side
    tex(wall, t, WALL_H - y, m)
    m2 = (t == t_back) & ~m
    tex(wall, x + 0.5, WALL_H - y, m2)
    m3 = (t == t_floor) & ~m & ~m2
    tex(floor, x + 0.5, t, m3, 64)
    m4 = (t == t_ceil) & ~m & ~m2 & ~m3
    tex(ceil, x + 0.5, t, m4, 64)
    shade = np.clip(1.15 - t / 4.0, 0.15, 1.0)[..., None]
    tint = np.array([1.0, 0.85, 0.65]) if biome == "cellar" else np.array([0.75, 0.85, 1.05])
    img[..., :3] *= shade * tint
    canvas = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), "RGBA")

    def sprite(path, z, x0, x1, y0, y1, dark):
        sp = Image.open(path).convert("RGBA")
        sx0, sx1 = W / 2 + F * x0 / z, W / 2 + F * x1 / z
        sy0, sy1 = HOR - F * (y1 - CAM_Y) / z, HOR - F * (y0 - CAM_Y) / z
        w, h = max(1, round(sx1 - sx0)), max(1, round(sy1 - sy0))
        sp = sp.resize((w, h), Image.NEAREST)
        a = np.array(sp).astype(np.float32)
        a[..., :3] *= dark
        canvas.alpha_composite(Image.fromarray(a.clip(0, 255).astype(np.uint8)), (round(sx0), round(sy0)))

    # Wandleuchten an beiden Seitenwänden (vereinfacht frontal), dann Bogen quer zum Gang
    lp = base + f"w7/{light}.png"
    sprite(lp, 2.6, -0.5, -0.25, 0.75, 1.0, 0.75)
    sprite(lp, 2.6, 0.25, 0.5, 0.75, 1.0, 0.75)
    sprite(base + "w7/arch.png", 1.5, -0.5, 0.5, 0.0, 1.5, 0.95)
    canvas.convert("RGB").resize((W * 2, H * 2), Image.NEAREST).save(out)


if __name__ == "__main__":
    render(sys.argv[1], sys.argv[2], sys.argv[3])
