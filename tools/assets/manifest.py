#!/usr/bin/env python3
"""Quelle der Wahrheit für stabile Asset-Pfade (docs/assets.md).

Erzeugt assets/manifest.json:  python3 tools/assets/manifest.py
Neue Einträge nur anhängen – Pfade nie umbenennen (andere Bereiche verweisen darauf).
"""
import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets/manifest.json")

BIOMES = ["forest", "cellar", "vault"]
SURFACES = ["wall", "wall_2", "floor", "ceiling", "door", "door_open", "grate",
            "stairs_down", "stairs_up", "pit"]
NO_CEILING = {"forest": ["ceiling", "stairs_up"]}

MONSTERS = {
    "forest": ["wolf", "bandit", "giant_spider", "boar"],
    "cellar": ["rat", "skeleton", "slime", "bat"],
    "vault": ["zombie", "golem", "dark_mage", "ghost", "lich"],
}
# v1.1 (additiv): IDs aus data/monsters, Levels-Gegner, Dialog-NPCs, Item-IDs aus data/items
MONSTERS["forest"] += ["bandit_archer", "druid", "treant", "ogre"]
MONSTERS["cellar"] += ["cultist", "ghoul", "giant_rat", "rat_king"]
MONSTERS["vault"] += ["skeleton", "skeleton_archer", "rune_golem", "wraith"]
# v1.10 (#80): eigene Sprites statt eingefärbter Leihgaben; Größe = Körpergröße im Kampf
MONSTERS["forest"] += ["bandit_leader"]
MONSTERS["vault"] += ["ink_shade"]
# v1.15 (additiv): Nordpass und Moor (docs/weltplan.md)
MONSTERS.update({"pass": ["mountain_troll"], "moor": ["bog_choker"]})
MONSTER_SIZE = {"rat": 48, "bat": 64, "giant_rat": 64, "slime": 72, "wolf": 80,
                "giant_spider": 88, "boar": 88, "ghoul": 88, "bandit_leader": 104,
                "wraith": 104, "skeleton_archer": 104, "rat_king": 128, "lich": 128, "rune_golem": 144, "golem": 144,
                "treant": 152, "ogre": 160,
                "mountain_troll": 184, "bog_choker": 176}  # alle übrigen (Menschengröße): 96
# v1.12 (#80): Ruhe- und Angriffsbild je Gegner -> Kantenlänge des Angriffsbilds
POSES = {"bandit": 100, "bandit_archer": 100, "bandit_leader": 108, "bat": 64, "boar": 96,
         "cultist": 100, "druid": 100, "ghost": 96, "ghoul": 118, "giant_rat": 68,
         "giant_spider": 88, "ogre": 180, "rat": 58, "rat_king": 128, "skeleton": 108,
         "slime": 72, "treant": 156, "wolf": 80, "wraith": 106, "zombie": 96,
         "ink_shade": 96, "rune_golem": 152, "skeleton_archer": 110, "lich": 150,
         "mountain_troll": 220, "bog_choker": 212}
NPCS = ["merchant", "innkeeper", "hermit", "guard", "priest",
        "signpost", "ghost", "chronicler", "velmor", "prisoner", "mayor"]
NPC_FIGURES = NPCS + ["ferryman"]  # v1.11 (#80): 96×96, gemalt; Fährmann neu (#81)
PORTRAITS = ([f"{c}_{i}" for c in ["warrior", "mage", "cleric", "rogue"] for i in range(1, 5)]
             + [f"npc_{n}" for n in NPCS] + ["npc_ferryman", "forest_hermit", "cellar_innkeeper"])
DECO = {
    "common": ["chest", "chest_open", "sign", "lever_up", "lever_down", "torch_wall",
               "button", "keyhole", "inscription", "note", "notebook"],
    "forest": ["bush", "stump", "mushrooms", "campfire", "signpost", "rock",
               "border_stone", "flood_stone", "well_slab", "barge", "threshold"],
    "inn": ["bed", "table", "guestbook", "window", "chalk"],
    "cellar": ["barrel", "crate", "shelf", "cobweb", "bottles", "bones"],
    "vault": ["altar", "statue", "bones", "crystal", "portal", "sarcophagus", "niche", "tablet",
              "memorial"],
}
ITEMS = ["sword", "dagger", "axe", "mace", "staff", "bow", "shield", "helmet",
         "armor_leather", "armor_chain", "robe", "boots", "gloves", "ring", "amulet",
         "potion_health", "potion_mana", "potion_antidote", "key", "key_gold", "scroll",
         "book", "gold", "food", "torch", "wood", "stone", "ore", "herb", "gem", "bone",
         "pelt",
         "amulet_wisdom", "antidote", "battle_axe", "cage_key", "cellar_key", "chain_mail",
         "crowbar", "fog_herb", "forest_key", "iron_helm", "iron_shield", "leather_armor",
         "leather_boots", "leather_cap", "leather_gloves", "lockpick", "long_bow", "long_sword",
         "names_book", "oak_staff", "plate_armor", "potion_heal", "potion_minor_heal", "ration",
         "ring_vigor", "rusty_key", "scroll_revive", "seal_moon", "seal_star", "seal_sun",
         "short_bow", "short_sword", "sling", "smelling_salts", "spear", "ulf_ring", "vault_key",
         "war_hammer", "wine_key", "wooden_shield"]
SPELLS = ["fireball", "flame", "ice_shard", "frost", "lightning", "chain_lightning",
          "magic_missile", "heal", "heal_all", "cure", "holy_light", "shield", "haste",
          "bless", "sleep", "light", "poison", "entangle", "regen", "silence",
          "levitate", "recall", "detect_secrets", "disintegrate", "revive"]
SCHOOLS = ["fire", "ice", "lightning", "arcane", "holy", "nature"]
STATUS = ["poison", "sleep", "paralyze", "silence", "blind", "shield", "haste", "bless",
          "regen"]
UI_ICONS = ["hp", "mp", "xp", "gold", "attack", "defend", "flee", "spellbook", "inventory",
            "map", "quest", "settings"]
VFX = ["slash", "hit", "fire", "ice", "lightning", "arcane", "holy", "nature", "poison",
       "heal", "buff", "debuff", "death"]
SFX = ["step_forest", "step_cellar", "step_vault", "bump", "stairs", "fall",
       "door_open", "door_close", "door_locked", "grate", "lever", "chest_open", "trap",
       "secret", "pickup_gold", "pickup_item", "potion",
       "swing", "hit", "hit_crit", "miss", "block", "monster_hurt", "monster_die",
       "party_hurt", "party_die", "victory", "defeat",
       "spell_fire", "spell_ice", "spell_lightning", "spell_arcane", "spell_holy",
       "spell_nature", "spell_heal", "spell_buff", "spell_fail",
       "ui_click", "ui_hover", "ui_confirm", "ui_cancel", "ui_error", "ui_open", "ui_close",
       "level_up", "quest_update"]
# v1.2 (additiv): gegnerspezifische Laute je ID aus data/monsters (KI-generiert, ElevenLabs)
MONSTER_SFX = ["bandit", "bandit_archer", "bandit_leader", "bat", "boar", "cultist", "druid",
               "ghost", "ghoul", "giant_rat", "giant_spider", "ink_shade", "ogre", "rat",
               "rat_king", "rune_golem", "skeleton", "skeleton_archer", "slime", "treant",
               "velmor", "wolf", "wraith", "zombie", "mountain_troll", "bog_choker"]
# v1.3 (additiv): Wald im W7-Stil – freistehende Sprites/Boden/Panorama (KI, ElevenLabs)
FOREST_W7 = ([(f"tree_{i}", [128, 192]) for i in range(1, 9)]
             + [(f"ground_{i}", [128, 128]) for i in range(1, 5)]
             + [("backdrop", [800, 80])]
             + [(f"deco_{d}", [64, 64]) for d in
                ["bush", "fern", "mushrooms", "log", "rock", "grass"]])
# v1.5 (additiv): Himmel (#76) und zufällige Umgebungsgeräusche (#75, Test je Biom)
SKY = {"res://assets/gfx/biomes/forest/w7/backdrop_treeline.png": [800, 80],
       "res://assets/gfx/sky/clouds.png": [800, 60]}
AMBIENT_RANDOM = [
    "forest_owl", "forest_wolf", "forest_branch", "forest_crows", "forest_scream",
    "forest_wind", "forest_bell", "forest_rustle", "forest_footsteps", "forest_growl",
    "forest_treecreak", "forest_wings", "forest_nightbird",
    "cellar_drips", "cellar_chains", "cellar_scratch", "cellar_footsteps", "cellar_thud",
    "cellar_whisper", "cellar_rats", "cellar_beam", "cellar_door", "cellar_groan",
    "cellar_metal", "cellar_pebbles", "cellar_knock",
    "vault_scream", "vault_stone", "vault_whispers", "vault_murmur", "vault_breath",
    "vault_crystal", "vault_rumble", "vault_bones", "vault_toll", "vault_sigh",
    "vault_footsteps", "vault_draft", "vault_stonedrop"]
# v1.6 (additiv): Wetter (#77) und Tageszeit-Icons (#76)
WEATHER_GFX = ([("rain_1", [2, 8]), ("rain_2", [2, 12]), ("rain_3", [3, 16])]
               + [(f"snow_{i}", [s, s]) for i, s in enumerate([2, 2, 3, 3, 5, 5], 1)]
               + [(f"leaf_{n}{f}", [6, 6]) for n in range(1, 5) for f in "ab"]
               + [("dust_1", [2, 2]), ("puddles", [128, 128]), ("snow_cover", [128, 128])]
               + [(f"snow_patch_{i}", [64, 64]) for i in range(1, 4)])
HUD_ICONS = ["time_dawn", "time_day", "time_dusk", "time_night",
             "weather_clear", "weather_wind", "weather_rain", "weather_snow", "weather_fog"]
WEATHER_LOOPS = ["rain_light", "rain_heavy", "wind", "snow", "night_forest"]
# v1.7 (additiv): Wasser (#81, docs/adr/0003-water.md)
WATER_GFX = {"water/water_1": [128, 128], "water/water_2": [128, 128],
             "water/shallow": [128, 128], "water/shore_n": [128, 32],
             "water/shore_corner": [32, 32], "icons/items/boat": [24, 24],
             **{f"icons/items/crypt_{i}": [24, 24] for i in ("mace", "key", "ring")}}
WATER_GFX.update({f"biomes/forest/clutter/{m}_{i}": [64, 64]
                  for m in ("reeds", "water_stones") for i in range(1, 4)})
# v1.13 (additiv): erster Turm (docs/story.md)
WATER_GFX.update({"deco/forest/tower": [280, 416], "deco/forest/tower_open": [280, 416],
                  "deco/vault/pin_table": [96, 96], "deco/vault/slit_window": [96, 96],
                  "deco/vault/wall_marks": [96, 96],
                  "icons/items/iron_rod": [24, 24], "icons/items/iron_ruler": [24, 24]})
WATER_GFX.update({f"biomes/tower/{n}": [48 if n == "pillar" else 128, 128] for n in (
    "wall", "wall_2", "floor", "ceiling", "stairs_up", "arch", "pillar")})
# v1.14 (additiv): Stadt Hagenbrück (docs/weltplan.md)
WATER_GFX.update({f"biomes/town/{n}": [128, 128] for n in (
    "wall", "wall_2", "wall_3", "upper", "upper_2", "roof", "stone", "floor", "floor_2", "door",
    "door_open", "gate_view")})
WATER_GFX.update({f"deco/town/{n}": [96, 96] for n in (
    "house_door", "well", "cart", "stall", "jug_sign", "peat", "trough")})
for _n in ("gate_guard", "gate_warden", "carter", "peat_cutter"):
    WATER_GFX.update({f"npc/{_n}": [96, 96], f"portraits/npc_{_n}": [64, 64]})
WATER_GFX.update({f"biomes/{n}": [128, 128] for n in (
    "pass/wall", "pass/wall_2", "pass/floor", "moor/floor", "moor/water_1", "moor/water_2",
    "moor/planks")})
# v1.17 (additiv): Südbrücke
WATER_GFX.update({"deco/bridge/pier": [160, 160], "deco/bridge/hoist": [128, 128],
                  "deco/bridge/boots": [96, 96], "deco/bridge/stones": [96, 96],
                  "biomes/bridge/parapet": [128, 128], "biomes/bridge/foam": [128, 128],
                  "biomes/bridge/water_1": [128, 128], "biomes/bridge/water_2": [128, 128]})
for _n in ("bridge_master", "turnip_merchant", "widow", "child"):
    WATER_GFX.update({f"npc/{_n}": [96, 96], f"portraits/npc_{_n}": [64, 64]})
# v1.16 (additiv): Untergründe für alle Karten
WATER_GFX.update({f"biomes/ground/{n}": [128, 128] for n in ("earth", "mud", "grass", "rock", "rubble")})
WATER_GFX.update({"biomes/moor/tree_1": [160, 160], "biomes/moor/tree_2": [160, 160],
                  "biomes/moor/tree_3": [160, 160],
                  "deco/pass/rockslide": [128, 128]})
WATER_SFX = ["ambient/water_lake", "splash_1", "splash_2"]
# v1.8 (additiv): UI-Skin (#80), 9-Slice-Texturen für data/ui/skin.tres und Titelbild
# Bücherregal im Feld unten rechts und Symbole der Steinknöpfe darunter
BOOK_NICHE = [112, 71]
STONE_ICONS = ["camp", "home"]
UI_SKIN = {"panel": [32, 32], "window": [32, 32], "dialog_box": [32, 32],
           "slot_frame": [32, 32], "portrait_frame": [32, 32], "combat_panel": [32, 32],
           "combat_panel_active": [32, 32],
           "title_bar": [36, 16], "line_edit": [32, 14], "button_normal": [36, 18],
           "button_hover": [36, 18], "button_pressed": [36, 18], "button_disabled": [36, 18],
           "view_frame": [48, 48], "title_bg": [640, 360],
           "frame_pillar": [112, 250], "frame_ground": [128, 128],
           "book_page": [400, 250]}  # Forscherbuch, selfmade.py
# v1.4 (additiv): Boden-Clutter je Biom, 3 Varianten pro Motiv (KI, ElevenLabs), 64×64
CLUTTER = {
    "forest": ["stones", "mushrooms", "leaves", "twigs", "tufts", "roots", "moss"],
    "cellar": ["rubble", "bones", "shards", "puddles", "straw", "containers"],
    "vault": ["bonepiles", "urns", "dust", "candles", "crystals"],
}
MUSIC = ["forest", "cellar", "vault", "combat", "boss", "title", "town"]
AMBIENT = BIOMES
FONTS = ["Alegreya-SemiBold", "Alegreya-ExtraBold", "PublicPixel"]


def entries():
    gfx = {}
    for b in BIOMES:
        for s in SURFACES:
            if s not in NO_CEILING.get(b, []):
                old = b == "forest" and s in ("wall", "wall_2", "floor")
                n = 64 if old else 128  # v1.12 (#80): Keller, Gewölbe gemalt
                gfx[f"res://assets/gfx/biomes/{b}/{s}.png"] = [n, n]
    for b, w in (("cellar", 48), ("vault", 40)):  # Paket E: Bögen und Säulen
        gfx[f"res://assets/gfx/biomes/{b}/arch.png"] = [128, 128]
        gfx[f"res://assets/gfx/biomes/{b}/pillar.png"] = [w, 128]
    for b, ids in MONSTERS.items():
        for m in ids:
            n = MONSTER_SIZE.get(m, 96)
            gfx[f"res://assets/gfx/monsters/{b}/{m}.png"] = [n, n]
            if m in POSES and (b, m) != ("cellar", "skeleton"):  # Kampfposen; Angriffsbild so groß, wie die Pose braucht
                gfx[f"res://assets/gfx/monsters/{b}/{m}_idle.png"] = [n, n]
                gfx[f"res://assets/gfx/monsters/{b}/{m}_attack.png"] = [POSES[m]] * 2
    for n in NPC_FIGURES:
        gfx[f"res://assets/gfx/npc/{n}.png"] = [96, 96]
    for p in PORTRAITS:
        gfx[f"res://assets/gfx/portraits/{p}.png"] = [64, 64]  # Party-Slot skaliert auf 32
    for folder, ids in DECO.items():
        for d in ids:
            n = 32 if d in ("note", "notebook") else 96
            gfx[f"res://assets/gfx/deco/{folder}/{d}.png"] = [n, n]
    for folder, ids in [("items", ITEMS), ("spells", SPELLS), ("schools", SCHOOLS),
                        ("status", STATUS), ("ui", UI_ICONS)]:
        n = 16 if folder in ("status", "ui") else 24  # v1.9 (#80): KI-Icons
        for i in ids:
            gfx[f"res://assets/gfx/icons/{folder}/{i}.png"] = [n, n]
    for b, motifs in CLUTTER.items():
        for m in motifs:
            for i in range(1, 4):
                gfx[f"res://assets/gfx/biomes/{b}/clutter/{m}_{i}.png"] = [64, 64]
    for name, sz in FOREST_W7:
        gfx[f"res://assets/gfx/biomes/forest/w7/{name}.png"] = sz
    gfx.update(SKY)
    for name, sz in UI_SKIN.items():
        gfx[f"res://assets/gfx/ui/{name}.png"] = sz
    gfx["res://assets/gfx/ui/book_niche.png"] = BOOK_NICHE
    for name in STONE_ICONS:
        gfx[f"res://assets/gfx/icons/ui/{name}.png"] = [16, 16]
    for name, sz in WATER_GFX.items():
        gfx[f"res://assets/gfx/{name}.png"] = sz
    for name, sz in WEATHER_GFX:
        gfx[f"res://assets/gfx/weather/{name}.png"] = sz
    for i in HUD_ICONS:
        gfx[f"res://assets/gfx/icons/ui/{i}.png"] = [16, 16]
    # VFX: Höhe 64, Breite = Vielfaches von 64 (Frames = Breite / Höhe) -> nur Höhe fix.
    for v in VFX:
        gfx[f"res://assets/gfx/vfx/{v}.png"] = [0, 64]
    audio = [f"res://assets/sfx/{s}.ogg" for s in SFX]
    audio += [f"res://assets/sfx/ambient/{a}.ogg" for a in AMBIENT]
    audio += [f"res://assets/music/{m}.ogg" for m in MUSIC]
    audio += [f"res://assets/sfx/monster/{m}.ogg" for m in MONSTER_SFX]
    audio += [f"res://assets/sfx/random/{a}.ogg" for a in AMBIENT_RANDOM]
    audio += [f"res://assets/sfx/ambient/weather/{w}.ogg" for w in WEATHER_LOOPS]
    audio += [f"res://assets/sfx/{w}.ogg" for w in WATER_SFX]
    return gfx, audio


def main():
    gfx, audio = entries()
    data = {
        "version": 1,
        "comment": "Generiert von tools/assets/manifest.py - siehe docs/assets.md",
        "gfx": gfx,
        "audio": audio,
        "fonts": [f"res://assets/fonts/{f}.ttf" for f in FONTS],
    }
    with open(OUT, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=1, ensure_ascii=False)
        f.write("\n")
    print(f"{len(gfx)} Grafiken, {len(audio)} Audio -> {OUT}")


if __name__ == "__main__":
    main()
