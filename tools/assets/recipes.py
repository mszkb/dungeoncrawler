"""Rezepte: Manifest-Pfad -> Quelle + Verarbeitung (siehe pipeline.py).

Quellen ("paket:pfad"): Pakete aus fetch_packs.py (build/asset_src/<paket>/files/),
"self:<name>" = selbst erzeugt (selfmade.py, CC0), "out:<res-pfad>" = bereits gebaute Datei.
Felder: grid=[spalte, zeile, zelle], crop=[x,y,w,h], hue (Grad), sat, val, tint (Palette-
Index für weiße Silhouetten), flip, layers=[...], transparent=[x,y,w,h] (nach Skalierung
der Quelle, also im Quell-Pixelraster), portrait/bg/head, frames=[...] (VFX),
outline (1 px), palette (Standard: an).

Lizenzen je Paket: CREDITS.md / assets/third_party/<paket>/.
"""

B = "res://assets/gfx/biomes/"
M = "res://assets/gfx/monsters/"
I16 = "res://assets/gfx/icons/"
W = "dcss:dungeon/wall/"
F = "dcss:dungeon/floor/"
MON = "dcss:monster/"

RECIPES = {}


def r(path, **kw):
    RECIPES[path] = kw


def src(s, **kw):
    d = {"src": s}
    d.update(kw)
    return d


# ------------------------------------------------------------------ Biom: Keller (#12)
r(B + "cellar/wall.png", src=W + "brick_brown_0.png", sat=0.7, hue=-4, bright=0.34)
r(B + "cellar/wall_2.png", src=W + "brick_brown_3.png", sat=0.7, hue=-4, bright=0.34)
r(B + "cellar/floor.png", src=F + "tomb_1_new.png")
r(B + "cellar/ceiling.png", src=W + "brick_dark_0.png", bright=0.4)
r(B + "cellar/door.png", src="dcss:dungeon/doors/closed_door.png")
r(B + "cellar/door_open.png", src="dcss:dungeon/doors/open_door.png",
  transparent=[8, 7, 16, 25])
r(B + "cellar/grate.png", src="self:grate_iron")
r(B + "cellar/stairs_down.png", src="dcss:dungeon/gateways/stone_stairs_down.png")
r(B + "cellar/stairs_up.png", src="self:hatch_cellar")
r(B + "cellar/pit.png", layers=[src(F + "tomb_1_new.png"), src("self:pit_hole")])

# ------------------------------------------------------------------ Biom: Gewölbe (#13)
r(B + "vault/wall.png", src=W + "stone_brick_2.png", hue=220, sat=0.4, val=0.5)
r(B + "vault/wall_2.png", layers=[src(W + "stone_brick_2.png", hue=220, sat=0.4, val=0.5),
                                    src("self:rune_overlay")])
r(B + "vault/floor.png", src=F + "marble_floor_2.png")
r(B + "vault/ceiling.png", src=F + "tomb_1_new.png", hue=200, sat=0.5, bright=0.35)
r(B + "vault/door.png", src="dcss:dungeon/doors/runed_door.png")
r(B + "vault/door_open.png", src="dcss:dungeon/doors/open_door.png",
  transparent=[8, 7, 16, 25])
r(B + "vault/grate.png", src="self:grate_rune")
r(B + "vault/stairs_down.png", src="dcss:dungeon/gateways/stone_stairs_down.png")
r(B + "vault/stairs_up.png", src="self:hatch_vault")
r(B + "vault/pit.png", layers=[src(F + "marble_floor_2.png"), src("self:pit_hole")])

# ------------------------------------------------------------------ Biom: Wald (#11)
r(B + "forest/wall.png", src="self:forest_wall")
r(B + "forest/wall_2.png", src="self:forest_wall_2")
r(B + "forest/floor.png", src=F + "grass/grass_1_new.png", hue=-8, sat=0.85, bright=0.38)
r(B + "forest/door.png", src="self:forest_gate")
r(B + "forest/door_open.png", src="self:forest_gate_open")
r(B + "forest/grate.png", src="self:grate_wood")
r(B + "forest/stairs_down.png", src="dcss:dungeon/gateways/stone_stairs_down.png", hue=40,
  sat=0.6)
r(B + "forest/pit.png", bright=0.38, layers=[src(F + "grass/grass_1_new.png", hue=-8, sat=0.85),
                                src("self:pit_hole")])

# ------------------------------------------------------------------ KI-Texturen (ElevenLabs)
# Wand/Boden/Decke je Biom, generiert mit gpt-image-2.5 über ElevenLabs (Prompts in
# CREDITS.md). Master 1024² liegen nur lokal unter build/asset_src/elevenlabs/files/textures/
# (nicht per fetch_packs.py abrufbar; fehlt ein Master, bleibt die Datei im Repo).
# Überschreibt die Rezepte oben für diese Flächen.
EL = "elevenlabs:textures/"
# Farbabstimmung je Fläche (Hue in Grad, Sättigung, Median gegen Rauschen)
EL_TUNE = {
    "forest/wall_2": {"hue": 0, "sat": 0.7, "median": 3},
    "forest/floor": {"hue": 0, "sat": 0.8, "median": 3},
    "cellar/floor": {"median": 3},
    "vault/wall": {"hue": 0, "sat": 1.0},
    "vault/floor": {"hue": 60, "sat": 1.5, "bright": 0.36},
}
for _biome, _surfaces in {
    # Decken und die Wald-Baumwand bleiben CC0: nach Palettenreduktion zu rot bzw. zu
    # verrauscht (Masters forest_wall, cellar_ceiling, vault_ceiling verworfen).
    "forest": ["wall_2", "floor"],
    "cellar": ["wall", "wall_2", "floor"],
    "vault": ["wall", "wall_2", "floor"],
}.items():
    for _s in _surfaces:
        _kw = {"bright": {"floor": 0.4, "ceiling": 0.38}.get(_s, 0.42)}
        _kw.update(EL_TUNE.get(f"{_biome}/{_s}", {}))
        r(B + f"{_biome}/{_s}.png", src=EL + f"{_biome}_{_s}.png", box=64, seam=3, **_kw)
    # Grube auf dem neuen Boden (gebaute Datei), damit Boden und Grube zusammenpassen
    r(B + f"{_biome}/pit.png", levels=False,
      layers=[src("out:" + B + f"{_biome}/floor.png"), src("self:pit_hole")])

# ------------------------------------------------------------------ Wald im W7-Stil (KI)
# Freistehende Sprites mit Alpha statt Kachelwände (Vertrag mit dem Renderer: Bäume
# 128×192 Anker unten mittig, Boden 128×128 nahtlos, Panorama 800×80 links/rechts
# nahtlos, Deko 64×64). Master unter build/asset_src/elevenlabs/files/forest_w7/.
W7 = B + "forest/w7/"
FW = "elevenlabs:forest_w7/"
for _i in range(1, 9):
    r(W7 + f"tree_{_i}.png", ai_sprite=FW + f"tree_{_i}.png")
for _i in range(1, 5):
    r(W7 + f"ground_{_i}.png", src=FW + f"ground_{_i}.png", box=128, seam=4, bright=0.4)
r(W7 + "backdrop.png", src=FW + "backdrop.png", crop=[0, 200, 1440, 144], box=[800, 80],
  seam_x=24, levels=False)
for _d in ["bush", "fern", "mushrooms", "log", "rock", "grass"]:
    r(W7 + f"deco_{_d}.png", ai_sprite=FW + f"deco_{_d}.png")

# ------------------------------------------------------------------ Himmel (#76, KI)
# Baumlinie mit freigestelltem Himmel (Tag/Nacht im Shader dahinter), 3× wiederholt und
# links/rechts angeglichen; Wolken einzeln herausgelöst und mit Lücken aufgereiht (nahtlos).
SK = "elevenlabs:sky/"
r(W7 + "backdrop_treeline.png", panorama=SK + "treeline.png", tiles=3, bright=0.42)
r("res://assets/gfx/sky/clouds.png", clouds=SK + "clouds.png", scale=0.3)

# ------------------------------------------------------------------ Wetter (#77, KI)
# Boden-Overlays; Partikel und HUD-Icons kommen aus selfmade.py.
WE = "elevenlabs:weather/"
WG = "res://assets/gfx/weather/"
r(WG + "puddles.png", alpha_tile=WE + "puddles.png", bright=0.5)
r(WG + "snow_cover.png", src=WE + "snow_cover.png", box=128, seam=4, levels=False)
for _i in range(3):
    r(WG + f"snow_patch_{_i + 1}.png", ai_sprite=WE + "snow_patches.png", part=_i, parts=3)

# ------------------------------------------------------------------ Wasser (#81, KI)
# Vertrag: docs/adr/0003-water.md. shore_n liegt auf dem Landfeld, Wasserseite oben.
WA = "elevenlabs:water/"
WT = "res://assets/gfx/water/"
for _i in (1, 2):
    r(WT + f"water_{_i}.png", src=WA + f"water_{_i}.png", box=128, seam=4, levels=True, bright=0.42)
r(WT + "shallow.png", src=WA + "test_shallow.png", box=128, seam=4, levels=False)
r(WT + "shore_n.png", shore=WA + "shore.png", span=1000)
r(WT + "shore_corner.png", shore=WA + "shore.png", span=1000, corner=True)
for _m in ("reeds", "water_stones"):
    for _i in range(3):
        r(B + f"forest/clutter/{_m}_{_i + 1}.png", ai_sprite=WA + f"{_m}.png", part=_i, parts=3,
          bright=0.4)
r("res://assets/gfx/icons/items/boat.png", ai_sprite=WA + "boat.png", part=0, parts=3,
  bright=0.5)

# ------------------------------------------------------------------ UI-Skin (#80, KI)
# Ränder = <feld>_margin in data/ui/skin.tres (UiSkin); Ecken müssen in den Rand passen.
UI = "elevenlabs:ui/"
UG = "res://assets/gfx/ui/"
# Palettentöne, in die Bronze sonst kippt: Rot/Orange bzw. zusätzlich Gelb und Oliv
NO_RED = [*range(10, 17), *range(19, 23), *range(54, 64)]
NO_TINT = NO_RED + [17, 18, 23, *range(25, 34), *range(35, 44)]
for _n, _src, _part, _mg in [
        ("panel", "panels", 0, 8), ("window", "panels", 1, 8), ("dialog_box", "panels", 2, 8),
        ("slot_frame", "slots", 0, 6), ("portrait_frame", "slots", 1, 4),
        ("combat_panel", "slots", 2, 6), ("title_bar", "inputs", 0, 6),
        ("line_edit", "inputs", 1, 4), ("button_disabled", "test_buttons", 2, 6),
        ("button_normal", "test_buttons", 0, 6), ("button_hover", "test_buttons", 1, 6),
        ("button_pressed", "test_buttons", 2, 6), ("view_frame", "test_frame", None, 12)]:
    r(UG + _n + ".png", nine=UI + _src + ".png", part=_part, margin=_mg,
      gain={"dialog_box": 1.9, "combat_panel": 1.5, "view_frame": 1.3}.get(_n, 1.0),
      without=NO_RED if _n == "button_hover" else NO_TINT, grey=_n == "button_disabled",
      **({"fill": 0} if _n in ("dialog_box", "combat_panel") else {}))
r(UG + "combat_panel_active.png", nine=UI + "slots.png", part=2, margin=6, gain=1.6,
  fill=0,
  without=[i for i in range(64) if i not in (0, 17, 18, 24, 28)])  # nur Goldtöne
r(UG + "title_bg.png", src=UI + "title_bg.png", box=[640, 360], levels=True, bright=0.24)
# Spielrahmen (UiGameGround): Säule links, Steinfläche rechts im selben Master
r(UG + "frame_pillar.png", stone=UI + "frame_stone.png", box=[22, 0, 468, 1024],
  ramp=[0, 1, 2], cuts=[42, 93])
r(UG + "frame_ground.png", stone=UI + "frame_stone.png", box=[514, 480, 510, 510],
  ramp=[0, 1], cuts=[8], wrap=14)  # Risse; cuts=[80]: dunkler, fleckig

# ------------------------------------------------------------------ Boden-Clutter (KI)
# Je Motiv ein 3:1-Master mit drei freigestellten Varianten nebeneinander
# (build/asset_src/elevenlabs/files/clutter/<biom>_<motiv>.png); ai_sprite schneidet sie an
# den Alpha-Lücken auseinander, gleicher Maßstab für alle drei (Größenunterschiede bleiben).
# CLUTTER_FILL verkleinert einzelne Motive im 64er-Rahmen (Pilze wirkten auf Distanz 1 wie Büsche).
CL = "elevenlabs:clutter/"
CLUTTER_FILL = {"forest_mushrooms": 0.55}
for _biome, _motifs in {
    "forest": ["stones", "mushrooms", "leaves", "twigs", "tufts", "roots", "moss"],
    "cellar": ["rubble", "bones", "shards", "puddles", "straw", "containers"],
    "vault": ["bonepiles", "urns", "dust", "candles", "crystals"],
}.items():
    for _m in _motifs:
        for _i in range(3):
            r(B + f"{_biome}/clutter/{_m}_{_i + 1}.png", ai_sprite=CL + f"{_biome}_{_m}.png",
              part=_i, parts=3, fill=CLUTTER_FILL.get(f"{_biome}_{_m}", 1.0))

# ------------------------------------------------------------------ Monster (#14)
r(M + "forest/wolf.png", src=MON + "animals/wolf.png")
r(M + "forest/bandit.png", src=MON + "unique/joseph_new.png")
r(M + "forest/giant_spider.png", src=MON + "animals/wolf_spider_new.png")
r(M + "forest/boar.png", src=MON + "animals/hog_new.png", hue=20, sat=0.8, val=0.65)
r(M + "cellar/rat.png", src=MON + "animals/rat.png")
r(M + "cellar/skeleton.png", src=MON + "undead/skeletal_warrior_new.png")
r(M + "cellar/slime.png", src=MON + "amorphous/jelly.png", hue=120)
r(M + "cellar/bat.png", src=MON + "animals/bat.png")
r(M + "vault/zombie.png", src=MON + "undead/ghoul.png")
r(M + "vault/golem.png", src=MON + "nonliving/stone_golem.png")
r(M + "vault/dark_mage.png", src=MON + "necromancer_new.png")
r(M + "vault/ghost.png", src=MON + "undead/ghost_new.png")
r(M + "vault/lich.png", src=MON + "undead/ancient_lich_new.png")

# v1.1: weitere Gegner (IDs aus data/monsters bzw. Levels)
r(M + "forest/bandit_archer.png", src=MON + "deep_elf_master_archer.png")
r(M + "forest/druid.png", src=MON + "dryad.png")
r(M + "forest/treant.png", src=MON + "fungi_plants/treant.png")
r(M + "forest/ogre.png", src=MON + "ogre_new.png")
r(M + "cellar/cultist.png", src=MON + "necromancer_old.png")
r(M + "cellar/ghoul.png", src=MON + "undead/necrophage_new.png")
r(M + "cellar/giant_rat.png", src=MON + "animals/grey_rat.png")
r(M + "cellar/rat_king.png", src=MON + "animals/orange_rat.png", hue=-20)
r(M + "vault/skeleton.png", src=MON + "undead/skeletal_warrior_old.png")
r(M + "vault/skeleton_archer.png", src=MON + "undead/skeletons/skeleton_humanoid_large_new.png")
r(M + "vault/rune_golem.png", src=MON + "nonliving/crystal_golem.png")
r(M + "vault/wraith.png", src=MON + "undead/wraith.png")

# ------------------------------------------------------------------ NPCs & Portraits
NPC = {
    "merchant": MON + "halfling_new.png",
    "innkeeper": MON + "human_new.png",
    "hermit": MON + "human.png",
    "guard": MON + "vault/vault_guard_new.png",
    "priest": MON + "deep_elf_priest.png",
    "ghost": MON + "human_monk_ghost.png",
    "chronicler": MON + "deep_elf_sorcerer.png",
    "velmor": MON + "deep_elf_death_mage.png",
    "prisoner": MON + "human_slave.png",
    "mayor": MON + "deep_dwarf.png",
    "signpost": "self:res://assets/gfx/deco/forest/signpost.png",
}
for _n, _s in NPC.items():
    r(f"res://assets/gfx/npc/{_n}.png", src=_s)

# Porträts (KI, #80): 2×2-Bögen, Reihenfolge = Felder oben links, oben rechts, unten links,
# unten rechts. <klasse>_1/_2 passen zu den Startgruppen (data/classes/presets.json).
PORTRAIT_SHEETS = {
    "warrior": ["warrior_2", "warrior_1", "warrior_3", "warrior_4"],
    "rogue": ["rogue_1", "rogue_2", "rogue_3", "rogue_4"],
    "cleric": ["cleric_1", "cleric_2", "cleric_3", "cleric_4"],
    "mage": ["mage_1", "mage_2", "mage_3", "mage_4"],
    "npc_1": ["npc_innkeeper", "npc_merchant", "npc_guard", "npc_mayor"],
    "npc_2": ["npc_velmor", "npc_ghost", "npc_chronicler", "npc_hermit"],
    "npc_3": ["npc_priest", "npc_prisoner", "npc_signpost", "npc_ferryman"],
}
for _sheet, _ids in PORTRAIT_SHEETS.items():
    for _q, _n in enumerate(_ids):
        r(f"res://assets/gfx/portraits/{_n}.png", sheet=f"elevenlabs:portraits/{_sheet}.png",
          quadrant=_q, without=[17, 18, 23, 27, 28, 33])  # ohne Gelb, sonst vergilbt die Haut
r("res://assets/gfx/portraits/forest_hermit.png", src="out:res://assets/gfx/portraits/npc_hermit.png")
r("res://assets/gfx/portraits/cellar_innkeeper.png",
  src="out:res://assets/gfx/portraits/npc_innkeeper.png")


# ------------------------------------------------------------------ Deko & Objekte
D = "res://assets/gfx/deco/"
r(D + "common/chest.png", src="dcss:dungeon/chest_2_closed.png")
r(D + "common/chest_open.png", src="dcss:dungeon/chest_2_open.png")
r(D + "forest/bush.png", src=MON + "fungi_plants/bush_2.png")
r(D + "forest/rock.png", src="dcss:dungeon/boulder.png")
r(D + "cellar/crate.png", src="dcss:dungeon/large_box.png")
r(D + "vault/altar.png", src="dcss:dungeon/altars/altar_base.png")
r(D + "vault/statue.png", src="dcss:dungeon/statues/statue_ancient_hero.png")
r(D + "vault/portal.png", src="dcss:dungeon/gateways/portal.png")
r(D + "vault/sarcophagus.png", src="dcss:dungeon/vaults/sarcophagus_sealed.png")
r(D + "vault/crystal.png", src="dcss:item/misc/misc_crystal_new.png")

# ------------------------------------------------------------------ Item-Icons (#15)
SH = "shade_icons:"
KY = "kyrise:spritesheet/spritesheet_16x16.png"
SW = "shade_weapons:iron-weapons.png"
OW = "owlish:"


def ky(c, row, **kw):
    return dict(src=KY, grid=[c, row, 16], **kw)


ITEM_ICONS = {
    "sword": dict(src=SW, grid=[4, 1, 16]),
    "dagger": dict(src=SW, grid=[0, 1, 16]),
    "axe": dict(src=SW, grid=[1, 10, 16]),
    "mace": dict(src=SW, grid=[5, 10, 16]),
    "staff": ky(3, 17),
    "bow": ky(10, 3),
    "shield": ky(0, 15),
    "helmet": ky(5, 9),
    "armor_leather": dict(src=SH + "armours.png", grid=[0, 0, 16]),
    "armor_chain": dict(src=SH + "armours.png", grid=[0, 8, 16]),
    "robe": dict(src=SH + "armours.png", grid=[0, 4, 16]),
    "boots": dict(src=OW + "boots.png", tint=21),
    "gloves": dict(src=OW + "hand.png", tint=21),
    "ring": ky(1, 14),
    "amulet": ky(3, 11),
    "potion_health": ky(1, 13),
    "potion_mana": ky(2, 13),
    "potion_antidote": ky(3, 13),
    "key": ky(3, 10),
    "key_gold": ky(6, 10),
    "scroll": ky(8, 14),
    "book": ky(0, 1),
    "gold": ky(13, 6),
    "food": ky(9, 7),
    "ore": ky(0, 10),
    "gem": ky(1, 7),
}
IT = "out:res://assets/gfx/icons/items/"
ITEM_ICONS.update({
    # v1.1: Item-IDs aus data/items (Varianten bzw. Verweis auf Grund-Icons)
    "amulet_wisdom": dict(src=IT + "amulet.png"),
    "antidote": dict(src=IT + "potion_antidote.png"),
    "battle_axe": dict(src=IT + "axe.png"),
    "cage_key": ky(5, 10),
    "cellar_key": ky(3, 10),
    "forest_key": ky(12, 10),
    "rusty_key": ky(8, 10),
    "vault_key": ky(11, 10),
    "wine_key": ky(4, 10),
    "chain_mail": dict(src=IT + "armor_chain.png"),
    "plate_armor": dict(src=SH + "armours.png", grid=[0, 13, 16]),
    "crowbar": dict(src=OW + "sceptre.png", tint=7),
    "fog_herb": dict(src=IT + "herb.png", hue=60),
    "iron_helm": dict(src=IT + "helmet.png"),
    "iron_shield": ky(2, 15),
    "wooden_shield": dict(src=IT + "shield.png"),
    "leather_armor": dict(src=IT + "armor_leather.png"),
    "leather_boots": dict(src=IT + "boots.png"),
    "leather_cap": ky(4, 9),
    "leather_gloves": dict(src=IT + "gloves.png"),
    "lockpick": dict(src=OW + "pen.png", tint=7),
    "long_bow": ky(12, 3),
    "short_bow": dict(src=IT + "bow.png"),
    "long_sword": dict(src=SW, grid=[6, 1, 16]),
    "short_sword": dict(src=SW, grid=[2, 1, 16]),
    "names_book": ky(3, 1),
    "oak_staff": dict(src=IT + "staff.png"),
    "potion_heal": dict(src=IT + "potion_health.png"),
    "potion_minor_heal": ky(1, 12),
    "smelling_salts": ky(5, 12),
    "ration": dict(src=IT + "food.png"),
    "ring_vigor": ky(2, 14),
    "ulf_ring": ky(4, 14),
    "scroll_revive": ky(10, 14),
    "seal_sun": ky(0, 12),
    "seal_moon": ky(12, 11),
    "seal_star": ky(13, 11),
    "spear": dict(src=SW, grid=[15, 1, 16]),
    "war_hammer": dict(src=SW, grid=[22, 10, 16]),
})
for _n, _spec in ITEM_ICONS.items():
    r(I16 + f"items/{_n}.png", **_spec)

# ------------------------------------------------------------------ Zauber/Schulen/Status
SPELL_ICONS = {
    "fireball": dict(src=OW + "smoulder.png"),
    "flame": dict(src=OW + "fire.png"),
    "ice_shard": dict(src=OW + "ice.png", tint=47),
    "frost": dict(src=OW + "frozen.png"),
    "lightning": dict(src=OW + "lightning.png"),
    "chain_lightning": dict(src=OW + "lightning.png", tint=48),
    "magic_missile": dict(src=OW + "special.png", hue=200),
    "heal": dict(src=OW + "Heal.png"),
    "heal_all": dict(src=OW + "cure.png", tint=32),
    "cure": dict(src=OW + "medicine.png", tint=32),
    "holy_light": dict(src=OW + "light.png"),
    "shield": dict(src=OW + "shield.png", tint=47),
    "haste": dict(src=OW + "swift.png"),
    "bless": dict(src=OW + "buff.png"),
    "sleep": dict(src=OW + "sleep.png", tint=48),
    "light": dict(src=OW + "light.png", tint=23),
    "poison": dict(src=OW + "poison.png"),
    "entangle": dict(src=OW + "leaf.png", tint=31),
    "regen": dict(src=OW + "regen.png"),
    "silence": dict(src=OW + "silence.png", tint=56),
}
for _n, _spec in SPELL_ICONS.items():
    r(I16 + f"spells/{_n}.png", **_spec)

SCHOOL_ICONS = {
    "fire": dict(src=OW + "fire.png"),
    "ice": dict(src=OW + "frozen.png"),
    "lightning": dict(src=OW + "lightning.png"),
    "arcane": dict(src=OW + "non-elemental.png", tint=52),
    "holy": dict(src=OW + "light.png"),
    "nature": dict(src=OW + "leaf.png", tint=31),
}
for _n, _spec in SCHOOL_ICONS.items():
    r(I16 + f"schools/{_n}.png", **_spec)

STATUS_ICONS = {
    "poison": dict(src=OW + "poison_.png"),
    "sleep": dict(src=OW + "sleep.png", tint=48),
    "paralyze": dict(src=OW + "stunned.png"),
    "silence": dict(src=OW + "silence.png", tint=56),
    "blind": dict(src=OW + "blind.png"),
    "shield": dict(src=OW + "shield.png", tint=7),
    "haste": dict(src=OW + "swift.png"),
    "bless": dict(src=OW + "buff.png"),
    "regen": dict(src=OW + "regen.png"),
}
for _n, _spec in STATUS_ICONS.items():
    r(I16 + f"status/{_n}.png", **_spec)

UI = {
    "hp": dict(src=OW + "cure.png", tint=15),
    "gold": ky(13, 6),
    "attack": dict(src=OW + "sword.png", tint=8),
    "defend": dict(src=OW + "shield.png", tint=8),
    "flee": dict(src=OW + "point.png", tint=8),
    "spellbook": ky(8, 1),
    "inventory": dict(src=OW + "pouch.png", tint=21),
    "map": dict(src=OW + "paper.png", tint=22),
    "quest": dict(src=OW + "exclamation.png", tint=19),
    "settings": dict(src=OW + "hourglass.png", tint=8),
}
for _n, _spec in UI.items():
    r(I16 + f"ui/{_n}.png", **_spec)

# ------------------------------------------------------------------ Effekte (VFX)
E = "dcss:effect/"


def frames(*names):
    return [E + n for n in names]


r("res://assets/gfx/vfx/fire.png", frames=frames("cloud_fire_0.png", "cloud_fire_1.png",
                                                  "cloud_fire_2.png"))
r("res://assets/gfx/vfx/ice.png", frames=frames("cloud_cold_0.png", "cloud_cold_1.png",
                                                 "cloud_cold_2.png"))
r("res://assets/gfx/vfx/poison.png", frames=frames("cloud_poison_0.png", "cloud_poison_1.png",
                                                    "cloud_poison_2.png"))
r("res://assets/gfx/vfx/debuff.png", frames=frames("drain_0_new.png", "drain_1_new.png",
                                                    "drain_2_new.png"))
r("res://assets/gfx/vfx/death.png", frames=frames("cloud_neg_0.png", "cloud_neg_1.png",
                                                   "cloud_neg_2.png"))
r("res://assets/gfx/vfx/heal.png", frames=frames("gold_sparkles_1.png", "gold_sparkles_2.png",
                                                  "gold_sparkles_3.png"))
