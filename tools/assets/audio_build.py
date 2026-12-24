#!/usr/bin/env python3
"""Audio-Pipeline (#16): Quellen (build/asset_src) -> .ogg an Manifest-Pfaden.

Je Datei: Stille am Anfang abschneiden, optional kürzen/ausblenden/filtern,
Spitzenpegel normalisieren (-1 dBFS) plus Gain je Gruppe, Ogg Vorbis
(SFX mono q4, Ambient mono q2, Musik stereo q3). Braucht ffmpeg.

Aufruf:  python3 -I tools/assets/audio_build.py [filter ...]
"""
import json
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
SRC = os.path.join(ROOT, "build", "asset_src")

KR = "kenney_rpg:OGG/"
KI = "kenney_iface:Audio/"
RP = "rpg_sound_pack:"
RR = "rd_rpg:"
RW = "rd_wood:"
RC = "rd_creature:"
MG = "jaggedstone_magic:"
WB = "wobbleboxx:"

# id -> (Quelle, Optionen). Optionen: gain (dB), af (zusätzliche ffmpeg-Filter),
# max (Sekunden), fade (Ausblenden am Ende, s), speed (Tonhöhe/Tempo-Faktor)
SFX = {
    "step_forest": (KR + "footstep03.ogg", {"af": "lowpass=f=1600", "gain": -6}),
    "step_cellar": (KR + "footstep00.ogg", {"gain": -6}),
    "step_vault": (KR + "footstep05.ogg", {"af": "aecho=0.8:0.6:60|120:0.35|0.2", "gain": -6}),
    "bump": (RR + "stones_01.ogg", {"gain": -6, "max": 0.6, "fade": 0.2}),
    "stairs": (KR + "creak1.ogg", {"gain": -3}),
    "fall": (RW + "wood_falling_01.ogg", {"max": 1.5, "fade": 0.4}),
    "door_open": (KR + "doorOpen_1.ogg", {}),
    "door_close": (KR + "doorClose_1.ogg", {}),
    "door_locked": (RR + "lock_01.ogg", {}),
    "grate": (RW + "metal_open_01.ogg", {"max": 2.0, "fade": 0.5}),
    "lever": (KR + "metalLatch.ogg", {}),
    "chest_open": (KR + "creak2.ogg", {}),
    "trap": (RW + "metal_spring_01.ogg", {}),
    "secret": (RR + "stones_03.ogg", {"af": "lowpass=f=2500", "max": 2.0, "fade": 0.5}),
    "pickup_gold": (KR + "handleCoins.ogg", {}),
    "pickup_item": (RP + "inventory/cloth.wav", {}),
    "potion": (RP + "inventory/bubble.wav", {}),
    "swing": (RP + "battle/swing.wav", {}),
    "hit": (RR + "blade_01.ogg", {}),
    "hit_crit": (RR + "blade_03.ogg", {"af": "bass=g=4"}),
    "miss": (RP + "battle/swing2.wav", {"gain": -5}),
    "block": (RW + "metal_hit_01.ogg", {"max": 1.0, "fade": 0.3}),
    "monster_hurt": (RC + "hurt_02.ogg", {}),
    "monster_die": (RR + "creature_die_01.ogg", {}),
    "party_hurt": (RC + "grunt_02.ogg", {}),
    "party_die": (RC + "grunt_05.ogg", {"speed": 0.8}),
    "victory": (WB + "Rise03.aif", {"max": 2.5, "fade": 0.6}),
    "defeat": (WB + "Downer01.aif", {"max": 3.0, "fade": 0.8}),
    # spell_fire/ice/lightning/arcane/holy/heal (+ spell_poison, spell_resurrection):
    # ElevenLabs-Sounds des Projektinhabers (CREDITS.md), nicht hier neu bauen.
    "spell_nature": (MG + "magical_5.ogg", {"af": "lowpass=f=4000"}),
    "spell_buff": (MG + "magical_6_0.ogg", {}),
    "spell_fail": (KI + "error_004.ogg", {"gain": -4}),
    "ui_click": (KI + "click_001.ogg", {"gain": -6}),
    "ui_hover": (KI + "tick_001.ogg", {"gain": -10}),
    "ui_confirm": (KI + "confirmation_001.ogg", {"gain": -6}),
    "ui_cancel": (KI + "back_001.ogg", {"gain": -6}),
    "ui_error": (KI + "error_001.ogg", {"gain": -6}),
    "ui_open": (KI + "open_001.ogg", {"gain": -6}),
    "ui_close": (KI + "close_001.ogg", {"gain": -6}),
    "level_up": (WB + "Rise01.aif", {"max": 2.5, "fade": 0.6}),
    "quest_update": (KI + "confirmation_002.ogg", {"gain": -4}),
}
# Gegnerlaute (KI-generiert mit ElevenLabs Sound Effects v3, Prompts in CREDITS.md).
# Die MP3-Master liegen nur lokal unter build/asset_src/elevenlabs/files/monster/ und sind
# nicht per fetch_packs.py abrufbar; fehlt ein Master, bleibt die .ogg im Repo unverändert.
EL = "elevenlabs:monster/"
MONSTER = {m: (EL + m + ".mp3", {"gain": -2}) for m in [
    "bandit", "bandit_archer", "bandit_leader", "bat", "boar", "cultist", "druid", "ghost",
    "ghoul", "giant_rat", "giant_spider", "ink_shade", "ogre", "rat", "rat_king",
    "rune_golem", "skeleton", "skeleton_archer", "slime", "treant", "velmor", "wolf",
    "wraith", "zombie"]}
# Ohne neue Generierung: Laute verwandter Gegner, tiefer und langsamer
MONSTER["mountain_troll"] = ("repo:ogre.ogg", {"speed": 0.72, "gain": -1})
MONSTER["bog_choker"] = ("repo:slime.ogg", {"speed": 0.55, "gain": -1})
# Zufällige Umgebungsgeräusche je Biom (#75, KI-generiert mit ElevenLabs Sound Effects v3,
# Prompts in CREDITS.md). Lautheitsnormalisiert auf -24 LUFS (leiser als Spiel-SFX, wirkt
# entfernt), Master nur lokal unter build/asset_src/elevenlabs/files/ambient/.
EA = "elevenlabs:ambient/"
AMBIENT_RANDOM = {k: (EA + k + ".mp3", {"lufs": -24, "fade_end": 0.3}) for k in [
    "forest_owl", "forest_wolf", "forest_branch", "forest_crows", "forest_scream",
    "forest_wind", "forest_bell", "forest_rustle", "forest_footsteps", "forest_growl",
    "forest_treecreak", "forest_wings", "forest_nightbird",
    "cellar_drips", "cellar_chains", "cellar_scratch", "cellar_footsteps", "cellar_thud",
    "cellar_whisper", "cellar_rats", "cellar_beam", "cellar_door", "cellar_groan",
    "cellar_metal", "cellar_pebbles", "cellar_knock",
    "vault_scream", "vault_stone", "vault_whispers", "vault_murmur", "vault_breath",
    "vault_crystal", "vault_rumble", "vault_bones", "vault_toll", "vault_sigh",
    "vault_footsteps", "vault_draft", "vault_stonedrop"]}
# Wetter- und Nacht-Loops (#77, KI, Sound Effects v3 mit loop=true, 24 s): nahtlos, daher
# weder Stille entfernt noch ausgeblendet; Lautheit -18 LUFS, mono.
EW = "elevenlabs:weather/"
WEATHER_LOOPS = {k: (EW + k + ".mp3", {"lufs": -18, "loop_xfade": 0.05}) for k in [
    "rain_light", "rain_heavy", "wind", "snow", "night_forest"]}
EWA = "elevenlabs:water/"  # Wasser (#81): leiser See-Loop, zwei Platscher
AMBIENT = {
    "forest": ("ambient:Forest_Ambience.mp3", {"gain": -4}),
    "cellar": ("ambient:atmosbasement.mp3_.flac", {"gain": -4}),
    "vault": ("ambient:dungeon_ambient_1_0.ogg", {"gain": -4}),
}
MUSIC = {
    "forest": ("music:GameMusic_ForestTheme_24_0.mp3", {"gain": -2}),
    "cellar": ("music:Memoraphile - Spooky Dungeon_0.ogg", {"gain": -2}),
    "vault": ("music:dungeon002_0.ogg", {"gain": -2}),
    "combat": ("music:battleThemeA.mp3", {"gain": -2}),
    "boss": ("music:Juhani Junkala - Epic Boss Battle [Seamlessly Looping].wav", {"gain": -2}),
    "title": ("music:song21_0.mp3", {"gain": -2}),
    "town": ("music:TownTheme.mp3", {"gain": -2}),
}


def _src(spec):
    pack, rel = spec.split(":", 1)
    if pack == "repo":  # fertiger Laut aus dem Repo
        return os.path.join(ROOT, "assets", "sfx", "monster", rel)
    return os.path.join(SRC, pack, "files", rel)


def _peak_db(path, af):
    cmd = ["ffmpeg", "-hide_banner", "-nostats", "-i", path, "-af",
           ",".join(af + ["volumedetect"]), "-f", "null", "-"]
    out = subprocess.run(cmd, capture_output=True, text=True, check=True).stderr
    m = re.search(r"max_volume: (-?[\d.]+) dB", out)
    return float(m.group(1)) if m else 0.0


def _lufs(path, af):
    cmd = ["ffmpeg", "-hide_banner", "-nostats", "-i", path, "-af",
           ",".join(af + ["ebur128"]), "-f", "null", "-"]
    out = subprocess.run(cmd, capture_output=True, text=True, check=True).stderr
    return float(re.findall(r"I:\s+(-?[\d.]+) LUFS", out)[-1])


def _encode_loop(src, out, af, seconds, quality):
    """Gefiltertes Mono-Signal dekodieren, die ersten `seconds` entfernen und als Überblendung
    auf das Ende legen (Ende läuft stetig in den neuen Anfang), dann als Ogg kodieren."""
    import numpy as np  # noqa: PLC0415 (nur für Loops nötig)

    dec = ["ffmpeg", "-v", "error", "-i", src, "-af", ",".join(af), "-ac", "1", "-ar", "44100",
           "-f", "f32le", "-"]
    x = np.frombuffer(subprocess.run(dec, capture_output=True, check=True).stdout, np.float32)
    n = int(seconds * 44100)
    t = np.linspace(0.0, 1.0, n, dtype=np.float32)
    y = x[n:].copy()
    y[-n:] = x[-n:] * np.sqrt(1.0 - t) + x[:n] * np.sqrt(t)  # gleichleistende Überblendung
    enc = ["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", "44100", "-ac", "1", "-i", "-",
           "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", quality, out]
    subprocess.run(enc, input=np.clip(y, -1, 1).tobytes(), check=True)


def build_one(out_res, spec, opts, kind):
    src = _src(spec)
    out = os.path.join(ROOT, out_res.replace("res://", ""))
    os.makedirs(os.path.dirname(out), exist_ok=True)
    af = []
    if kind == "sfx":
        af.append("silenceremove=start_periods=1:start_threshold=-50dB")
    if "speed" in opts:
        af.append(f"asetrate=44100*{opts['speed']},aresample=44100")
    if "af" in opts:
        af.append(opts["af"])
    if "max" in opts:
        af.append(f"atrim=0:{opts['max']}")
    if "fade" in opts and "max" in opts:
        af.append(f"afade=t=out:st={opts['max'] - opts['fade']}:d={opts['fade']}")
    if "fade_end" in opts:  # Ende weich ausblenden (Dauer aus der Quelle)
        dur = float(subprocess.run(
            ["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0",
             src], capture_output=True, text=True, check=True).stdout)
        af.append(f"afade=t=out:st={max(0.0, dur - opts['fade_end']):.2f}:d={opts['fade_end']}")
    if "lufs" in opts and kind == "ambient":  # Loops: feste Verstärkung, Naht bleibt intakt
        af.append("pan=mono|c0=0.5*c0+0.5*c1")  # Lautheit am Mono-Ergebnis messen
        af.append(f"volume={opts['lufs'] - _lufs(src, af):.2f}dB")
        af.append("alimiter=limit=0.6:level=false:attack=1:release=20")  # Tropfen-Spitzen
    elif "lufs" in opts:  # Lautheit statt Spitzenpegel angleichen (Einzelgeräusche)
        af.append(f"loudnorm=I={opts['lufs']}:TP=-2:LRA=11")
        af.append("alimiter=limit=0.6:level=false")  # Spitzen unter ~-3 dBTP (nach Vorbis)
    else:
        peak = _peak_db(src, af)
        gain = -1.0 - peak + opts.get("gain", 0.0)
        af.append(f"volume={gain:.2f}dB")
    channels, quality = {"sfx": ("1", "4"), "ambient": ("1", "2"), "music": ("2", "3")}[kind]
    if opts.get("loop_xfade"):  # Naht glätten: Anfang in das Ende überblenden (nahtloser Loop)
        _encode_loop(src, out, af, opts["loop_xfade"], quality)
        return
    cmd = ["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", src, "-vn",
           "-map_metadata", "-1", "-af", ",".join(af), "-ac", channels, "-ar", "44100",
           "-c:a", "libvorbis", "-q:a", quality, out]
    subprocess.run(cmd, check=True)


def main(filters):
    jobs = [(f"res://assets/sfx/{k}.ogg", s, o, "sfx") for k, (s, o) in SFX.items()]
    jobs += [(f"res://assets/sfx/monster/{k}.ogg", s, o, "sfx") for k, (s, o) in MONSTER.items()]
    jobs += [(f"res://assets/sfx/ambient/{k}.ogg", s, o, "ambient") for k, (s, o) in AMBIENT.items()]
    jobs += [(f"res://assets/sfx/ambient/weather/{k}.ogg", s, o, "ambient")
             for k, (s, o) in WEATHER_LOOPS.items()]
    jobs += [("res://assets/sfx/ambient/water_lake.ogg", EWA + "water_lake.mp3",
              {"lufs": -20, "loop_xfade": 0.05}, "ambient")]
    jobs += [(f"res://assets/sfx/splash_{i}.ogg", EWA + f"splash_{i}.mp3", {"gain": -6}, "sfx")
             for i in (1, 2)]
    jobs += [(f"res://assets/sfx/random/{k}.ogg", s, o, "sfx")
             for k, (s, o) in AMBIENT_RANDOM.items()]
    jobs += [(f"res://assets/music/{k}.ogg", s, o, "music") for k, (s, o) in MUSIC.items()]
    with open(os.path.join(ROOT, "assets", "manifest.json"), encoding="utf-8") as f:
        wanted = set(json.load(f)["audio"])
    missing = wanted - {j[0] for j in jobs}
    errors = 0
    for out_res, spec, opts, kind in jobs:
        if filters and not any(x in out_res for x in filters):
            continue
        if spec.startswith("elevenlabs:") and not os.path.exists(_src(spec)):
            print("übersprungen (KI-Master fehlt, Datei im Repo bleibt):", out_res)
            continue
        try:
            build_one(out_res, spec, opts, kind)
            print("ok ", out_res)
        except (subprocess.CalledProcessError, FileNotFoundError) as e:
            errors += 1
            print("FEHLER", out_res, e)
    for m in sorted(missing):
        print("ohne Rezept:", m)
    return 1 if errors or missing else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
