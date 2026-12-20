# Asset-Manifest (Bereich Grafik & Audio)

Stabile Pfade/IDs für Grafik, Audio und Schrift. **Andere Bereiche verweisen nur
auf diese Pfade** (in `data/*.json`, `.tres`, Code). Der Bereich Grafik & Audio
garantiert, dass jede hier gelistete Datei existiert – anfangs als Platzhalter,
später durch echte Assets ersetzt (**gleicher Pfad, gleiche Größe**).

Status: **v0 – Pfade festgelegt, Inhalte teils Platzhalter.** Neue Einträge nur
additiv; Pfade werden nicht umbenannt. Fehlt etwas: Issue im Bereich (#9–#16)
oder Eintrag im eigenen Abschnitt erbitten.

Maschinenlesbar: `assets/manifest.json` (gleicher Inhalt, wird von
`tests/graphics/` gegen die Dateien geprüft).

## Konventionen

| Art | Pfad-Schema | Größe | Hinweise |
|---|---|---|---|
| Biom-Flächen | `res://assets/gfx/biomes/<biom>/<fläche>.png` | 64×64, kachelbar | über `data/biomes/<biom>.tres` (BiomeTheme) – nicht direkt referenzieren |
| Gegner | `res://assets/gfx/monsters/<biom>/<id>.png` | 64×64 (Boss 128×128) | Billboard, Fußpunkt unten mittig, Alpha 0/255 |
| NPC (Billboard) | `res://assets/gfx/npc/<id>.png` | 64×64 | wie Gegner |
| Portraits | `res://assets/gfx/portraits/<id>.png` | 32×32 | Party-Leiste, Dialog |
| Deko/Objekte | `res://assets/gfx/deco/<biom\|common>/<id>.png` | 64×64 | Billboard bzw. Wand-Sprite |
| Item-Icons | `res://assets/gfx/icons/items/<id>.png` | 16×16 | 1 px Outline |
| Zauber-Icons | `res://assets/gfx/icons/spells/<id>.png` | 16×16 | |
| Schulen | `res://assets/gfx/icons/schools/<school>.png` | 16×16 | `fire`, `ice`, `lightning`, `arcane`, `holy`, `nature` |
| Status-Icons | `res://assets/gfx/icons/status/<id>.png` | 16×16 | IDs aus `docs/interfaces.md` |
| UI-Icons | `res://assets/gfx/icons/ui/<id>.png` | 16×16 | |
| Effekte (VFX) | `res://assets/gfx/vfx/<id>.png` | Streifen aus 64×64-Frames | **Frames = Breite / Höhe**, horizontal, ~10 fps |
| SFX | `res://assets/sfx/<id>.ogg` | – | `Audio.play_sfx("res://assets/sfx/door_open.ogg")` |
| Ambient-Loops | `res://assets/sfx/ambient/<biom>.ogg` | – | via `BiomeTheme.ambient_sound` |
| Musik | `res://assets/music/<id>.ogg` | – | via `BiomeTheme.music` / `Audio.play_music()` |
| Schrift | `res://assets/fonts/…` | – | s. Abschnitt Schrift |

Biome: `forest`, `cellar`, `vault`.

## Biom-Flächen (BiomeTheme)

`wall.png`, `wall_2.png` (Variante), `floor.png`, `ceiling.png` (nicht Wald),
`door.png`, `door_open.png` (Rahmen, Mitte transparent), `grate.png`,
`stairs_down.png`, `stairs_up.png` (nicht Wald), `pit.png`.

## Gegner

| Biom | IDs |
|---|---|
| forest | `wolf`, `bandit`, `giant_spider`, `boar` |
| cellar | `rat`, `skeleton`, `slime`, `bat` |
| vault | `zombie`, `golem`, `dark_mage`, `ghost`, `lich` (Boss, 128×128) |

Beispiel: `res://assets/gfx/monsters/cellar/skeleton.png`.

## NPCs & Portraits

- NPC-Billboards: `merchant`, `innkeeper`, `hermit`, `guard`, `priest`
- Portraits Party: `warrior`, `mage`, `cleric`, `rogue` (je `_1`, `_2`, z. B. `portraits/warrior_1.png`)
- Portraits NPC: `npc_merchant`, `npc_innkeeper`, `npc_hermit`, `npc_guard`, `npc_priest`

## Deko & Objekte

| Ordner | IDs |
|---|---|
| common | `chest`, `chest_open`, `sign`, `lever_up`, `lever_down`, `torch_wall`, `button`, `keyhole` |
| forest | `bush`, `stump`, `mushrooms`, `campfire`, `signpost`, `rock` |
| cellar | `barrel`, `crate`, `shelf`, `cobweb`, `bottles`, `bones` |
| vault | `altar`, `statue`, `bones`, `crystal`, `portal`, `sarcophagus` |

## Icons

**Items** (`icons/items/`): `sword`, `dagger`, `axe`, `mace`, `staff`, `bow`,
`shield`, `helmet`, `armor_leather`, `armor_chain`, `robe`, `boots`, `gloves`,
`ring`, `amulet`, `potion_health`, `potion_mana`, `potion_antidote`, `key`,
`key_gold`, `scroll`, `book`, `gold`, `food`, `torch`, `wood`, `stone`, `ore`,
`herb`, `gem`, `bone`, `pelt`.

**Zauber** (`icons/spells/`): `fireball`, `flame`, `ice_shard`, `frost`,
`lightning`, `chain_lightning`, `magic_missile`, `heal`, `heal_all`, `cure`,
`holy_light`, `shield`, `haste`, `bless`, `sleep`, `light`, `poison`,
`entangle`, `regen`, `silence`.

**Status** (`icons/status/`): `poison`, `sleep`, `paralyze`, `silence`, `blind`,
`shield`, `haste`, `bless`, `regen`.

**UI** (`icons/ui/`): `hp`, `mp`, `xp`, `gold`, `attack`, `defend`, `flee`,
`spellbook`, `inventory`, `map`, `quest`, `settings`.

## Effekte (VFX)

`slash`, `hit`, `fire`, `ice`, `lightning`, `arcane`, `holy`, `nature`,
`poison`, `heal`, `buff`, `debuff`, `death`.
Beispiel: `res://assets/gfx/vfx/fire.png` (z. B. 384×64 = 6 Frames).

## SFX (`res://assets/sfx/<id>.ogg`)

| Gruppe | IDs |
|---|---|
| Bewegung | `step_forest`, `step_cellar`, `step_vault`, `bump`, `stairs`, `fall` |
| Objekte | `door_open`, `door_close`, `door_locked`, `grate`, `lever`, `chest_open`, `trap`, `secret` |
| Beute | `pickup_gold`, `pickup_item`, `potion` |
| Kampf | `swing`, `hit`, `hit_crit`, `miss`, `block`, `monster_hurt`, `monster_die`, `party_hurt`, `party_die`, `victory`, `defeat` |
| Zauber | `spell_fire`, `spell_ice`, `spell_lightning`, `spell_arcane`, `spell_holy`, `spell_nature`, `spell_heal`, `spell_buff`, `spell_fail` |
| UI | `ui_click`, `ui_hover`, `ui_confirm`, `ui_cancel`, `ui_error`, `ui_open`, `ui_close`, `level_up`, `quest_update` |

## Musik & Ambient

- Musik: `res://assets/music/forest.ogg`, `cellar.ogg`, `vault.ogg`, `combat.ogg`,
  `boss.ogg`, `title.ogg`, `town.ogg`
- Ambient: `res://assets/sfx/ambient/forest.ogg`, `cellar.ogg`, `vault.ogg`

## Schrift

Folgt (Auswahl Issue #9): Pfad und Größen werden hier eingetragen.

## Audio-API (Autoload `Audio`)

Siehe `scripts/core/audio.gd` – `play_sfx(path)`, `play_ui(path)`,
`play_music(path, fade)`, `play_ambient(path, fade)`, `set_bus_volume(bus, linear)`.
