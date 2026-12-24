#!/usr/bin/env python3
"""Asset-Pipeline (Issue #10): Quell-Assets -> Projektformat.

Schritte je Rezept (tools/assets/recipes.py):
  laden (Paket-Datei, optional Sheet-Zelle/Ausschnitt) -> Ebenen kombinieren ->
  skalieren (ganzzahlig Nearest hoch, Mehrheits-Filter runter, KI-Bilder: Box-Filter) -> Farbe (Hue/Tint) ->
  Alpha hart (0/255) -> Palette Resurrect 64 -> Outline -> PNG an Manifest-Pfad.

Fehlende Manifest-Einträge werden durch selbst erzeugte Grafiken (selfmade.py, CC0)
bzw. beschriftete Platzhalter gefüllt, damit jeder Pfad aus docs/assets.md existiert.

Aufrufe:
  python3 -I tools/assets/fetch_packs.py          # Quellen laden (build/asset_src)
  python3 -I tools/assets/pipeline.py build       # alle Rezepte bauen
  python3 -I tools/assets/pipeline.py build monsters   # nur Pfade mit "monsters"
  python3 -I tools/assets/pipeline.py quantize in.png out.png [--size 64]  # Einzeldatei
  python3 -I tools/assets/pipeline.py sheet out.png      # Kontaktbogen aller Grafiken
"""
import colorsys
import functools
import json
import os
import sys

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
SRC = os.path.join(ROOT, "build", "asset_src")
PAL_FILE = os.path.join(ROOT, "assets", "palettes", "resurrect-64.hex")

PAL = np.array([[int(h[i:i + 2], 16) for i in (0, 2, 4)]
                for h in (line.strip() for line in open(PAL_FILE)) if h], dtype=np.int32)
DARK_DIR = os.path.join(ROOT, "assets", "palettes")  # monster-dark.hex, deco-dark.hex
OUTLINE = 0  # Palette-Index des "Schwarz" (#2e222f)


def pal(i, a=255):
    return tuple(int(v) for v in PAL[i]) + (a,)


def res_to_fs(path):
    return os.path.join(ROOT, path.replace("res://", ""))


# --------------------------------------------------------------------------- Grundlagen

def harden_alpha(img, threshold=128):
    a = np.array(img)
    a[..., 3] = np.where(a[..., 3] >= threshold, 255, 0)
    a[a[..., 3] == 0] = 0
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def quantize(img, palette=PAL):
    """Jede deckende Farbe -> nächste Palettenfarbe ("redmean"-gewichtetes RGB)."""
    a = np.array(harden_alpha(img)).astype(np.int32)
    rgb = a[..., :3].reshape(-1, 1, 3)
    p = palette.reshape(1, -1, 3)
    rmean = (rgb[..., 0] + p[..., 0]) / 2.0
    d = rgb - p
    dist = ((512 + rmean) * d[..., 0] ** 2) / 256 + 4 * d[..., 1] ** 2 \
        + ((767 - rmean) * d[..., 2] ** 2) / 256
    idx = dist.argmin(axis=1)
    out = palette[idx].reshape(a.shape[0], a.shape[1], 3)
    a[..., :3] = np.where(a[..., 3:4] > 0, out, 0)
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def scale_int(img, factor):
    return img.resize((img.width * factor, img.height * factor), Image.NEAREST)


def downscale_majority(img, factor):
    """Verkleinert um ganzzahligen Faktor; pro Block häufigste deckende Farbe."""
    a = np.array(img)
    h, w = a.shape[0] // factor, a.shape[1] // factor
    out = np.zeros((h, w, 4), np.uint8)
    for y in range(h):
        for x in range(w):
            blk = a[y * factor:(y + 1) * factor, x * factor:(x + 1) * factor].reshape(-1, 4)
            opaque = blk[blk[:, 3] >= 128]
            if len(opaque) * 2 < len(blk):
                continue
            cols, counts = np.unique(opaque[:, :3], axis=0, return_counts=True)
            if counts.max() == 1:  # alle verschieden -> Mittelwert
                out[y, x, :3] = opaque[:, :3].mean(axis=0)
            else:
                out[y, x, :3] = cols[counts.argmax()]
            out[y, x, 3] = 255
    return Image.fromarray(out, "RGBA")


def fit(img, size):
    """Bringt img auf size (w, h): ganzzahlig skalieren, dann zentriert/unten einpassen."""
    tw, th = size
    if img.width == tw and img.height == th:
        return img
    if img.width < tw and tw % img.width == 0 and th % img.height == 0 \
            and tw // img.width == th // img.height:
        return scale_int(img, tw // img.width)
    if img.width > tw and img.width % tw == 0 and img.height % th == 0 \
            and img.width // tw == img.height // th:
        return downscale_majority(img, img.width // tw)
    # sonst: größte ganzzahlige Skalierung, die passt, unten mittig platzieren
    f = max(1, min(tw // img.width, th // img.height))
    if f > 1:
        img = scale_int(img, f)
    if img.width > tw or img.height > th:
        img = img.copy()
        img.thumbnail((tw, th), Image.NEAREST)
    canvas = Image.new("RGBA", (tw, th))
    canvas.alpha_composite(img, ((tw - img.width) // 2, th - img.height))
    return canvas


def add_outline(img, index=OUTLINE):
    a = np.array(img)
    alpha = a[..., 3] > 0
    grow = np.zeros_like(alpha)
    grow[1:, :] |= alpha[:-1, :]
    grow[:-1, :] |= alpha[1:, :]
    grow[:, 1:] |= alpha[:, :-1]
    grow[:, :-1] |= alpha[:, 1:]
    ring = grow & ~alpha
    a[ring] = pal(index)
    return Image.fromarray(a, "RGBA")


def hue_shift(img, degrees, sat=1.0, val=1.0):
    a = np.array(img).astype(np.float32) / 255.0
    out = a.copy()
    h, w = a.shape[:2]
    for y in range(h):
        for x in range(w):
            if a[y, x, 3] == 0:
                continue
            hh, ss, vv = colorsys.rgb_to_hsv(*a[y, x, :3])
            r, g, b = colorsys.hsv_to_rgb((hh + degrees / 360.0) % 1.0, min(1, ss * sat),
                                          min(1, vv * val))
            out[y, x, :3] = (r, g, b)
    return Image.fromarray((out * 255).astype(np.uint8), "RGBA")


def tint(img, light, dark=OUTLINE):
    """Graustufen/weiße Silhouetten einfärben: Helligkeit -> Verlauf dark..light."""
    a = np.array(img).astype(np.float32)
    lum = (a[..., 0] * 0.3 + a[..., 1] * 0.59 + a[..., 2] * 0.11) / 255.0
    lo, hi = np.array(PAL[dark], np.float32), np.array(PAL[light], np.float32)
    rgb = lo + (hi - lo) * lum[..., None]
    a[..., :3] = rgb
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def seam_blend(img, band):
    """Gleicht linken und rechten Rand an: in einem Band der Breite `band` je Seite wird
    jede Spalte mit der Spalte vom gegenüberliegenden Rand gemischt (am Rand 50/50,
    zur Mitte hin auslaufend), damit die Kachel horizontal ohne harte Naht anschließt."""
    a = np.array(img).astype(np.float32)
    w = a.shape[1]
    out = a.copy()
    for i in range(band):
        t = 0.5 * (1.0 - i / band)  # Anteil der Gegenseite
        left, right = a[:, i], a[:, w - 1 - i]
        out[:, i] = left * (1 - t) + right * t
        out[:, w - 1 - i] = right * (1 - t) + left * t
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGBA")


def seam_error(img):
    """Mittlerer Farbabstand zwischen letzter und erster Spalte bzw. Zeile (Kachelnaht)."""
    a = np.array(img.convert("RGB")).astype(np.int32)
    return (float(np.abs(a[:, 0] - a[:, -1]).mean()), float(np.abs(a[0] - a[-1]).mean()))


def auto_levels(img, target=0.5, max_gain=2.2):
    """Dunkle Texturen aufhellen (Renderer dunkelt ab): Helligkeit multiplikativ so
    anheben, dass der Mittelwert ~target erreicht (Farbton bleibt, kein Spreizen)."""
    a = np.array(img).astype(np.float32)
    mask = a[..., 3] > 0
    if not mask.any():
        return img
    lum = (a[..., 0] * 0.3 + a[..., 1] * 0.59 + a[..., 2] * 0.11)[mask].mean() / 255.0
    gain = min(max_gain, target / max(lum, 0.01))
    if gain <= 1.0:
        return img
    a[..., :3] = np.clip(a[..., :3] * gain, 0, 255)
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def make_transparent_rect(img, rect):
    a = np.array(img)
    x, y, w, h = rect
    a[y:y + h, x:x + w] = 0
    return Image.fromarray(a, "RGBA")


def portrait(img, size=32, bg=None, head=16):
    """Kopf-/Schulterausschnitt eines Sprites (oben, horizontal am Schwerpunkt)."""
    a = np.array(img)
    ys, xs = np.nonzero(a[..., 3])
    top = ys.min()
    rows = a[top:top + head // 2, :, 3] > 0
    cx = int(round(np.nonzero(rows)[1].mean()))
    x0 = max(0, min(img.width - head, cx - head // 2))
    y0 = max(0, top - 1)
    crop = img.crop((x0, y0, x0 + head, y0 + head))
    f = max(1, size // head)
    crop = scale_int(crop, f)
    canvas = Image.new("RGBA", (size, size), pal(bg) if bg is not None else (0, 0, 0, 0))
    canvas.alpha_composite(crop, ((size - crop.width) // 2, size - crop.height))
    return canvas


# --------------------------------------------------------------------------- Rezepte

def load_src(spec):
    """spec: "paket:pfad/datei.png" oder dict mit src, grid=[col,row,cell], crop."""
    if isinstance(spec, str):
        spec = {"src": spec}
    pack, rel = spec["src"].split(":", 1)
    if pack == "self":
        import selfmade  # noqa: PLC0415 (lokales Modul)
        img = selfmade.make(rel)
    elif pack == "out":  # bereits gebaute Projektdatei
        img = Image.open(res_to_fs(rel)).convert("RGBA")
    else:
        img = Image.open(os.path.join(SRC, pack, "files", rel)).convert("RGBA")
    if "grid" in spec:
        c, r, cell = spec["grid"]
        img = img.crop((c * cell, r * cell, c * cell + cell, r * cell + cell))
    if "crop" in spec:
        x, y, w, h = spec["crop"]
        img = img.crop((x, y, x + w, y + h))
    if "box" in spec:  # große Quelle (z. B. KI-Bild 1024²) gemittelt auf n×n bzw. [w, h]
        n = spec["box"]
        img = img.resize(tuple(n) if isinstance(n, (list, tuple)) else (n, n), Image.BOX)
    if "median" in spec:  # Pixelrauschen (z. B. nach Box-Verkleinerung) glätten
        img = img.filter(ImageFilter.MedianFilter(spec["median"]))
    if "seam_x" in spec:  # nur links/rechts (z. B. Panorama)
        img = seam_blend(img, spec["seam_x"])
    if "seam" in spec:  # Kachelnähte links/rechts und oben/unten weich angleichen
        img = seam_blend(img, spec["seam"])
        img = seam_blend(img.transpose(Image.TRANSPOSE), spec["seam"]).transpose(Image.TRANSPOSE)
    if "edgefix" in spec:  # helle Rahmenpixel durch innere Pixel ersetzen (Kachelnähte)
        n = spec["edgefix"]
        a = np.array(img)
        a[:n, :] = a[n:2 * n, :][::-1]
        a[-n:, :] = a[-2 * n:-n, :][::-1]
        a[:, :n] = a[:, n:2 * n][:, ::-1]
        a[:, -n:] = a[:, -2 * n:-n][:, ::-1]
        img = Image.fromarray(a, "RGBA")
    if "flip" in spec:
        img = img.transpose(Image.FLIP_LEFT_RIGHT)
    if "offset" in spec:
        img = img.transform(img.size, Image.AFFINE,
                            (1, 0, -spec["offset"][0], 0, 1, -spec["offset"][1]))
    if "hue" in spec:
        img = hue_shift(img, spec["hue"], spec.get("sat", 1.0), spec.get("val", 1.0))
    if "tint" in spec:
        img = tint(img, spec["tint"], spec.get("tint_dark", OUTLINE))
    return img


def split_parts(img, n):
    """Zerlegt ein Bild mit n nebeneinander freigestellten Objekten (Alpha hart) an den
    breitesten vollständig transparenten Spaltenlücken; liefert n Ausschnitte von links."""
    cols = np.array(img)[..., 3].max(axis=0) > 0
    runs, x = [], 0
    while x < len(cols):  # Lücken (transparente Spaltenfolgen) zwischen Inhalt sammeln
        if not cols[x]:
            s = x
            while x < len(cols) and not cols[x]:
                x += 1
            if s > 0 and x < len(cols):
                runs.append((x - s, s, x))
        else:
            x += 1
    cuts = sorted(r[1] + (r[2] - r[1]) // 2 for r in sorted(runs, reverse=True)[:n - 1])
    if len(cuts) != n - 1:
        raise ValueError(f"nur {len(cuts) + 1} Teile gefunden, erwartet {n}")
    edges = [0] + cuts + [img.width]
    return [img.crop((edges[i], 0, edges[i + 1], img.height)) for i in range(n)]


def ai_sprite(src_path, w, h, threshold=160, part=None, parts=3, fill=1.0):
    """Freigestelltes KI-Bild (RGBA, weicher Rand) -> Sprite w×h: Alpha hart bei `threshold`,
    ggf. Teil `part` von `parts` nebeneinander liegenden Objekten, auf den Inhalt zuschneiden,
    premultipliziert per Box-Filter verkleinern (kein heller Lichthof), unten mittig
    einpassen, Alpha erneut hart. `fill` < 1 verkleinert den Inhalt auf diesen Anteil des
    Rahmens (Anker bleibt unten mittig)."""
    img = Image.open(src_path).convert("RGBA")
    a = np.array(img)
    a[..., 3] = np.where(a[..., 3] >= threshold, 255, 0)
    a[a[..., 3] == 0] = 0
    img = Image.fromarray(a, "RGBA")
    ref = None
    if part is not None:  # alle Teile mit gleichem Maßstab: Größenunterschiede bleiben erhalten
        pieces = [p.crop(p.getbbox()) for p in split_parts(img, parts)]
        ref = (max(p.width for p in pieces), max(p.height for p in pieces))
        img = pieces[part]
    img = img.crop(img.getbbox())
    rw, rh = ref if ref else (img.width, img.height)
    f = min(w / rw, h / rh) * fill
    sw, sh = max(1, round(img.width * f)), max(1, round(img.height * f))
    arr = np.array(img).astype(np.float32)
    al = arr[..., 3:4] / 255.0
    pm = np.concatenate([arr[..., :3] * al, arr[..., 3:4]], -1).astype(np.uint8)
    sm = np.array(Image.fromarray(pm, "RGBA").resize((sw, sh), Image.BOX)).astype(np.float32)
    a2 = sm[..., 3:4] / 255.0
    rgb = np.where(a2 > 0, sm[..., :3] / np.maximum(a2, 1e-3), 0)
    sm = np.concatenate([np.clip(rgb, 0, 255), sm[..., 3:4]], -1).astype(np.uint8)
    small = harden_alpha(Image.fromarray(sm, "RGBA"), 128)
    small = small.crop(small.getbbox())  # nach dem Verkleinern erneut zuschneiden: Anker exakt unten
    out = Image.new("RGBA", (w, h))
    out.alpha_composite(small, ((w - small.width) // 2, h - small.height))
    return out


def _premul(a):
    a = a.astype(np.float32)
    al = a[..., 3:4] / 255.0
    return np.concatenate([a[..., :3] * al, a[..., 3:4]], -1)


def _unpremul(pm):
    al = pm[..., 3:4] / 255.0
    rgb = np.where(al > 0, pm[..., :3] / np.maximum(al, 1e-3), 0)
    return Image.fromarray(np.clip(np.concatenate([rgb, pm[..., 3:4]], -1), 0, 255)
                           .astype(np.uint8), "RGBA")


def panorama(src_path, w, h, tiles=1, rows=1, anchor="bottom", seam=24, threshold=160):
    """Freigestelltes KI-Band (z. B. Baumlinie, Wolken) -> nahtloses Panorama w×h mit hartem
    Alpha: Inhalt vertikal zuschneiden, optional in `rows` Zeilenbänder teilen und
    nebeneinanderlegen, `tiles`-mal wiederholen, premultipliziert per Box-Filter auf Breite w
    verkleinern, Ränder links/rechts angleichen und unten bzw. mittig einpassen."""
    img = Image.open(src_path).convert("RGBA")
    a = np.array(img)
    a[..., 3] = np.where(a[..., 3] >= threshold, 255, 0)
    a[a[..., 3] == 0] = 0
    ys = np.where(a[..., 3].max(axis=1) > 0)[0]
    a = a[ys[0]:ys[-1] + 1]
    if rows > 1:
        bands = np.array_split(a, rows, axis=0)
        bh = max(b.shape[0] for b in bands)
        a = np.concatenate([np.pad(b, ((bh - b.shape[0], 0), (0, 0), (0, 0))) for b in bands], 1)
    a = np.concatenate([a] * tiles, 1)
    sh = max(1, round(a.shape[0] * w / a.shape[1]))
    if sh > h:
        raise ValueError(f"Panorama zu hoch: {sh} > {h} (tiles/rows erhöhen)")
    pm = _premul(a)
    pm = np.array(Image.fromarray(pm.astype(np.uint8), "RGBA").resize((w, sh), Image.BOX))
    pm = np.array(seam_blend(Image.fromarray(pm, "RGBA"), seam)).astype(np.float32)
    small = harden_alpha(_unpremul(pm), 128)
    out = Image.new("RGBA", (w, h))
    out.alpha_composite(small, (0, h - sh if anchor == "bottom" else (h - sh) // 2))
    return out


def blobs(mask):
    """Zusammenhängende Flächen (4er-Nachbarschaft) einer Bool-Maske -> (Labelbild, Boxen
    (x0, y0, x1, y1) je Label 1..n), ohne scipy."""
    h, w = mask.shape
    label = np.zeros(mask.shape, np.int32)
    boxes = []
    for y0, x0 in zip(*np.nonzero(mask)):
        if label[y0, x0]:
            continue
        n = len(boxes) + 1
        stack, bb = [(y0, x0)], [x0, y0, x0, y0]
        label[y0, x0] = n
        while stack:
            y, x = stack.pop()
            bb = [min(bb[0], x), min(bb[1], y), max(bb[2], x), max(bb[3], y)]
            for ny, nx in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)):
                if 0 <= ny < h and 0 <= nx < w and mask[ny, nx] and not label[ny, nx]:
                    label[ny, nx] = n
                    stack.append((ny, nx))
        boxes.append((bb[0], bb[1], bb[2] + 1, bb[3] + 1))
    return label, boxes


def cloud_band(src_path, w, h, scale=0.28, min_px=10, threshold=160, seed=7):
    """Freigestellte KI-Wolken -> nahtloses Band w×h: einzelne Wolken herauslösen, mit gleichem
    Maßstab verkleinern, mit Lücken nebeneinanderlegen (Lücke auch an der Naht, daher nahtlos)
    und vertikal leicht versetzt einpassen."""
    img = Image.open(src_path).convert("RGBA")
    a = np.array(img)
    a[..., 3] = np.where(a[..., 3] >= threshold, 255, 0)
    a[a[..., 3] == 0] = 0
    q = 4  # Flächensuche auf grobem Raster
    m = a[..., 3].reshape(a.shape[0] // q, q, a.shape[1] // q, q).max(axis=(1, 3)) > 0
    label, boxes = blobs(m)
    full = np.repeat(np.repeat(label, q, 0), q, 1)
    pieces = []
    for n, (x0, y0, x1, y1) in sorted(enumerate(boxes, 1), key=lambda e: e[1][0]):
        if x0 == 0 or x1 == m.shape[1]:  # am Bildrand angeschnittene Wolken auslassen
            continue
        crop = a[y0 * q:y1 * q, x0 * q:x1 * q].copy()
        crop[full[y0 * q:y1 * q, x0 * q:x1 * q] != n] = 0  # nur diese Wolke
        sw, sh = round(crop.shape[1] * scale), round(crop.shape[0] * scale)
        if sw < min_px or sh < 2 or sh > h:
            continue
        pm = Image.fromarray(_premul(crop).astype(np.uint8), "RGBA").resize((sw, sh), Image.BOX)
        pieces.append(harden_alpha(_unpremul(np.array(pm).astype(np.float32)), 128))
    rng = np.random.default_rng(seed)
    while pieces and sum(p.width for p in pieces) + 4 * len(pieces) > w:
        pieces.remove(min(pieces, key=lambda p: p.width))
    gap = (w - sum(p.width for p in pieces)) / max(1, len(pieces))
    out = Image.new("RGBA", (w, h))
    x = gap / 2
    for p in pieces:
        y = int(rng.integers(0, max(1, h - p.height + 1)))
        out.alpha_composite(p, (round(x), y))
        x += p.width + gap
    return out


def alpha_tile(src_path, w, h, threshold=160):
    """Freigestellte KI-Kachel (z. B. Pfützen) als Ganzes verkleinern: Alpha hart, Box-Filter
    premultipliziert (kein heller Saum), kein Zuschnitt, damit die Kachel nahtlos bleibt."""
    a = np.array(Image.open(src_path).convert("RGBA"))
    a[..., 3] = np.where(a[..., 3] >= threshold, 255, 0)
    a[a[..., 3] == 0] = 0
    pm = Image.fromarray(_premul(a).astype(np.uint8), "RGBA").resize((w, h), Image.BOX)
    return harden_alpha(_unpremul(np.array(pm).astype(np.float32)), 128)


def shore_strip(src_path, w, h, span, threshold=160):
    """Uferstreifen (Wasserseite oben) -> w×h, links/rechts nahtlos: Ausschnitt der Breite `span`
    an der Stelle mit der besten Anschlussnaht wählen, verkleinern, oben anlegen."""
    a = np.array(Image.open(src_path).convert("RGBA"))
    a[..., 3] = np.where(a[..., 3] >= threshold, 255, 0)
    a[a[..., 3] == 0] = 0
    ys = np.where(a[..., 3].max(axis=1) > 0)[0]
    a = a[ys[0]:ys[-1] + 1].astype(np.float32)
    err = [np.abs(a[:, x:x + 8] - a[:, x + span - 8:x + span]).mean()
           for x in range(a.shape[1] - span + 1)]
    x0 = int(np.argmin(err))
    pm = Image.fromarray(_premul(a[:, x0:x0 + span]).astype(np.uint8), "RGBA")
    sh = min(h, round(pm.height * w / span))
    pm = seam_blend(pm.resize((w, sh), Image.BOX), 4)
    out = Image.new("RGBA", (w, h))
    out.alpha_composite(harden_alpha(_unpremul(np.array(pm).astype(np.float32)), 128), (0, 0))
    return out


def shore_corner(strip, n):
    """Ufer-Ecke n×n aus dem Streifen: Wasser an der Ecke oben links, Abstand zur Ecke = Zeile
    im Streifen (für Landfelder, die das Wasser nur über die Diagonale berühren)."""
    a = np.array(strip)
    y, x = np.mgrid[0:n, 0:n] + 0.5
    d = np.hypot(x, y).astype(int)
    u = (np.arctan2(y, x) / (np.pi / 2) * n * 1.2).astype(int) % a.shape[1]
    out = np.where((d < a.shape[0])[..., None], a[np.minimum(d, a.shape[0] - 1), u], 0)
    return Image.fromarray(out.astype(np.uint8), "RGBA")


def nine_slice(src_path, w, h, margin, part=None, parts=3, threshold=160, gain=1.0, grey=False):
    """UI-Element -> 9-Slice-Textur w×h: auf den Inhalt zuschneiden, exakt auf w×h bringen; nur
    die Ecken (margin) behalten ihr Bild. Kanten und Fläche werden auf den Median gesetzt,
    damit sie sich beim Kacheln nicht mustern und Text darauf lesbar bleibt. `gain` hellt auf,
    `grey` entsättigt (gesperrter Zustand)."""
    a = np.array(Image.open(src_path).convert("RGBA"))
    a[..., 3] = np.where(a[..., 3] >= threshold, 255, 0)
    a[a[..., 3] == 0] = 0
    img = Image.fromarray(a, "RGBA")
    if part is not None:
        img = split_parts(img, parts)[part]
    img = img.crop(img.getbbox())
    pm = Image.fromarray(_premul(np.array(img)).astype(np.uint8), "RGBA").resize((w, h), Image.BOX)
    a = np.array(harden_alpha(_unpremul(np.array(pm).astype(np.float32)), 128))
    m = margin
    a[:m, m:w - m] = np.median(a[:m, m:w - m], axis=1, keepdims=True)
    a[h - m:, m:w - m] = np.median(a[h - m:, m:w - m], axis=1, keepdims=True)
    a[m:h - m, :m] = np.median(a[m:h - m, :m], axis=0, keepdims=True)
    a[m:h - m, w - m:] = np.median(a[m:h - m, w - m:], axis=0, keepdims=True)
    a[m:h - m, m:w - m] = np.median(a[m:h - m, m:w - m], axis=(0, 1))
    rgb = a[..., :3].astype(np.float32) * gain
    if grey:
        rgb = np.repeat(rgb.mean(axis=2, keepdims=True), 3, axis=2)
        rgb += np.array([4, 0, 6])  # leicht violett, sonst wählt die Palette Grüntöne
    a[..., :3] = np.clip(rgb, 0, 255)
    return harden_alpha(Image.fromarray(a, "RGBA"), 128)


def portrait_tile(src_path, quadrant, n, bright=0.24, colors=16, without=()):
    """Feld 0..3 eines 2×2-Porträtbogens -> n×n: Median je Block (harte Pixelcluster statt
    weicher Mischfarben), aufhellen, dann höchstens `colors` Farben der Palette."""
    img = Image.open(src_path).convert("RGBA")
    h = img.width // 2
    x, y = quadrant % 2 * h, quadrant // 2 * h
    a = np.array(img.crop((x, y, x + h, y + h)).resize((n * 8, n * 8), Image.BOX))
    a = np.median(a.reshape(n, 8, n, 8, 4), axis=(1, 3)).astype(np.uint8)
    img = quantize(auto_levels(Image.fromarray(a, "RGBA"), bright),
                   np.delete(PAL, list(without), axis=0))
    used, count = np.unique(np.array(img)[..., :3].reshape(-1, 3), axis=0, return_counts=True)
    return quantize(img, used[np.argsort(-count, kind="stable")][:colors])


def stone_ramp(src_path, w, h, box, ramp, cuts, wrap=0):
    """Dunkler Stein als ruhiger UI-Hintergrund: Ausschnitt `box` [x, y, b, h] -> w×h, nur
    die Palettentöne `ramp` (dunkel -> hell), Grenzen `cuts` als Perzentile der Helligkeit.
    `wrap` px Überlappung blenden die Ränder ineinander (kachelbar ohne Naht)."""
    x, y, bw, bh = box
    img = Image.open(src_path).convert("L").crop((x, y, x + bw, y + bh))
    a = np.asarray(img.resize((w + wrap, h + wrap), Image.BOX)).astype(np.float32)
    if wrap:
        t = np.linspace(0.0, 1.0, wrap + 2)[1:-1]
        a[:, :wrap] = a[:, :wrap] * t + a[:, w:] * (1 - t)
        a = a[:, :w]
        a[:wrap] = a[:wrap] * t[:, None] + a[h:] * (1 - t[:, None])
        a = a[:h]
    tone = np.digitize(a, np.percentile(a, cuts))
    rgb = np.array([PAL[i][:3] for i in ramp], dtype=np.uint8)[tone]
    return Image.fromarray(rgb, "RGB").convert("RGBA")


@functools.lru_cache(maxsize=8)
def _icon_sheet(src_path, grid):
    """Bogen als Array, Labelbild und Feldnummer je Label: Teile gehören ganz zu dem Feld,
    in dem ihre Mitte liegt, auch wenn sie die Feldgrenze überragen."""
    a = np.array(Image.open(src_path).convert("RGBA"))
    c = a.shape[1] // grid
    label, boxes = blobs(a[..., 3] > 128)
    for x0, y0, x1, y1 in boxes:  # berühren sich zwei Figuren, an der dünnsten Zeile trennen
        if y1 - y0 > 1.3 * c:
            edge = round((y0 + y1) / 2 / c) * c
            near = range(edge - c // 6, edge + c // 6)
            cut = min(near, key=lambda y: ((a[y, x0:x1, 3] > 128).sum(), abs(y - edge)))
            a[cut, x0:x1] = 0
            label, boxes = blobs(a[..., 3] > 128)
    cells = [-1] + [(y0 + y1) // 2 // c * grid + (x0 + x1) // 2 // c for x0, y0, x1, y1 in boxes]
    return a, label, np.array(cells)


def icon_cell(src_path, cell, n, without=(), thin=False, grid=4, lift=(1.6, 0.28),
              foot=False):
    """Feld `cell` (zeilenweise) eines freigestellten grid×grid-Bogens -> Icon n×n: auf den
    Inhalt beschnitten, dunkle Mitteltöne angehoben (Umriss bleibt), Median je Block, damit
    harte Pixel statt Mischfarben entstehen. `thin` zieht bei schmalen Motiven die Füllung
    dem Umriss vor, `lift` = höchste Verstärkung und Anhebung der dunklen Töne,
    `foot` = unten anstoßen statt mittig (Fußpunkt der Billboards)."""
    sheet, label, cells = _icon_sheet(src_path, grid)
    a = sheet.astype(np.float32)
    keep = cells[label] == cell
    a[~keep] = 0
    ys, xs = np.nonzero(keep)
    a = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    lum = a[..., :3].max(axis=-1)
    lit = lum > 45  # darunter: Umriss
    gain = np.clip(235 / np.percentile(lum[lit & (a[..., 3] > 128)], 90), 1.0, lift[0])
    gain = np.where(lit, gain * np.clip(lum / 255 * gain, 0.01, 1) ** -lift[1], 1.0)
    a[..., :3] = np.clip(a[..., :3] * gain[..., None], 0, 255)
    img = Image.fromarray(a.astype(np.uint8), "RGBA")
    f = n * 8 / max(img.size)
    img = img.resize([max(1, round(v * f)) for v in img.size], Image.BOX)
    big = Image.new("RGBA", (n * 8, n * 8))
    big.paste(img, ((n * 8 - img.width) // 2, (n * 8 - img.height) // (1 if foot else 2)))
    blocks = np.array(big).reshape(n, 8, n, 8, 4).transpose(0, 2, 1, 3, 4).reshape(n, n, 64, 4)
    out = np.zeros((n, n, 4), np.uint8)
    for iy, ix in np.ndindex(n, n):
        solid = blocks[iy, ix][blocks[iy, ix][:, 3] > 128]
        if len(solid) >= 22:
            inner = solid[solid[:, :3].max(axis=1) > 60]
            pick = inner if thin and len(inner) >= 0.38 * len(solid) else solid
            out[iy, ix] = [*np.median(pick[:, :3], axis=0), 255]
    return quantize(Image.fromarray(out, "RGBA"), np.delete(PAL, list(without), axis=0))


def shrink_painted(a, w, h):
    """Gemaltes Bild (float, RGBA) weich auf w×h verkleinert, Lichter und Farbe leicht
    angehoben, harte Alpha."""
    a = a.copy()
    a[..., :3] *= a[..., 3:] / 255  # vormultipliziert, sonst franst der Rand aus
    ch = np.stack([np.array(Image.fromarray(a[..., c]).resize((w, h), Image.LANCZOS))
                   for c in range(4)], axis=-1)
    solid = ch[..., 3] > 128
    rgb = np.clip(ch[..., :3] / np.clip(ch[..., 3:], 1, 255) * 255, 0, 255)
    lum = rgb @ np.array([0.3, 0.59, 0.11], np.float32)
    up = 255 * np.clip(lum / 255 * 1.35, 0, 1) ** 0.95
    rgb = up[..., None] + (rgb - lum[..., None]) * (up / np.maximum(lum, 1))[..., None] * 1.35
    out = np.zeros((h, w, 4), np.uint8)
    out[solid, :3] = np.clip(rgb[solid], 0, 255)
    out[solid, 3] = 255
    return out


def calm_rim(img, keep):
    """Roter Randschein der Vorlage auf den Anteil `keep` zurückgenommen, der Rest wird grau."""
    a = np.array(img)
    rgb = a[..., :3].astype(np.float32)
    red = rgb[..., 0] - 1.15 * rgb[..., 1:].max(axis=-1)
    part = np.clip(red / 12, 0, 1)[..., None] * (1 - keep)
    a[..., :3] = rgb * (1 - part) + rgb.min(axis=-1, keepdims=True) * 1.2 * part
    return Image.fromarray(a, "RGBA")


def dent(img, x0, y0, x1, y1, width=5):
    """Länglicher Abdruck im Tuch von (x0, y0) nach (x1, y1): glatt gedrückte, etwas hellere
    Fläche, oben Schattenkante, unten Lichtkante. Überdeckt, was dort gemalt ist."""
    a = np.array(img)
    base = np.median(a[y0 - 4:y0 - 1, x0:x1, :3].reshape(-1, 3), axis=0)
    gains = [0.4] + [1.2] * (width - 2) + [1.75]
    for x in range(x0, x1 + 1):
        y = round(y0 + (y1 - y0) * (x - x0) / (x1 - x0)) - 1
        for i, gain in enumerate(gains):
            a[y + i, x, :3] = np.clip(base * (0.45 if x == x0 else gain), 0, 255)
    return Image.fromarray(a, "RGBA")


def painted_cell(src_path, cell, n, grid=2, fill=None, wide=None, top=None, left=None):
    """Gemalte Figur (Feld `cell` eines grid×grid-Bogens) -> n×n, Füße unten: weich
    verkleinert statt Median, Lichter und Farbe leicht angehoben, Schatten bleiben schwarz.
    Noch ohne Palette (siehe dark_palette). `fill` = längste Seite, `wide` = Breite des Motivs
    in px (sonst füllt es das Bild), `top`/`left` = fester Abstand oben/links (Wandstücke)."""
    sheet, label, cells = _icon_sheet(src_path, grid)
    a = sheet.astype(np.float32)
    a[cells[label] != cell] = 0
    ys, xs = np.nonzero(a[..., 3] > 128)
    a = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    f = wide / a.shape[1] if wide else (fill or n) / max(a.shape[:2])
    w, h = max(1, round(a.shape[1] * f)), max(1, round(a.shape[0] * f))
    out = shrink_painted(a, w, h)
    solid = out[..., 3] > 0
    ys = np.nonzero(solid.any(axis=1))[0]  # dünne Reste am Rand fallen beim Verkleinern weg
    out = out[ys.min():ys.max() + 1]
    img = Image.new("RGBA", (n, n))
    img.paste(Image.fromarray(out, "RGBA"), ((n - w) // 2 if left is None else left,
                                              n - len(out) if top is None else top))
    return img


LUM = np.array([0.3, 0.59, 0.11], np.float32)


def _moody(rgb, lum, sat):
    """Bild mit neuer Helligkeit `lum`, Farbe um `sat` gedämpft, rote Kante unten rechts."""
    n = len(rgb)
    y, x = np.mgrid[0:n, 0:n] / n
    old = rgb @ LUM
    out = lum[..., None] + (rgb - old[..., None]) * (lum / np.maximum(old, 1))[..., None] * sat
    rim = np.clip(x + y - 1.1, 0, 1) * np.clip(lum / 60, 0, 1)
    return np.clip(out + rim[..., None] * np.array([32, 4, 1], np.float32), 0, 255)


def dark_portrait(src_path, quadrant, n, bright=0.15, sat=1.15, hue=None):
    """Feld 0..3 eines 2×2-Porträtbogens -> n×n, deckend, düster (#80): Hintergrund fast
    schwarz, tiefere Schatten, kaltes Licht von oben links. `hue` = Farbstich der hellen,
    grauen Stellen (Haut der Elfen). Noch ohne Palette."""
    img = Image.open(src_path).convert("RGB")
    h = img.width / 2
    x, y = quadrant % 2 * h + 3, quadrant // 2 * h + 3  # 3 px Rand: Nachbarfeld nicht anschneiden
    img = img.resize((n, n), Image.LANCZOS, box=(x, y, x + h - 6, y + h - 6))
    a = np.asarray(img).astype(np.float32)
    ground = np.median(np.concatenate([a[:6, :6], a[:6, -6:]]).reshape(-1, 3), axis=0)
    lum = 255 * (a @ LUM / 255) ** 1.5
    lum *= 1 - 0.75 * np.clip(1 - np.abs(a - ground).sum(axis=-1) / 70, 0, 1)
    y, x = np.mgrid[0:n, 0:n] / n
    lum *= np.clip(1.25 - 0.56 * x - 0.34 * y, 0.35, 1.1)
    lum = np.minimum(lum * bright * 255 / lum.mean(), 235)
    if hue:
        grey = np.clip(1 - np.ptp(a, axis=-1) / 70, 0, 1) * np.clip(lum / 50, 0, 1)
        a = a + grey[..., None] * np.array(hue, np.float32)
    return Image.fromarray(_moody(a, lum, sat).astype(np.uint8), "RGB").convert("RGBA")


def dark_icon(src_path, cell, n, bright=0.6, grid=4, ramp=None):
    """Icon (Feld eines Bogens) -> n×n, mittig, düster wie `dark_portrait`; die hellen Stellen
    kommen auf `bright`, damit jedes Motiv auf dunklem Grund lesbar bleibt. `ramp` = Farben
    dunkel -> hell statt der eigenen (Grünspan, Bronze). Noch ohne Palette."""
    img = painted_cell(src_path, cell, n, grid)
    box = img.getbbox()
    a = np.array(ImageChops.offset(img, 0, -((n - (box[3] - box[1])) // 2))).astype(np.float32)
    on, rgb = a[..., 3] > 0, a[..., :3]
    lum = 255 * (rgb @ LUM / 255) ** 1.35
    y, x = np.mgrid[0:n, 0:n] / n
    lum *= np.clip(1.3 - 0.48 * (x + y), 0.45, 1.2)
    lum = np.clip(lum * bright * 255 / np.percentile(lum[on], 92), 0, 225)
    if ramp:
        cols = np.array([[int(h[i:i + 2], 16) for i in (0, 2, 4)] for h in ramp], np.float32)
        t = np.clip(lum / (bright * 255), 0, 1) * (len(ramp) - 1)
        rgb = np.stack([np.interp(t, range(len(ramp)), cols[:, c]) for c in range(3)], axis=-1)
        lum = rgb @ LUM
    a[..., :3] = np.where(on[..., None], _moody(rgb, lum, 0.6 if not ramp else 1.0), 0)
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def effect_strip(src_path, row, n, grid=4, gain=1.0):
    """Zeile `row` eines grid×grid-Bogens -> Streifen mit grid Bildern n×n, alle im selben
    Maßstab und um die Feldmitte ausgerichtet, damit der Effekt nicht springt; `gain` hellt dunkle
    Effekte auf. Ohne Palette."""
    sheet, label, cells = _icon_sheet(src_path, grid)
    c = sheet.shape[1] // grid
    wide = np.pad(sheet, ((c, c), (c, c), (0, 0)))
    lab = np.pad(label, c)
    tiles, half = [], 1
    for i in range(grid):
        y, x = row * c, i * c  # im gepolsterten Bild: Fenster 3c×3c um das Feld
        a = wide[y:y + 3 * c, x:x + 3 * c].astype(np.float32)
        a[cells[lab[y:y + 3 * c, x:x + 3 * c]] != row * grid + i] = 0
        ys, xs = np.nonzero(a[..., 3] > 128)
        half = max(half, np.abs(ys - 1.5 * c).max(), np.abs(xs - 1.5 * c).max())
        tiles.append(a)
    lo, hi = int(1.5 * c - half) - 1, int(1.5 * c + half) + 2
    out = Image.new("RGBA", (n * grid, n))
    for i, a in enumerate(tiles):
        a = a[lo:hi, lo:hi]
        a[..., :3] *= a[..., 3:] / 255  # vormultipliziert, sonst franst der Rand aus
        ch = np.stack([np.array(Image.fromarray(a[..., k]).resize((n, n), Image.LANCZOS))
                       for k in range(4)], axis=-1)
        rgb = np.clip(ch[..., :3] / np.clip(ch[..., 3:], 1, 255) * 255 * gain, 0, 255)
        solid = ch[..., 3] > 110
        t = np.zeros((n, n, 4), np.uint8)
        t[solid, :3], t[solid, 3] = rgb[solid], 255
        out.paste(Image.fromarray(t, "RGBA"), (i * n, 0))
    return out


def wide_arch(surface, src_path, cell, n, grid):
    """Bogen quer im Gang: gemalter Türrahmen auf volle Breite gezogen, darüber Mauerwerk."""
    piece = painted_cell(src_path, cell, 2 * n, grid)
    piece = piece.crop(piece.getbbox()).resize((n + 8, n - 4), Image.LANCZOS)
    layer = Image.new("RGBA", (n, n))
    layer.paste(harden_alpha(piece).crop((4, 0, n + 4, n - 4)), (0, 4))
    return _cut_opening(surface, layer)


def pillar(surface, n, w, facets=0):
    """Säule w×n aus dem Mauerwerk `surface`: rund schattiert oder mit `facets` Kanten, dazu
    Sockel und Kapitell. Transparent neben dem Schaft."""
    wall = np.asarray(surface).astype(np.float32)[..., :3]
    out = np.zeros((n, w, 4), np.float32)

    def block(y0, y1, half, gain):
        for x in range(round(w / 2 - half), round(w / 2 + half)):
            t = (x + 0.5 - w / 2) / half  # -1..1 über die Breite
            if facets:
                t = (np.floor((t + 1) / 2 * facets) + 0.5) / facets * 2 - 1
            u = int(np.arcsin(np.clip((x + 0.5 - w / 2) / half, -1, 1)) / np.pi * w * 1.5) % n
            shade = np.clip(1.25 - 0.95 * (t + 0.35) ** 2, 0.12, 1.25)
            out[y0:y1, x, :3] = wall[y0:y1, u] * shade * gain
            out[y0:y1, x, 3] = 255
        out[y0, :, :3] *= 1.5  # Lichtkante oben, Fuge unten
        out[y1 - 1, :, :3] *= 0.25

    shaft = w * 0.36
    drums = [16, 48, 80, 112] if not facets else [16, 112]
    for y0, y1 in zip(drums, drums[1:]):
        block(y0 * n // 128, y1 * n // 128, shaft, 1.15)
    for y0, y1, half in [(0, 7, 0.5), (7, 16, 0.43), (112, 120, 0.43), (120, 128, 0.5)]:
        block(y0 * n // 128, y1 * n // 128, w * half, 1.25)
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGBA")


def surface_tile(src_path, cell, n, bright, grid=3, wrap=12):
    """Gemalte Wand-/Bodenfläche (Feld eines Bogens ohne Lücken) -> n×n, kachelbar: `wrap` px
    Überlappung blenden die Ränder ineinander; mittlere Helligkeit `bright`."""
    img = Image.open(src_path).convert("RGB")
    c = img.width / grid
    x, y = cell % grid * c + 4, cell // grid * c + 4  # 4 px Rand: Nachbarfeld nicht anschneiden
    img = img.resize((n + wrap, n + wrap), Image.LANCZOS, box=(x, y, x + c - 8, y + c - 8))
    a = np.asarray(img).astype(np.float32)
    t = np.linspace(0, 1, wrap + 2)[1:-1][None, :, None]
    a[:, :wrap] = a[:, :wrap] * t + a[:, n:] * (1 - t)
    a = a[:, :n]
    t = t.transpose(1, 0, 2)
    a[:wrap] = a[:wrap] * t + a[n:] * (1 - t)
    return _graded(a[:n], bright)


def _graded(a, bright):
    lum = a @ np.array([0.3, 0.59, 0.11], np.float32)
    up = np.minimum(lum * bright * 255 / lum.mean(), 250)
    rgb = up[..., None] + (a - lum[..., None]) * (up / np.maximum(lum, 1))[..., None] * 1.25
    return Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), "RGB").convert("RGBA")


def built_in(surface, src_path, cell, n, grid, size, stands=False, opening=False):
    """Bauteil (Tür, Treppe, Grube …) auf die Fläche `surface` gesetzt, mittig oder mit
    `stands` unten; `opening` stanzt die leere Öffnung von der Mitte unten her aus. Ohne
    `surface` (Gitter) füllt das Teil die ganze Fläche."""
    if surface is None:
        piece = painted_cell(src_path, cell, 2 * n, grid)
        return harden_alpha(piece.crop(piece.getbbox()).resize((n, n), Image.LANCZOS))
    piece = painted_cell(src_path, cell, n, grid, fill=size)
    if not stands:
        box = piece.getbbox()
        piece = ImageChops.offset(piece, 0, -((n - (box[3] - box[1])) // 2))
    img = surface.copy()
    img.alpha_composite(piece)
    return _cut_opening(surface, piece) if opening else img


def _cut_opening(surface, piece):
    """`piece` auf `surface`, die leere Öffnung von der Mitte unten her ausgestanzt."""
    n = piece.width
    img = surface.copy()
    img.alpha_composite(piece)
    solid = np.array(piece)[..., 3] > 0
    hole = np.zeros_like(solid)
    stack = [(n - 1, n // 2)]
    while stack:
        y, x = stack.pop()
        if 0 <= y < n and 0 <= x < n and not solid[y, x] and not hole[y, x]:
            hole[y, x] = True
            stack += [(y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)]
    a = np.array(img)
    a[hole] = 0
    return Image.fromarray(a, "RGBA")


def interior(r, n):
    """Fläche oder Bauteil eines Innenraums, noch ohne Palette (Rezepte INTERIOR)."""
    def path(ref):
        pack, rel = ref.split(":", 1)
        return os.path.join(SRC, pack, "files", rel)

    base = (surface_tile(path(r["interior"]), r["cell"], n, r["bright"], r.get("surfaces", 3))
            if "bright" in r else None)
    if "pillar" in r:
        return pillar(base, n, **r["pillar"])
    if "part" not in r:
        return base
    if r.get("wide"):
        img = wide_arch(base, path(r["part"]), r["part_cell"], n, r["grid"])
    else:
        img = built_in(base, path(r["part"]), r["part_cell"], n, r["grid"], r.get("size", n),
                       r.get("stands", False), r.get("opening", False))
    if "mute" in r:  # Bauteil eines anderen Innenraums: Farbe und Helligkeit angleichen
        color, light = r["mute"]
        a, wall = np.array(img), np.array(base)
        rgb = a[..., :3].astype(np.float32)
        lum = (rgb @ LUM)[..., None]
        part = (a != wall).any(axis=-1)
        a[part, :3] = ((lum + (rgb - lum) * color) * light)[part]
        img = Image.fromarray(a, "RGBA")
    return img


def pose_scale(base, src_path, cell, grid, measure):
    """px je Vorlagen-px: `measure` („h“ oder „w“) des Grundbilds durch die der Vergleichsfigur."""
    _, label, cells = _icon_sheet(src_path, grid)
    ys, xs = np.nonzero(cells[label] == cell)
    box = base.getbbox()
    if measure == "h":
        return (box[3] - box[1]) / (np.ptp(ys) + 1)
    return (box[2] - box[0]) / (np.ptp(xs) + 1)


def pose_cell(base, src_path, cell, grid, scale, keep_size):
    """Weitere Pose eines Monsters im Maßstab `scale` (px je Vorlagen-px) zum Grundbild `base`:
    Farben angeglichen, waagrecht so verschoben, dass Beine und Rumpf am besten übereinander
    liegen. `keep_size` = Bildgröße des Grundbilds (Ruhebild), sonst wächst das Bild."""
    _, label, cells = _icon_sheet(src_path, grid)
    ys, xs = np.nonzero(cells[label] == cell)
    size = round(max(np.ptp(ys), np.ptp(xs)) * scale)
    n = base.width
    big = 2 * max(n, size + 2)
    img = np.array(painted_cell(src_path, cell, big, grid, fill=size)).astype(np.float32)
    ref = np.array(base).astype(np.float32)
    on, ron = img[..., 3] > 0, ref[..., 3] > 0
    for c in range(3):
        v, r = img[..., c][on], ref[..., c][ron]
        img[..., c][on] = np.clip((v - v.mean()) * r.std() / v.std() + r.mean(), 0, 255)
    low = n // 2  # untere Bildhälfte entscheidet über die Lage
    feet = np.zeros((low, big), bool)
    feet[:, (big - n) // 2:(big + n) // 2] = ron[-low:]
    moves = range(-n // 3, n // 3 + 1)
    best = max(moves, key=lambda d: ((np.roll(on[-low:], d, axis=1) & feet).sum(), -abs(d)))
    img = np.roll(img, best, axis=1)
    if not keep_size:  # kleinstes gerades Quadrat um die Mitte, das alles enthält
        ys, xs = np.nonzero(img[..., 3] > 0)
        half = max(big / 2 - xs.min(), xs.max() + 1 - big / 2, (big - ys.min()) / 2, n / 2)
        n = 2 * int(np.ceil(half))
    img = img[big - n:, (big - n) // 2:(big + n) // 2]
    return Image.fromarray(img.astype(np.uint8), "RGBA")


@functools.lru_cache(maxsize=4)
def dark_palette(name):
    if name == "forest-parts":  # Bauteile auf Waldboden: beide Paletten
        return np.concatenate([dark_palette("interior-dark"), np.array(PAL)[:, :3].astype(np.int32)])
    with open(os.path.join(DARK_DIR, name + ".hex"), encoding="ascii") as f:
        return np.array([[int(h[i:i + 2], 16) for i in (0, 2, 4)] for h in f.read().split()],
                        dtype=np.int32)


def run_recipe(path, r, size):
    """Baut ein Rezept; size aus dem Manifest ([0, h] = Streifen, Breite frei)."""
    if "ai_sprite" in r:  # freigestelltes KI-Bild, Anker unten mittig
        pack, rel = r["ai_sprite"].split(":", 1)
        img = ai_sprite(os.path.join(SRC, pack, "files", rel), size[0], size[1],
                                 part=r.get("part"), parts=r.get("parts", 3),
                                 fill=r.get("fill", 1.0))
        img = quantize(auto_levels(img, r["bright"]) if "bright" in r else img)
        out = res_to_fs(path)
        os.makedirs(os.path.dirname(out), exist_ok=True)
        img.save(out)
        return img
    if "sheet" in r:  # Porträt aus einem 2×2-Bogen
        pack, rel = r["sheet"].split(":", 1)
        img = portrait_tile(os.path.join(SRC, pack, "files", rel), r["quadrant"], size[0],
                            r.get("bright", 0.24), without=r.get("without", ()))
        out = res_to_fs(path)
        os.makedirs(os.path.dirname(out), exist_ok=True)
        img.save(out)
        return img
    if "fog_icon" in r:  # Wolke des Regensymbols, statt Tropfen drei Nebelstreifen
        img = Image.open(res_to_fs(r["fog_icon"])).convert("RGBA")
        a = np.array(img)
        a[9:] = 0
        for y, x0, x1, tone in [(10, 1, 12, 176), (12, 4, 15, 146), (14, 2, 11, 118)]:
            a[y, x0:x1] = [tone - 12, tone, tone + 6, 255]
        img = quantize(Image.fromarray(a, "RGBA"), dark_palette("ui-dark"))
        img.save(_mk(path))
        return img
    if "effect" in r:  # Zauber- und Treffereffekt, ein Streifen
        pack, rel = r["effect"].split(":", 1)
        img = quantize(effect_strip(os.path.join(SRC, pack, "files", rel), r["row"], size[1],
                                    gain=r.get("gain", 1.0)),
                       dark_palette("vfx-dark"))
        out = res_to_fs(path)
        os.makedirs(os.path.dirname(out), exist_ok=True)
        img.save(out)
        return img
    if "ruin" in r:  # Wald: gemaltes Bauteil frei stehend (Tor, Gitter) oder auf dem Waldboden
        pack, rel = r["ruin"].split(":", 1)
        part = os.path.join(SRC, pack, "files", rel)
        n = size[0]
        if "ground" in r:
            ground = Image.open(res_to_fs(r["ground"])).convert("RGBA").resize((n, n))
            img = built_in(ground, part, r["cell"], n, r["grid"], r["size"])
        else:
            img = built_in(None, part, r["cell"], n, r["grid"], n)
        img = quantize(img, dark_palette("forest-parts"))
        out = res_to_fs(path)
        os.makedirs(os.path.dirname(out), exist_ok=True)
        img.save(out)
        return img
    if "tower" in r:  # erster Turm, Tor zu oder offen
        import tower  # noqa: PLC0415
        img = quantize(tower.tower(r["tower"] == "open"), dark_palette("tower-dark"))
        img.save(_mk(path))
        return img
    if "town_gate" in r:  # Waldtor von außen
        import town  # noqa: PLC0415
        img = quantize(town.gate_view(size[0]), dark_palette("town-dark"))
        img.save(_mk(path))
        return img
    if "parapet" in r:  # Brückenbrüstung: volle Breite, unten im Bild, darüber durchsichtig
        n = size[0]
        src = os.path.join(SRC, "elevenlabs", "files", r["parapet"].split(":")[1])
        wall = painted_cell(src, r["cell"], n + 4, 3, wide=n + 4).crop((2, 4, n + 2, n + 4))
        a = np.array(wall)
        a[..., :3] = (a[..., :3] * r["gain"]).astype(np.uint8)
        a[-1] = 0  # letzte Zeile frei: sonst scheint sie an der Oberkante der Fläche durch
        img = quantize(Image.fromarray(a, "RGBA"), dark_palette(r["pal"]))
        img.save(_mk(path))
        return img
    if "wilds" in r:  # Moorwasser und Bohlensteg (wilds.py)
        import wilds  # noqa: PLC0415
        if r["wilds"] in wilds.GROUNDS:
            make = wilds.ground(r["wilds"], size[0])
        elif r["wilds"] == "planks":
            make = wilds.planks(size[0])
        elif r["wilds"] == "foam":
            make = wilds.foam(size[0])
        elif r["wilds"].startswith("river:"):
            make = wilds.river_water(r["wilds"][6:], size[0])
        else:
            make = wilds.bog_water(r["wilds"], size[0])
        img = quantize(make, dark_palette(r.get("pal", "wilds-dark")))
        img.save(_mk(path))
        return img
    if "interior" in r or "pose" in r:
        if "interior" in r:  # Keller und Gewölbe
            img = quantize(interior(r, size[1]), dark_palette(r.get("pal", "interior-dark")))
        else:  # weitere Pose eines Monsters
            pack, rel = r["pose"].split(":", 1)
            base = Image.open(res_to_fs(r["base"])).convert("RGBA")
            img = pose_cell(base, os.path.join(SRC, pack, "files", rel), r["cell"], r["grid"],
                            pose_scale(base, os.path.join(SRC, pack, "files", r["ruler"][0]),
                                       r["ruler"][1], r["ruler"][2], r["measure"]),
                            r["keep_size"])
            img = quantize(img, dark_palette("monster-dark"))
        out = res_to_fs(path)
        os.makedirs(os.path.dirname(out), exist_ok=True)
        img.save(out)
        return img
    if "scene" in r:  # Bildausschnitt `box`, auf Wunsch entlang `cut` (Polygon) freigestellt
        pack, rel = r["scene"].split(":", 1)
        img = Image.open(os.path.join(SRC, pack, "files", rel)).convert("RGB")
        img = img.point(lambda v: min(255, round(v * r.get("gain", 1.0)))).convert("RGBA")
        if "cut" in r:
            mask = Image.new("L", img.size)
            ImageDraw.Draw(mask).polygon(r["cut"], fill=255)
            img.putalpha(mask)
        img = img.resize(tuple(size), Image.LANCZOS, box=r["box"])
        img = quantize(img, dark_palette(r["pal"]))
        out = res_to_fs(path)
        os.makedirs(os.path.dirname(out), exist_ok=True)
        img.save(out)
        return img
    if "painted" in r:  # gemalte Figur oder Deko, dunkle Palette
        pack, rel = r["painted"].split(":", 1)
        img = painted_cell(os.path.join(SRC, pack, "files", rel), r["cell"], size[0], r["grid"],
                           **r.get("place", {}))
        if r.get("flip"):  # Hebel unten = Hebel oben gespiegelt
            img = img.transpose(Image.FLIP_TOP_BOTTOM)
            img = ImageChops.offset(img, 0, r["flip"])
        if r.get("mirror"):  # zweite Variante, seitenverkehrt
            img = img.transpose(Image.FLIP_LEFT_RIGHT)
        if r.get("slim", 1.0) < 1.0:  # schmalere Variante, gleiche Höhe
            w = round(size[0] * r["slim"])
            slim = Image.new("RGBA", img.size)
            slim.paste(img.resize((w, size[1]), Image.NEAREST), ((size[0] - w) // 2, 0))
            img = slim
        if "dent" in r:
            img = dent(img, *r["dent"])
        if "gain" in r:  # helle Motive (Marmor) dämpfen
            a = np.array(img).astype(np.float32)
            a[..., :3] *= r["gain"]
            img = Image.fromarray(a.astype(np.uint8), "RGBA")
        if "rim" in r:
            img = calm_rim(img, r["rim"])
        img = quantize(img, dark_palette(r["pal"]))
        out = res_to_fs(path)
        os.makedirs(os.path.dirname(out), exist_ok=True)
        img.save(out)
        return img
    if "dark_portrait" in r or "dark_icon" in r:  # Palette ui-dark
        kind = "dark_portrait" if "dark_portrait" in r else "dark_icon"
        pack, rel = r[kind].split(":", 1)
        make = dark_portrait if kind == "dark_portrait" else dark_icon
        img = make(os.path.join(SRC, pack, "files", rel), r["cell"], size[0],
                   **r.get("look", {}))
        img = quantize(img, dark_palette("ui-dark"))
        out = res_to_fs(path)
        os.makedirs(os.path.dirname(out), exist_ok=True)
        img.save(out)
        return img
    if "icon" in r:  # Icon aus einem 4×4-Bogen
        pack, rel = r["icon"].split(":", 1)
        img = icon_cell(os.path.join(SRC, pack, "files", rel), r["cell"], size[0],
                        r.get("without", ()), r.get("thin", False), r.get("grid", 4),
                        r.get("lift", (1.6, 0.28)), r.get("foot", False))
        out = res_to_fs(path)
        os.makedirs(os.path.dirname(out), exist_ok=True)
        img.save(out)
        return img
    if "stone" in r:  # Hintergrund des Spielrahmens
        pack, rel = r["stone"].split(":", 1)
        img = stone_ramp(os.path.join(SRC, pack, "files", rel), size[0], size[1], r["box"],
                         r["ramp"], r["cuts"], r.get("wrap", 0))
        out = res_to_fs(path)
        os.makedirs(os.path.dirname(out), exist_ok=True)
        img.save(out)
        return img
    if "nine" in r:  # UI-Rahmen (9-Slice)
        pack, rel = r["nine"].split(":", 1)
        img = nine_slice(os.path.join(SRC, pack, "files", rel), size[0], size[1],
                         r["margin"], r.get("part"), gain=r.get("gain", 1.0),
                         grey=r.get("grey", False))
        # Bronze soll Bronze bleiben: störende Farbtöne der Palette auslassen
        img = quantize(img, np.delete(PAL, r.get("without", []), axis=0))
        if "fill" in r:  # Fläche auf feste Palettenfarbe (Text bleibt lesbar)
            a = np.array(img)
            mid = a[size[1] // 2, size[0] // 2].copy()
            inner = a[3:-3, 3:-3]  # äußere 3 px sind Rahmen, auch wenn die Farbe gleich ist
            inner[(inner == mid).all(axis=2)] = [*PAL[r["fill"]], 255]
            img = Image.fromarray(a, "RGBA")
        out = res_to_fs(path)
        os.makedirs(os.path.dirname(out), exist_ok=True)
        img.save(out)
        return img
    if "shore" in r:  # Uferstreifen bzw. daraus abgeleitete Ecke
        pack, rel = r["shore"].split(":", 1)
        img = shore_strip(os.path.join(SRC, pack, "files", rel), 128, 32, r["span"])
        img = quantize(shore_corner(img, size[0]) if r.get("corner") else img)
        out = res_to_fs(path)
        os.makedirs(os.path.dirname(out), exist_ok=True)
        img.save(out)
        return img
    if "alpha_tile" in r:  # freigestellte Kachel ohne Zuschnitt
        pack, rel = r["alpha_tile"].split(":", 1)
        img = alpha_tile(os.path.join(SRC, pack, "files", rel), size[0], size[1])
        img = quantize(auto_levels(img, r["bright"]) if "bright" in r else img)
        out = res_to_fs(path)
        os.makedirs(os.path.dirname(out), exist_ok=True)
        img.save(out)
        return img
    if "panorama" in r or "clouds" in r:  # freigestelltes KI-Band -> nahtloses Panorama
        pack, rel = r.get("panorama", r.get("clouds")).split(":", 1)
        src = os.path.join(SRC, pack, "files", rel)
        if "clouds" in r:
            img = cloud_band(src, size[0], size[1], r.get("scale", 0.28))
        else:
            img = panorama(src, size[0], size[1], r.get("tiles", 1), r.get("rows", 1),
                           r.get("anchor", "bottom"))
        if "bright" in r:
            img = auto_levels(img, r["bright"])
        img = quantize(img)
        out = res_to_fs(path)
        os.makedirs(os.path.dirname(out), exist_ok=True)
        img.save(out)
        return img
    if "frames" in r:  # VFX-Streifen
        h = size[1]
        frames = [fit(harden_alpha(load_src(f)), (h, h)) for f in r["frames"]]
        img = Image.new("RGBA", (h * len(frames), h))
        for i, f in enumerate(frames):
            img.alpha_composite(f, (i * h, 0))
    else:
        layers = r["layers"] if "layers" in r else [r]
        img = None
        auto = r.get("levels", "/biomes/" in path)
        for layer in layers:
            li = load_src(layer)
            if auto and "val" not in layer and not str(layer.get("src", "")).startswith("self:"):
                li = auto_levels(li, r.get("bright", 0.5))
            if img is None:
                img = li
            else:
                li = fit(li, img.size) if li.size != img.size else li
                img.alpha_composite(li)
        if r.get("transparent"):
            img = make_transparent_rect(img, r["transparent"])
        if r.get("portrait"):
            img = portrait(img, size[0], r.get("bg"), r.get("head", 16))
        if size[0] == 0:  # Streifen mit freier Breite (VFX)
            size = [img.width * size[1] // img.height, size[1]]
        img = fit(harden_alpha(img), tuple(size))
    if r.get("palette", True):
        img = quantize(img)
    else:
        img = harden_alpha(img)
    if r.get("outline"):
        img = add_outline(img)
    out = res_to_fs(path)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    img.save(out)
    return img


def manifest():
    with open(os.path.join(ROOT, "assets", "manifest.json"), encoding="utf-8") as f:
        return json.load(f)


def build(filters):
    sys.path.insert(0, HERE)
    import recipes  # noqa: PLC0415
    import selfmade  # noqa: PLC0415

    m = manifest()
    built, gaps, errors = 0, [], []
    for path, size in m["gfx"].items():
        if filters and not any(f in path for f in filters):
            continue
        r = recipes.RECIPES.get(path)
        if r is None and selfmade.has(path):
            r = {"src": "self:" + path}
        if r is not None and _missing_ai_master(r):
            print("  übersprungen (KI-Master fehlt, Datei im Repo bleibt):", path)
            continue
        try:
            if r is None:
                gaps.append(path)
                selfmade.placeholder(path, size).save(_mk(path))
            else:
                run_recipe(path, r, size)
                built += 1
        except FileNotFoundError as e:
            errors.append(f"{path}: {e}")
    print(f"gebaut: {built}, Platzhalter: {len(gaps)}, Fehler: {len(errors)}")
    for g in gaps:
        print("  Platzhalter:", g)
    for e in errors:
        print("  FEHLER:", e)
    return 1 if errors else 0


def _missing_ai_master(r):
    """KI-generierte Quellen (Paket "elevenlabs") sind nicht per fetch_packs.py abrufbar."""
    for layer in r.get("layers", [r]):
        for spec in layer.values():  # gleich unter welchem Schlüssel (src, nine, sheet …)
            if isinstance(spec, str) and spec.startswith("elevenlabs:"):
                if not os.path.exists(os.path.join(SRC, "elevenlabs", "files",
                                                   spec.split(":", 1)[1])):
                    return True
    return False


def _mk(path):
    out = res_to_fs(path)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    return out


def contact_sheet(out, filters=()):
    m = manifest()
    items = [p for p in m["gfx"] if not filters or any(f in p for f in filters)]
    cell, cols = 136, 10
    rows = (len(items) + cols - 1) // cols
    sheet = Image.new("RGBA", (cell * cols, (cell + 12) * rows), pal(OUTLINE))
    d = ImageDraw.Draw(sheet)
    for i, p in enumerate(items):
        try:
            im = Image.open(res_to_fs(p)).convert("RGBA")
        except FileNotFoundError:
            continue
        if im.width > im.height * 1.5:  # Streifen: nur erste Frames
            im = im.crop((0, 0, min(im.width, im.height * 2), im.height))
        f = max(1, min(128 // im.width, 128 // im.height))
        im = scale_int(im, f)
        x, y = (i % cols) * cell, (i // cols) * (cell + 12)
        sheet.alpha_composite(im, (x + 4, y + 4))
        d.text((x + 2, y + cell - 2), p.split("/", 4)[-1][-22:], fill=(255, 255, 255, 255))
    sheet.save(out)
    print(out, sheet.size)


def main(argv):
    if len(argv) < 2:
        print(__doc__)
        return 2
    cmd = argv[1]
    if cmd == "build":
        return build(argv[2:])
    if cmd == "quantize":
        img = Image.open(argv[2]).convert("RGBA")
        if "--size" in argv:
            n = int(argv[argv.index("--size") + 1])
            img = fit(harden_alpha(img), (n, n))
        quantize(img).save(argv[3])
        return 0
    if cmd == "sheet":
        contact_sheet(argv[2], argv[3:])
        return 0
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
