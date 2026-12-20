#!/usr/bin/env python3
"""Lädt die Quell-Pakete (CC0/CC-BY) für die Asset-Pipeline nach build/asset_src/.

Sicherheit: Downloads sind nicht vertrauenswürdig. Jedes Paket landet in einem eigenen,
leeren Verzeichnis; aus ZIPs werden nur Bild-/Audio-/Font-/Text-Dateien entpackt
(Pfade bereinigt, nichts wird ausgeführt).

Aufruf:  python3 -I tools/assets/fetch_packs.py [paket ...]
"""
import os
import posixpath
import shutil
import sys
import urllib.request
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(ROOT, "build", "asset_src")
ALLOWED = {".png", ".ogg", ".wav", ".mp3", ".flac", ".ttf", ".otf", ".txt", ".md"}
OGA = "https://opengameart.org/sites/default/files/"

# id -> (URL, Unterordner im ZIP, der als Paketwurzel dient ("" = ZIP-Wurzel))
PACKS = {
    "dcss": (OGA + "Dungeon%20Crawl%20Stone%20Soup%20Full_0.zip",
             "Dungeon Crawl Stone Soup Full"),
    "kyrise": (OGA + "Kyrises_16x16_RPG_Icon_Pack_V1.2.zip",
               "Kyrise's 16x16 RPG Icon Pack - V1.2"),
    "shade_icons": (OGA + "16x16_assorted_rpg_icons_0.zip", "16x16 Assorted RPG Icons"),
    "shade_weapons": (OGA + "16x16_weapons_rpg_icons.zip", "16x16 Weapons RPG Icons"),
    "owlish": (OGA + "RPG_Icons_Pack_OwlishMedia.zip", ""),
}


def _safe_extract(zip_path, dest, root):
    with zipfile.ZipFile(zip_path) as z:
        for info in z.infolist():
            if info.is_dir():
                continue
            name = posixpath.normpath(info.filename.replace("\\", "/"))
            if name.startswith("../") or name.startswith("/") or ".." in name.split("/"):
                continue
            if root:
                if not name.startswith(root + "/"):
                    continue
                name = name[len(root) + 1:]
            if os.path.splitext(name)[1].lower() not in ALLOWED:
                continue
            out = os.path.join(dest, *name.split("/"))
            os.makedirs(os.path.dirname(out), exist_ok=True)
            with z.open(info) as src, open(out, "wb") as dst:
                shutil.copyfileobj(src, dst)


def fetch(pack_id):
    url, root = PACKS[pack_id]
    base = os.path.join(SRC, pack_id)
    files = os.path.join(base, "files")
    if os.path.isdir(files):
        print(f"[{pack_id}] vorhanden")
        return
    os.makedirs(base, exist_ok=True)
    zpath = os.path.join(base, "download.zip")
    print(f"[{pack_id}] lade {url}")
    with urllib.request.urlopen(url, timeout=300) as r, open(zpath, "wb") as f:
        shutil.copyfileobj(r, f)
    tmp = os.path.join(base, "files.tmp")
    shutil.rmtree(tmp, ignore_errors=True)
    os.makedirs(tmp)
    _safe_extract(zpath, tmp, root)
    os.rename(tmp, files)
    os.remove(zpath)


def main():
    os.makedirs(SRC, exist_ok=True)
    # Godot soll build/ nicht importieren.
    open(os.path.join(ROOT, "build", ".gdignore"), "a").close()
    for p in sys.argv[1:] or PACKS:
        fetch(p)


if __name__ == "__main__":
    main()
