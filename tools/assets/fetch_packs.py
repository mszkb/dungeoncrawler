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
import urllib.parse
import urllib.request
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(ROOT, "build", "asset_src")
ALLOWED = {".png", ".ogg", ".wav", ".mp3", ".flac", ".aif", ".aiff", ".ttf", ".otf", ".txt",
           ".md"}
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
    # --- Audio (alle CC0) ---
    "kenney_rpg": (OGA + "RPGsounds_Kenney.zip", ""),
    "kenney_iface": (OGA + "kenney_interfaceSounds.zip", ""),
    "rpg_sound_pack": (OGA + "rpg_sound_pack.zip", "RPG Sound Pack"),
    "rd_rpg": (OGA + "80-CC0-RPG-SFX_0.zip", ""),
    "rd_wood": (OGA + "100-CC0-wood-metal-SFX.zip", ""),
    "rd_creature": (OGA + "80-CC0-creature-SFX_0.zip", ""),
    "wobbleboxx": (OGA + "SoundPack01.zip", ""),
}

# id -> Liste von Einzeldateien (URL); landen direkt in files/
FILES = {
    "jaggedstone_magic": [OGA + f"magical_{n}.ogg" for n in ("1_0", "2", "3", "4", "5", "6_0")],
    "music": [
        OGA + "GameMusic_ForestTheme_24_0.mp3",  # cynicmusic, Dark Forest Theme (CC0)
        OGA + "Memoraphile%20-%20Spooky%20Dungeon_0.ogg",  # You're Perfect Studio (CC0)
        OGA + "song21_0.mp3",  # cynicmusic, Mysterious Ambience (CC0)
        OGA + "battleThemeA.mp3",  # cynicmusic, Battle Theme A (CC0)
        OGA + "Juhani%20Junkala%20-%20Epic%20Boss%20Battle%20%5BSeamlessly%20Looping%5D.wav",
        OGA + "TownTheme.mp3",  # cynicmusic, Town Theme RPG (CC0)
        OGA + "dungeon002_0.ogg",  # yd, Dungeon Ambience (CC0)
    ],
    "ambient": [
        OGA + "Forest_Ambience.mp3",  # TinyWorlds (CC0)
        OGA + "atmosbasement.mp3_.flac",  # qubodup, Dripping water loop (CC0)
        OGA + "dungeon_ambient_1_0.ogg",  # JaggedStone, Loopable Dungeon Ambience (CC0)
    ],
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


def fetch_files(group):
    files = os.path.join(SRC, group, "files")
    os.makedirs(files, exist_ok=True)
    for url in FILES[group]:
        name = urllib.parse.unquote(url.rsplit("/", 1)[1])
        if os.path.splitext(name)[1].lower() not in ALLOWED or "/" in name:
            continue
        out = os.path.join(files, name)
        if os.path.exists(out):
            continue
        print(f"[{group}] lade {name}")
        with urllib.request.urlopen(url, timeout=600) as r, open(out + ".part", "wb") as f:
            shutil.copyfileobj(r, f)
        os.rename(out + ".part", out)


def main():
    os.makedirs(SRC, exist_ok=True)
    # Godot soll build/ nicht importieren.
    open(os.path.join(ROOT, "build", ".gdignore"), "a").close()
    for p in sys.argv[1:] or list(PACKS) + list(FILES):
        if p in FILES:
            fetch_files(p)
        else:
            fetch(p)


if __name__ == "__main__":
    main()
