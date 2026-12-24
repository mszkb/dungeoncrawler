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


# ------------------------------------------------------------------ Biom: Wald (#11)
r(B + "forest/wall.png", src="self:forest_wall")
r(B + "forest/wall_2.png", src="self:forest_wall_2")
r(B + "forest/floor.png", src=F + "grass/grass_1_new.png", hue=-8, sat=0.85, bright=0.38)
# Tor, Gitter, Treppe und Grube: gemalte Bauteile wie in den Innenräumen, moosiger Feldstein
RUIN = "elevenlabs:interior/dark_1.png"
r(B + "forest/door.png", ruin=RUIN, cell=0, grid=3)
r(B + "forest/door_open.png", ruin=RUIN, cell=1, grid=3)
r(B + "forest/grate.png", ruin=RUIN, cell=2, grid=3)
r(B + "forest/stairs_down.png", ruin=RUIN, cell=3, grid=3, size=112,
  ground=B + "forest/w7/ground_1.png")
r(B + "forest/pit.png", ruin=RUIN, cell=5, grid=3, size=104, ground=B + "forest/w7/ground_1.png")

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
}
for _biome, _surfaces in {
    # Decken und die Wald-Baumwand bleiben CC0: nach Palettenreduktion zu rot bzw. zu
    # verrauscht (Masters forest_wall, cellar_ceiling, vault_ceiling verworfen).
    "forest": ["wall_2", "floor"],
}.items():
    for _s in _surfaces:
        _kw = {"bright": {"floor": 0.4, "ceiling": 0.38}.get(_s, 0.42)}
        _kw.update(EL_TUNE.get(f"{_biome}/{_s}", {}))
        r(B + f"{_biome}/{_s}.png", src=EL + f"{_biome}_{_s}.png", box=64, seam=3, **_kw)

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
r("res://assets/gfx/icons/items/boat.png", dark_icon=WA + "boat.png", cell=0, look={"grid": 3})

# ------------------------------------------------------------------ UI-Skin (#80, KI)
# Ränder = <feld>_margin in data/ui/skin.tres (UiSkin); Ecken müssen in den Rand passen.
UI = "elevenlabs:ui/"
UG = "res://assets/gfx/ui/"
r(UG + "book_niche.png", scene="elevenlabs:ui/book_niche.png", pal="books-dark", gain=1.35,
  box=(22, 14, 1514, 960))
# Symbole der Steinknöpfe: Feuer aus dem Lagerbild ausgeschnitten, Haus
r("res://assets/gfx/icons/ui/camp.png", scene="elevenlabs:ui/shortcuts.png", pal="ui-dark",
  gain=1.2, box=(625, 281, 805, 453),
  cut=[(626, 400), (650, 372), (684, 375), (682, 345), (700, 325), (704, 300), (720, 286),
       (735, 300), (738, 325), (756, 340), (762, 372), (786, 376), (805, 402), (800, 432),
       (770, 450), (670, 450), (632, 430)])
r("res://assets/gfx/icons/ui/home.png", painted="elevenlabs:ui/shortcuts.png", cell=3, grid=2,
  pal="ui-dark")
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

# ------------------------------------------------------------------ Monster (#80, KI)
# Düster gemalte Bögen (docs/style-study-monsters.md), Reihenfolge zeilenweise, je Bogen
# (Raster, Motive): build/asset_src/elevenlabs/files/monsters/<bogen>.png. Größe aus dem Manifest
# (MONSTER_SIZE): ein Pixel ist bei allen Monstern gleich groß. Eigene Palette monster-dark.hex
# (tools/assets/dark_palette.py). None = Motiv nicht verwendet.
MONSTER_SHEETS = {
    "dark_test": (2, [None, "forest/ogre", "cellar/rat_king", "vault/skeleton"]),
    "dark_1": (3, ["cellar/rat", "cellar/giant_rat", "cellar/bat",
                   "cellar/slime", "forest/wolf", "forest/giant_spider",
                   "forest/boar", "cellar/ghoul", "vault/zombie"]),
    "dark_2": (2, ["forest/bandit", "forest/bandit_archer", "forest/bandit_leader",
                   "forest/druid"]),
    "dark_3": (2, ["forest/treant", "cellar/cultist", "vault/ghost", "vault/wraith"]),
    "dark_4": (2, ["vault/ink_shade", "vault/rune_golem", "vault/skeleton_archer",
                   "vault/lich"]),
    "../wilds/creatures": (2, ["pass/mountain_troll", "moor/bog_choker", None, None]),
}
# Nur in Karten verwendet, gleiches Motiv
MONSTER_SAME = {"cellar/skeleton": "vault/skeleton", "vault/golem": "vault/rune_golem",
                "vault/dark_mage": "cellar/cultist"}
MONSTER_CELLS = {_id: (_s, _g, _i) for _s, (_g, _ids) in MONSTER_SHEETS.items()
                 for _i, _id in enumerate(_ids) if _id}
for _id in [*MONSTER_CELLS, *MONSTER_SAME]:
    _s, _g, _i = MONSTER_CELLS[MONSTER_SAME.get(_id, _id)]
    r(M + _id + ".png", painted=f"elevenlabs:monsters/{_s}.png", cell=_i, grid=_g,
      pal="monster-dark")

# Weitere Posen für den Kampf (docs/assets.md): <id>_idle.png (Größe des Grundbilds) und
# <id>_attack.png (darf größer sein), bearbeitet aus den Monster-Bögen, damit die Figur
# dieselbe bleibt. Bogen -> (Raster, [Motiv oder None je Feld]); Feldpaare Ruhe, Angriff.
POSE_SHEETS = {
    "test": (2, ["forest/ogre_idle", "forest/ogre_attack",
                 "vault/skeleton_idle", "vault/skeleton_attack"]),
    "dark_1_idle": (3, [_m + "_idle" for _m in MONSTER_SHEETS["dark_1"][1]]),
    "dark_1_attack": (3, [_m + "_attack" for _m in MONSTER_SHEETS["dark_1"][1]]),
    "dark_2": (3, [_m + _p for _m in MONSTER_SHEETS["dark_2"][1] for _p in ("_idle", "_attack")]),
    "dark_3": (3, [_m + _p for _m in MONSTER_SHEETS["dark_3"][1] for _p in ("_idle", "_attack")]),
    "dark_4": (3, [_m + _p for _m in MONSTER_SHEETS["dark_4"][1] for _p in ("_idle", "_attack")]),
    "rat_king": (2, ["cellar/rat_king_idle", "cellar/rat_king_attack"]),
    "wilds": (2, [_m + _p for _m in MONSTER_SHEETS["../wilds/creatures"][1] if _m
                  for _p in ("_idle", "_attack")]),
}
MONSTER_POSES = [_id for _g, _ids in POSE_SHEETS.values() for _id in _ids]
for _s, (_g, _ids) in POSE_SHEETS.items():
    for _i, _id in enumerate(_ids):
        _m = _id.rsplit("_", 1)[0]
        if _s.startswith("dark_1"):  # gleiches Raster und gleicher Maßstab wie das Grundbild
            _ruler = ("monsters/dark_1.png", _i, 3)
        else:
            _ruler = (f"anim/{_s}.png", _ids.index(_m + "_idle"), _g)
        r(M + _id + ".png", pose=f"elevenlabs:anim/{_s}.png", cell=_i, grid=_g,
          base=M + _m + ".png", keep_size=_id.endswith("_idle"), measure="h",
          ruler=_ruler)

# ------------------------------------------------------------------ Keller und Gewölbe (#80, KI)
# Flächen aus einem 3×3-Bogen ohne Lücken, Bauteile (Tür, Gitter, Treppe, Luke, Grube) auf die
# Fläche gesetzt, damit sie an die Nachbarfelder anschließen. 128×128, Palette interior-dark.hex.
IN = "elevenlabs:interior/"
INTERIOR = {}
for _biome, _cells_of, _parts in [
        ("cellar", {"wall": 0, "wall_2": 1, "floor": 2, "ceiling": 3},
         {"door": ("dark_1", 0, 3), "door_open": ("dark_1", 1, 3), "grate": ("dark_1", 2, 3),
          "stairs_down": ("dark_1", 3, 3), "stairs_up": ("dark_1", 4, 3), "pit": ("dark_1", 5, 3)}),
        ("vault", {"wall": 4, "wall_2": 5, "floor": 6, "ceiling": 7},
         {"door": ("dark_1", 6, 3), "door_open": ("dark_1", 7, 3), "grate": ("dark_1", 8, 3),
          "stairs_down": ("dark_2", 0, 2), "stairs_up": ("dark_2", 1, 2), "pit": ("dark_2", 2, 2)})]:
    _bright = {"wall": 0.235, "wall_2": 0.23, "floor": 0.20, "ceiling": 0.14}
    for _n, _c in _cells_of.items():
        INTERIOR[f"{_biome}/{_n}"] = dict(interior=IN + "dark_test.png", cell=_c, bright=_bright[_n])
    for _n, (_s, _c, _g) in _parts.items():
        _on = {"door": "wall", "door_open": "wall", "grate": None, "stairs_up": "ceiling"}.get(
            _n, "floor")
        INTERIOR[f"{_biome}/{_n}"] = dict(
            interior=IN + "dark_test.png", part=IN + _s + ".png", part_cell=_c, grid=_g,
            size=127 if "door" in _n else 116, stands="door" in _n, opening=_n == "door_open",
            **({"cell": _cells_of[_on], "bright": _bright[_on]} if _on else {}))
    _s, _c, _g = _parts["door_open"]
    INTERIOR[f"{_biome}/arch"] = dict(interior=IN + "dark_test.png", cell=_cells_of["wall"],
                                      bright=0.235, part=IN + _s + ".png", part_cell=_c, grid=_g,
                                      wide=True)
    INTERIOR[f"{_biome}/pillar"] = dict(
        interior=IN + "dark_test.png", cell=_cells_of["wall"], bright=0.235,
        pillar={"w": 48} if _biome == "cellar" else {"w": 40, "facets": 5})
for _id, _spec in INTERIOR.items():
    r(B + _id + ".png", **_spec)
r("res://assets/gfx/deco/vault/niche.png", painted=IN + "dark_2.png", cell=3, grid=2,
  place={"fill": 84, "top": 6}, pal="interior-dark")

# ------------------------------------------------------------------ Erster Turm (KI)
# Turm mit Tor (tower.py), Einzelteile als 2×2-Bogen, Flächen des Inneren als 2×2-Bogen ohne
# Lücken. Eigene Palette tower-dark.hex.
TW = "elevenlabs:tower/"
_wall = dict(interior=TW + "surfaces.png", surfaces=2, cell=0, bright=0.2, pal="tower-dark")
TOWER_INTERIOR = {
    "wall": _wall, "wall_2": {**_wall, "cell": 1}, "floor": {**_wall, "cell": 2, "bright": 0.19},
    "ceiling": {**_wall, "cell": 3, "bright": 0.12},
    "stairs_up": {**_wall, "cell": 3, "bright": 0.12, "part": IN + "dark_1.png", "part_cell": 4,
                  "grid": 3, "size": 116, "mute": (0.5, 0.5)},
    "arch": {**_wall, "part": IN + "dark_1.png", "part_cell": 7, "grid": 3, "wide": True,
             "mute": (0.15, 0.8)},
    "pillar": {**_wall, "pillar": {"w": 48}},
}
for _n, _spec in TOWER_INTERIOR.items():
    r(B + f"tower/{_n}.png", **_spec)
TOWER_PARTS = {"pin_table": (0, {"fill": 92}), "slit_window": (1, {"fill": 88, "top": 4}),
               "wall_marks": (2, {"fill": 92, "top": 2})}
for _n, (_c, _place) in TOWER_PARTS.items():
    r(f"res://assets/gfx/deco/vault/{_n}.png", painted=TW + "parts.png", cell=_c, grid=2,
      place=_place, pal="tower-dark", rim=0.4 if _n == "pin_table" else 0.0,
      gain=1.0 if _n == "pin_table" else 0.68)
r("res://assets/gfx/deco/forest/tower.png", tower="closed")
r("res://assets/gfx/deco/forest/tower_open.png", tower="open")

# ------------------------------------------------------------------ Stadt Hagenbrück (KI)
# Flächen als 3×3-Bogen ohne Lücken, Einzelteile als 3×3-Bogen, Figuren und Porträts je 2×2.
# Eigene Palette town-dark.hex (Figuren deco-dark, Porträts ui-dark).
TN = "elevenlabs:town/"
_face = dict(interior=TN + "surfaces.png", pal="town-dark")
_stone = {**_face, "cell": 6, "bright": 0.2}
TOWN_SURFACES = {
    "wall": {**_face, "cell": 0, "bright": 0.24}, "wall_2": {**_face, "cell": 1, "bright": 0.23},
    "wall_3": {**_face, "cell": 2, "bright": 0.24}, "upper": {**_face, "cell": 4, "bright": 0.22},
    "upper_2": {**_face, "cell": 3, "bright": 0.2}, "roof": {**_face, "cell": 5, "bright": 0.16},
    "stone": _stone, "floor": {**_face, "cell": 7, "bright": 0.19},
    "floor_2": {**_face, "cell": 8, "bright": 0.19},
    "door": {**_stone, "part": TN + "parts.png", "part_cell": 0, "grid": 3, "size": 126,
             "stands": True},
    "door_open": {**_stone, "part": TN + "parts.png", "part_cell": 1, "grid": 3, "size": 126,
                  "stands": True, "opening": True},
}
for _n, _spec in TOWN_SURFACES.items():
    r(B + f"town/{_n}.png", **_spec)
r(B + "town/gate_view.png", town_gate=True)  # town.py, nach den Flächen bauen
TOWN_PARTS = {"house_door": (2, {"fill": 84}), "well": (3, {"fill": 94}), "cart": (4, {"fill": 96}),
              "stall": (5, {"fill": 94}), "jug_sign": (6, {"fill": 50, "top": 4}),
              "peat": (7, {"fill": 72}), "trough": (8, {"fill": 74})}
for _n, (_c, _place) in TOWN_PARTS.items():
    r(f"res://assets/gfx/deco/town/{_n}.png", painted=TN + "parts.png", cell=_c, grid=3,
      place=_place, pal="town-dark", gain=0.85)
TOWN_FOLK = ["gate_guard", "gate_warden", "carter", "peat_cutter"]
for _c, _n in enumerate(TOWN_FOLK):
    r(f"res://assets/gfx/npc/{_n}.png", painted=TN + "figures.png", cell=_c, grid=2,
      pal="deco-dark")
    r(f"res://assets/gfx/portraits/npc_{_n}.png", cell=_c, dark_portrait=TN + "portraits.png")

# ------------------------------------------------------------------ Nordpass und Moor (KI)
# Flächen als 2×2-Bogen ohne Lücken; Felssturz und Moorbaum aus dem Bogen der beiden Gegner.
# Palette wilds-dark.hex (Gegner monster-dark). Wasser und Steg: wilds.py.
WI = "elevenlabs:wilds/"
_wild = dict(interior=WI + "surfaces.png", surfaces=2, pal="wilds-dark")
WILD_SURFACES = {
    "pass/wall": {**_wild, "cell": 0, "bright": 0.2}, "pass/wall_2": {**_wild, "cell": 1, "bright": 0.19},
    "pass/floor": {**_wild, "cell": 2, "bright": 0.17}, "moor/floor": {**_wild, "cell": 3, "bright": 0.13},
}
for _n, _spec in WILD_SURFACES.items():
    r(B + _n + ".png", **_spec)
WILD_PARTS = {"biomes/moor/tree_1": (3, 160), "biomes/moor/tree_2": (3, 160),
              "biomes/moor/tree_3": (3, 160),
              "deco/pass/rockslide": (2, 128)}
for _n, (_c, _size) in WILD_PARTS.items():
    r(f"res://assets/gfx/{_n}.png", painted=WI + "creatures.png", cell=_c, grid=2,
      pal="wilds-dark", gain=0.8, mirror=_n.endswith("_2"), slim=0.6 if _n.endswith("_3") else 1.0)
for _n in ("water_1", "water_2", "planks"):
    r(B + f"moor/{_n}.png", wilds=_n)
for _n in ("earth", "mud", "grass", "rock", "rubble"):  # Untergründe für alle Karten
    r(B + f"ground/{_n}.png", wilds=_n)

# ------------------------------------------------------------------ Südbrücke (KI)
# Ein 3×3-Bogen mit Figuren und Bauteilen, Porträts 2×2. Brüstung = Gitter des Bioms `bridge`.
BR = "elevenlabs:bridge/"
BRIDGE_FOLK = ["bridge_master", "turnip_merchant", "widow", "child"]
for _c, _n in enumerate(BRIDGE_FOLK):
    r(f"res://assets/gfx/npc/{_n}.png", painted=BR + "figures.png", cell=_c, grid=3, pal="deco-dark",
      place={"fill": 66} if _n == "child" else {"fill": 88} if _n == "widow" else {})
    r(f"res://assets/gfx/portraits/npc_{_n}.png", cell=_c, dark_portrait=BR + "portraits.png")
BRIDGE_PARTS = {"pier": (4, 160, {}), "hoist": (5, 128, {}), "boots": (6, 96, {"fill": 60}),
                "stones": (7, 96, {"fill": 84})}
for _n, (_c, _size, _place) in BRIDGE_PARTS.items():
    r(f"res://assets/gfx/deco/bridge/{_n}.png", painted=BR + "figures.png", cell=_c, grid=3,
      place=_place, pal="town-dark", gain=0.8)
r(B + "bridge/parapet.png", parapet=BR + "figures.png", cell=8, pal="town-dark", gain=0.62)
for _n, _w in (("foam", "foam"), ("water_1", "river:water_1"), ("water_2", "river:water_2")):
    r(B + f"bridge/{_n}.png", wilds=_w, pal="town-dark")

# ------------------------------------------------------------------ NPCs & Portraits
# Gemalte NPC-Figuren und Deko (#80, KI) im Stil der Monster: 3×3-Bögen
# (build/asset_src/elevenlabs/files/npc/<bogen>.png), Reihenfolge zeilenweise, je Motiv die
# Lage im 96er-Bild (painted_cell: fill, wide, top, left). Wandstücke sitzen dort, wo die
# früheren 64er-Bilder saßen. None = Motiv nicht verwendet. Palette deco-dark.hex.
FIGURE = {}  # Mensch, füllt das Bild
SCENE_SHEETS = {
    "dark_test": [("npc/innkeeper", {"fill": 92}), ("npc/merchant", FIGURE),
                  ("npc/hermit", FIGURE), ("npc/guard", FIGURE), ("npc/ferryman", FIGURE),
                  ("deco/cellar/barrel", {"fill": 60}), None, ("deco/vault/statue", FIGURE),
                  ("deco/vault/sarcophagus", {"fill": 92})],
    "dark_1": [("npc/priest", FIGURE), ("npc/ghost", FIGURE), ("npc/chronicler", {"fill": 94}),
               ("npc/prisoner", {"fill": 92}), ("npc/mayor", {"fill": 90}),
               ("npc/signpost", {"fill": 90}), ("deco/common/chest", {"wide": 58}),
               ("deco/common/chest_open", {"wide": 58}), ("deco/cellar/crate", {"fill": 62})],
    "dark_2": [("deco/cellar/shelf", {"fill": 90}), ("deco/cellar/bottles", {"fill": 44}),
               ("deco/cellar/cobweb", {"fill": 90, "top": 0, "left": 0}),
               ("deco/cellar/bones", {"fill": 48}), ("deco/vault/altar", {"fill": 84}),
               ("deco/vault/portal", {"fill": 94}), ("deco/vault/crystal", {"fill": 66}),
               ("deco/vault/bones", {"fill": 54}), ("deco/forest/campfire", {"fill": 58})],
    "dark_3": [("deco/forest/stump", {"fill": 58}), ("deco/forest/bush", {"fill": 74}),
               ("deco/forest/mushrooms", {"fill": 46}), ("deco/forest/rock", {"fill": 70}),
               ("deco/common/sign", {"wide": 58, "top": 26}),
               ("deco/common/lever_up", {"fill": 58, "top": 15}),
               ("deco/common/torch_wall", {"fill": 66, "top": 12}),
               ("deco/common/button", {"fill": 28, "top": 34}),
               ("deco/common/keyhole", {"fill": 36, "top": 32})],
}
# Story und Gruft (2026-12-22): Steine, Wandtafeln, Zettel am Boden, Kahn
SCENE_SHEETS["story_1"] = [
    ("deco/forest/border_stone", {"fill": 82}), ("deco/forest/flood_stone", {"fill": 86}),
    ("deco/forest/well_slab", {"fill": 88}), ("deco/common/inscription", {"wide": 66, "top": 20}),
    ("deco/vault/tablet", {"wide": 70, "top": 16}),
    ("deco/vault/memorial", {"wide": 62, "top": 12}), ("deco/common/note", {"fill": 30}),
    ("deco/common/notebook", {"fill": 32}), ("deco/forest/barge", {"fill": 96})]
_dir = {"story_1": "story/"}  # Ordner der Vorlagen, sonst npc/
SCENE_CELLS = {_e[0]: (_dir.get(_s, "npc/") + _s, 3, _i, _e[1]) for _s, _es in SCENE_SHEETS.items()
               for _i, _e in enumerate(_es) if _e}
for _id, (_s, _g, _i, _place) in SCENE_CELLS.items():
    r(f"res://assets/gfx/{_id}.png", painted=f"elevenlabs:{_s}.png", cell=_i, grid=_g,
      place=_place, pal="deco-dark")
RECIPES["res://assets/gfx/deco/vault/memorial.png"]["gain"] = 0.6
# Spielstart: Zimmer der Herberge und Türschwelle im Wald, Bogen 3×2
INN = {"inn/bed": {"fill": 92}, "inn/table": {"fill": 92}, "inn/guestbook": {"fill": 92},
       "inn/window": {"fill": 72, "top": 10}, "inn/chalk": {"fill": 52, "top": 22},
       "forest/threshold": {"fill": 92}}
for _i, (_n, _place) in enumerate(INN.items()):
    r(f"res://assets/gfx/deco/{_n}.png", painted="elevenlabs:inn/inn_1.png", cell=_i, grid=3,
      place=_place, pal="deco-dark", gain={"inn/window": 1.0, "inn/chalk": 0.8, "forest/threshold": 0.85}.get(_n, 0.66))
RECIPES["res://assets/gfx/deco/inn/table.png"].update(dent=(22, 41, 66, 45), gain=0.85)
RECIPES["res://assets/gfx/deco/forest/signpost.png"] = RECIPES["res://assets/gfx/npc/signpost.png"]
r("res://assets/gfx/deco/common/lever_down.png", **RECIPES["res://assets/gfx/deco/common/lever_up.png"],
  flip=14)
r("res://assets/gfx/npc/velmor.png", painted="elevenlabs:monsters/dark_4.png", cell=3, grid=2,
  pal="monster-dark")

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
ELVES = ["warrior_3", "rogue_3", "cleric_3", "mage_1"]
ELF_SKIN = [8, -8, 17]  # aschviolett
for _sheet, _ids in PORTRAIT_SHEETS.items():
    for _q, _n in enumerate(_ids):
        r(f"res://assets/gfx/portraits/{_n}.png", cell=_q,
          dark_portrait=f"elevenlabs:portraits/{_sheet}.png",
          look={"hue": ELF_SKIN} if _n in ELVES else {})
for _n, _sheet, _q in [("forest_hermit", "npc_2", 3), ("cellar_innkeeper", "npc_1", 0)]:
    r(f"res://assets/gfx/portraits/{_n}.png", cell=_q,
      dark_portrait=f"elevenlabs:portraits/{_sheet}.png")  # gleiches Bild, zweiter Name


# ------------------------------------------------------------------ Icons (#80, KI)
# 4×4-Bögen (build/asset_src/elevenlabs/files/icons/<bogen>.png), Reihenfolge zeilenweise;
# None = Feld nicht verwendet. Größe aus dem Manifest: Items, Zauber, Schulen 24, Status, UI 16.
ICON_SHEETS = {
    "test": ["items/long_sword", "items/battle_axe", "items/iron_shield", "items/leather_armor",
             "items/iron_helm", "items/potion_heal", "items/rusty_key", "items/names_book",
             "items/ring", "items/herb", "items/ration", "items/seal_sun",
             "spells/fireball", "spells/ice_shard", "spells/poison", "spells/sleep"],
    "icons_1": ["items/dagger", "items/short_sword", "items/mace", "items/war_hammer",
                "items/spear", "items/staff", "items/oak_staff", "items/short_bow",
                "items/long_bow", "items/sling", "items/robe", "items/chain_mail",
                "items/plate_armor", "items/leather_cap", "items/leather_gloves",
                "items/leather_boots"],
    "icons_2": ["items/wooden_shield", "items/amulet_wisdom", "items/ring_vigor",
                "items/ulf_ring", "items/potion_minor_heal", "items/potion_mana",
                "items/antidote", "items/smelling_salts", "items/scroll", "items/scroll_revive",
                "items/torch", "items/lockpick", "items/gem", "items/bone", "items/fog_herb",
                "items/crowbar"],
    "icons_3": ["items/cage_key", "items/vault_key", "items/forest_key", "items/cellar_key",
                "items/wine_key", "items/seal_moon", "items/seal_star", "items/gold",
                "items/book", "items/wood", "items/stone", "items/ore",
                "items/pelt", "ui/hp", "ui/mp", "ui/xp"],
    "icons_4": ["spells/flame", "spells/frost", "spells/lightning", "spells/chain_lightning",
                "spells/magic_missile", "spells/heal", "spells/heal_all", "spells/cure",
                "spells/holy_light", "spells/shield", "spells/haste", "spells/bless",
                "spells/light", "spells/entangle", "spells/regen", "spells/silence"],
    "icons_5": ["schools/arcane", "schools/nature", "status/paralyze", "status/blind",
                "spells/levitate", "spells/recall", "spells/detect_secrets",
                "spells/disintegrate", "spells/revive", "ui/attack", "ui/flee", "ui/spellbook",
                "ui/inventory", "ui/map", "ui/quest", "ui/settings"],
}
# Gleiches Motiv unter weiteren Namen (allgemeine Item-IDs, Schulen, Status und UI)
ICON_SAME = {
    "items/sword": "items/long_sword", "items/axe": "items/battle_axe",
    "items/bow": "items/short_bow", "items/shield": "items/wooden_shield",
    "items/helmet": "items/iron_helm", "items/armor_leather": "items/leather_armor",
    "items/armor_chain": "items/chain_mail", "items/boots": "items/leather_boots",
    "items/gloves": "items/leather_gloves", "items/amulet": "items/amulet_wisdom",
    "items/potion_health": "items/potion_heal", "items/potion_antidote": "items/antidote",
    "items/key": "items/cellar_key", "items/key_gold": "items/wine_key",
    "items/food": "items/ration",
    "schools/fire": "spells/flame", "schools/ice": "spells/frost",
    "schools/lightning": "spells/lightning", "schools/holy": "spells/holy_light",
    "status/poison": "spells/poison", "status/sleep": "spells/sleep",
    "status/silence": "spells/silence", "status/shield": "spells/shield",
    "status/haste": "spells/haste", "status/bless": "spells/bless",
    "status/regen": "spells/regen",
    "ui/gold": "items/gold", "ui/defend": "items/iron_shield",
}
ICON_CELLS = {_id: (_s, _i) for _s, _ids in ICON_SHEETS.items() for _i, _id in enumerate(_ids)}
for _id in [*ICON_CELLS, *ICON_SAME]:
    _s, _i = ICON_CELLS[ICON_SAME.get(_id, _id)]
    r(I16 + _id + ".png", dark_icon=f"elevenlabs:icons/{_s}.png", cell=_i)
# Gruft: vorhandene Motive in Grünspan und Bronze
PATINA = ["040606", "12393a", "2f7a70", "8fd0b8"]
for _n, _from, _ramp in [("crypt_mace", "items/mace", PATINA), ("crypt_ring", "items/ring_vigor", PATINA),
                         ("crypt_key", "items/rusty_key", ["060403", "4a3114", "8f6a2c", "d8b767"])]:
    _s, _i = ICON_CELLS[_from]
    r(I16 + f"items/{_n}.png", dark_icon=f"elevenlabs:icons/{_s}.png", cell=_i,
      look={"ramp": _ramp})

# Tageszeit und Wetter
for _i, _n in enumerate(["time_dawn", "time_day", "time_dusk", "time_night",
                         "weather_clear", "weather_wind", "weather_rain", "weather_snow"]):
    r(I16 + f"ui/{_n}.png", dark_icon="elevenlabs:vfx/hud_1.png", cell=_i,
      look={"bright": 0.8})
r(I16 + "ui/weather_fog.png", fog_icon=I16 + "ui/weather_rain.png")  # Wolke, darunter Schwaden

# ------------------------------------------------------------------ Effekte (VFX)
# 4×4-Bögen: Zeile = Effekt, vier Bilder von links nach rechts
VFX_SHEETS = {
    "vfx_1": ["fire", "ice", "lightning", "poison"], "vfx_2": ["arcane", "holy", "nature", "death"],
    "vfx_3": ["heal", "buff", "debuff", "hit"], "hud_1": [None, None, "slash"],
}
for _s, _ids in VFX_SHEETS.items():
    for _i, _id in enumerate(_ids):
        if _id:
            r(f"res://assets/gfx/vfx/{_id}.png", effect=f"elevenlabs:vfx/{_s}.png", row=_i,
              gain={"nature": 1.9, "debuff": 1.9, "arcane": 1.3, "death": 1.3}.get(_id, 1.0))
