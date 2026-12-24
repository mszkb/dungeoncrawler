# Asset-Manifest (Bereich Grafik & Audio)

Stabile Pfade/IDs für Grafik, Audio und Schrift. **Andere Bereiche verweisen nur
auf diese Pfade** (in `data/*.json`, `.tres`, Code). Der Bereich Grafik & Audio
garantiert, dass jede hier gelistete Datei existiert – anfangs als Platzhalter,
später durch echte Assets ersetzt (**gleicher Pfad, gleiche Größe**).

Status: **v1.1 – alle Pfade mit echten Assets belegt** (offene CC0/CC-BY-Pakete plus
selbst erzeugte CC0-Pixelart für Lücken, siehe `CREDITS.md`). Neue Einträge nur
additiv; Pfade werden nicht umbenannt. Fehlt etwas: Issue im Bereich (#9–#16)
oder Eintrag im eigenen Abschnitt erbitten.

![Biome mit echten Assets: Wald, Keller, Gewölbe](images/assets_biomes.png)

Maschinenlesbar: `assets/manifest.json` (gleicher Inhalt, wird von
`tests/graphics/` gegen die Dateien geprüft).

## Konventionen

| Art | Pfad-Schema | Größe | Hinweise |
|---|---|---|---|
| Biom-Flächen | `res://assets/gfx/biomes/<biom>/<fläche>.png` | 128×128 (im Wald `wall`, `wall_2`, `floor` 64×64), kachelbar | über `data/biomes/<biom>.tres` (BiomeTheme) – nicht direkt referenzieren |
| Gegner | `res://assets/gfx/monsters/<biom>/<id>.png` | 48×48 bis 160×160 (Körpergröße) | Billboard, Fußpunkt unten mittig, Alpha 0/255 |
| NPC (Billboard) | `res://assets/gfx/npc/<id>.png` | 96×96 | wie Gegner, düster gemalt |
| Portraits | `res://assets/gfx/portraits/<id>.png` | 64×64 | Party-Leiste, Dialog |
| Deko/Objekte | `res://assets/gfx/deco/<biom\|common>/<id>.png` | 96×96 | Billboard bzw. Wand-Sprite |
| Item-Icons | `res://assets/gfx/icons/items/<id>.png` | 24×24 | 1 px Outline |
| Zauber-Icons | `res://assets/gfx/icons/spells/<id>.png` | 24×24 | |
| Schulen | `res://assets/gfx/icons/schools/<school>.png` | 24×24 | `fire`, `ice`, `lightning`, `arcane`, `holy`, `nature` |
| Status-Icons | `res://assets/gfx/icons/status/<id>.png` | 16×16 | IDs aus `docs/interfaces.md` |
| UI-Icons | `res://assets/gfx/icons/ui/<id>.png` | 16×16 | |
| Effekte (VFX) | `res://assets/gfx/vfx/<id>.png` | Streifen aus vier 64×64-Frames | **Frames = Breite / Höhe**, horizontal, ~10 fps, Palette `vfx-dark.hex` |
| SFX | `res://assets/sfx/<id>.ogg` | – | `Audio.play_sfx("res://assets/sfx/door_open.ogg")` |
| Ambient-Loops | `res://assets/sfx/ambient/<biom>.ogg` | – | via `BiomeTheme.ambient_sound` |
| Musik | `res://assets/music/<id>.ogg` | – | via `BiomeTheme.music` / `Audio.play_music()` |
| Schrift | `res://assets/fonts/…` | – | s. Abschnitt Schrift |

Biome: `forest`, `cellar`, `vault`.

## Biom-Flächen (BiomeTheme)

`wall.png`, `wall_2.png` (Variante), `floor.png`, `ceiling.png` (nicht Wald),
`door.png`, `door_open.png` (Rahmen, Mitte transparent), `grate.png`,
`stairs_down.png`, `stairs_up.png` (nicht Wald), `pit.png`.

Keller und Gewölbe sind düster gemalt (v1.12, #80): 128×128, Palette `interior-dark.hex`. Tür und
Türrahmen sitzen auf `wall.png`, Treppe und Grube auf `floor.png`, die Luke auf `ceiling.png`,
deshalb gehen die Fugen ins Nachbarfeld weiter. Das Gitter ist freigestellt.

Dazu (Paket E) `arch.png` (128×128, Mitte transparent) und `pillar.png` (48×128 bzw. 40×128),
`BiomeTheme`-Felder `arch`, `arch_spacing`, `pillar`, `pillar_spacing`. Der Renderer setzt sie selbst
(`InteriorSupports`): Bögen am Übergang vom Gang in einen Raum und im Gang alle drei Felder, Säulen
an Ecken, an denen vier offene Felder zusammenstoßen. Sie blockieren nichts, die Karten bleiben gleich.

![Keller und Gewölbe im Renderer](images/assets_interior_dark.png)

**Offene Optik (Wald, Wizardry-7-Stil)** unter `assets/gfx/biomes/forest/w7/`: Bäume und
Dickicht 128×192 (Alpha 0/255, Anker unten mittig, hell, ohne Nebel), Böden 128×128
nahtlos, Deko 64×64 mit Alpha, Panorama 800×80 (2×) bzw. 1600×160, horizontal nahtlos,
Baumlinie unten. Eingebunden über die `BiomeTheme`-Felder `wall_sprites`,
`floor_variants`, `backdrop`, `deco_sprites` (siehe `docs/adr/0002-open-biome.md`).

## Gegner

| Biom | IDs |
|---|---|
| forest | `wolf`, `bandit`, `giant_spider`, `boar`, `bandit_archer`, `druid`, `treant`, `ogre`, `bandit_leader` |
| cellar | `rat`, `skeleton`, `slime`, `bat`, `cultist`, `ghoul`, `giant_rat`, `rat_king` |
| vault | `zombie`, `golem`, `dark_mage`, `ghost`, `lich` (Velmor), `skeleton`, `skeleton_archer`, `rune_golem`, `wraith`, `ink_shade` |

Die IDs decken `data/monsters/*.json` ab: Pfad = `res://assets/gfx/monsters/<biome>/<id>.png`.

Beispiel: `res://assets/gfx/monsters/cellar/skeleton.png`.

**Größe (v1.10, #80):** Die Bildgröße ist die Körpergröße, ein Pixel ist bei allen gleich groß
(Wunsch des Projektinhabers). Ratte 48, Fledermaus und Riesenratte 64, Schleim 72, Wolf 80,
Spinne, Keiler und Ghul 88, Menschengröße 96 bis 104, Rattenkönig und Velmor 128, Golem 144,
Baumwächter 152, Oger 160 (`MONSTER_SIZE` in `tools/assets/manifest.py`). Der Kampf zeichnet die
Sprites bis Menschengröße 1:1, große Gegner 1,25- bis 1,5-fach (`CombatStage`). Test: `tests/graphics/test_monsters.gd`.

**Animation im Kampf** (`CombatAnim`): läuft per Code für alle Gegner, harte Posen ohne Tween
(Zucken etwa jede Sekunde, starrer Sprung mit Aufblitzen beim Angriff). Zusatzbilder sind
optional, neben `<id>.png`: `<id>_idle.png` wechselt etwa alle 0,75 s hart mit dem Grundbild,
`<id>_attack.png` steht rund 0,3 s beim Angriff und darf größer sein. Quadratisch, gleicher
Maßstab wie das Grundbild, Füße unten mittig, Alpha 0/255. Die Aufstellung richtet sich nach dem
Grundbild. Fehlt ein Bild, bewegt der Code das Grundbild.
Bilder gibt es für alle 24 Gegner; `cellar/skeleton` hat keine, weil der Kampf
`vault/skeleton` nutzt. Kantenlänge der
Angriffsbilder: `POSES` in `tools/assets/manifest.py`.
Abschaltbar: Optionen → Text → „Gegner bewegen sich im Kampf“ (`UiSettings` `enemy_anim`).

## NPCs & Portraits

- NPC-Billboards: `merchant`, `innkeeper`, `hermit`, `guard`, `priest`, `signpost`, `ghost`,
  `chronicler`, `velmor`, `prisoner`, `mayor`, neu `ferryman` (Fährmann, #81). 96×96, passend zu den Porträts
- Seit Paket E düster: fast schwarzer Grund, Palette `ui-dark.hex`, dieselben Köpfe wie zuvor
- Portraits Party: `warrior`, `mage`, `cleric`, `rogue` (je `_1` bis `_4`, eins je Volk;
  Zuordnung in `CREDITS.md`). 64×64, deckend; der Party-Slot skaliert auf 32
- Portraits NPC: `npc_<id>` für alle NPC-Billboards oben, `npc_ferryman` (Fährmann, #81), dazu Aliase `forest_hermit`,
  `cellar_innkeeper` (von Dialogen genutzt). Test: `tests/graphics/test_portraits.gd`

## Wald im W7-Stil (`biomes/forest/w7/`, v1.3, additiv)

Freistehende, gemalte Sprites mit Transparenz statt 64er-Kachelwänden, damit das Raster im
Wald verschwindet (Auftrag „Wald wie Wizardry 7“). Vertrag mit dem Renderer (Integrations-
Session baut ein; BiomeTheme-Felder `wall_sprites`, `floor_variants`, `backdrop`,
`deco_sprites`):

| Datei | Größe | Verwendung |
|---|---|---|
| `tree_1` … `tree_8` | 128×192, Alpha 0/255 | Wandzelle: Billboard zur Kamera, ca. 1,3 Zellen breit, 1,9 hoch, Anker unten mittig (`alpha_scissor` 0.5); Variante per Seed aus den Koordinaten. `tree_7` = Dickicht |
| `ground_1` … `ground_4` | 128×128, deckend, nahtlos | Boden je Zelle gemischt (`ground_2` Herbstlaub kräftig – sparsam bzw. weich überblenden, sonst wird das Raster sichtbar) |
| `backdrop` | 800×80 (2× skalieren → 1600×160), links/rechts nahtlos | Himmel + ferne Baumlinie hinter allem; pro 90°-Drehung 400 px (bei 2×) versetzen |
| `deco_{bush,fern,mushrooms,log,rock,grass}` | 64×64, Alpha 0/255 | Deko-Billboards am Zellrand, verdecken Kanten |

Assets kommen hell und ohne Nebel (Tiefenabdunkelung/Nebel macht der Shader).
Test: `tests/graphics/test_forest_w7.gd` (harter Alpha, Anker, Größen, Nähte).

## Boden-Clutter (`biomes/<biom>/clutter/`, v1.4, additiv)

Kleine freistehende Sprites 64×64 (Alpha 0/255, Anker unten mittig), je Motiv drei
Varianten `<motiv>_1..3.png` mit **gemeinsamem Maßstab** – kleine Dinge (Kiesel, Pfütze)
füllen die Fläche nicht aus, damit die Größen untereinander stimmen. Gedacht als Billboards
wie `deco_*` (ca. 0,5 Zelle), mehrere pro Zelle, zufällig versetzt (Seed aus Koordinaten).

| Biom | Motive | Status |
|---|---|---|
| forest | `stones`, `mushrooms`, `leaves`, `twigs`, `tufts`, `roots`, `moss` | für `deco_sprites` bzw. eigene Clutter-Liste (Renderer) |
| cellar | `rubble`, `bones`, `shards`, `puddles`, `straw`, `containers` | auf Vorrat (Innenraum-Renderer) |
| vault | `bonepiles`, `urns`, `dust`, `candles`, `crystals` | auf Vorrat (Innenraum-Renderer) |

Einzelne Motive füllen den Rahmen nur teilweise (`CLUTTER_FILL` in `tools/assets/recipes.py`):
Waldpilze auf 55 %, weil sie auf Distanz 1 wie Büsche wirkten.

Test: `tests/graphics/test_clutter.gd` (Größe, harter Alpha, Anker, Varianten verschieden).

## Himmel (#76, v1.5, additiv)

| Datei | Größe | Art |
|---|---|---|
| `biomes/forest/w7/backdrop_treeline.png` | 800×80 | Baumlinie, Himmel Alpha 0, Bäume bis zur Unterkante, horizontal nahtlos, hell (Tönung im Shader) |
| `sky/clouds.png` | 800×60 | lose Wolken, Alpha hart, an der Naht frei (nahtlos), neutral grau zum Tönen |

`backdrop.png` und `backdrop_treeline.png` bleiben als Rückfall. Im Einsatz ist seit der neuen
Fernsicht `far_silhouette.png` (1600×160, 1×): nur Umrisse, Rot = Reihe (dunkel = nah), Farbe macht
der Shader; erzeugt mit `tools/assets/far_forest.py`, nicht im Manifest, weil keine Palettenfarben. Sterne und Mond macht der Renderer prozedural.

## Zufällige Umgebungsgeräusche (`sfx/random/<biom>_<name>.ogg`, #75)

Kurze Einzelgeräusche (2,1–6,0 s, mono), **kein Loop** (nicht unter `ambient/`, das sind die
Loops). Ziel −24 LUFS (bewusst leiser als Spiel-SFX, wirkt entfernt), Limiter 0,6.
13 je Biom:

- Wald: bell, branch, crows, footsteps, growl, nightbird, owl, rustle, scream, treecreak, wind, wings, wolf
- Keller: beam, chains, door, drips, footsteps, groan, knock, metal, pebbles, rats, scratch, thud, whisper
- Gewölbe: bones, breath, crystal, draft, footsteps, murmur, rumble, scream, sigh, stone, stonedrop, toll, whispers

**Gemessene Streuung** (ebur128 nach dem Bau): integrierte Lautheit −32,9 bis −21,1 LUFS,
Median −25,0 LUFS; True Peak höchstens −1,4 dBTP. Am leisesten sind kurze Einzelschläge
(`vault_stonedrop`, `cellar_drips`, `cellar_thud`), bei denen die integrierte Lautheit die
wahrgenommene unterschätzt; am lautesten Rufe (`forest_owl`, `forest_scream`, `forest_nightbird`).
Der Scheduler sollte trotzdem pro Datei eine Lautstärke erlauben (`data/ambient_sounds.json`).
Test: `tests/graphics/test_sky_ambient.gd` (≥ 12 je Biom, kein Loop, 1,5–8 s).

## Wetter (`weather/`, #77, v1.6, additiv)

| Datei | Größe | Art |
|---|---|---|
| `rain_1..3.png` | 2×8, 2×12, 3×16 | Regenstreifen, leicht schräg, Alpha hart |
| `snow_1..6.png` | 2×2, 2×2, 3×3, 3×3, 5×5, 5×5 | Flocken, je Größe voll/rund und Kreuz/Stern |
| `leaf_1a..4b.png` | 6×6 | 4 Blätter (Farben), Frame `a` flach, `b` hochkant (2-Frame-Flattern) |
| `dust_1.png` | 2×2 | Staubkorn |
| `puddles.png` | 128×128 | Pfützen-Overlay, Alpha, Rand frei → nahtlos |
| `snow_cover.png` | 128×128 | Schneedecke, deckend, nahtlos (Palette macht sie leicht mint, Tönung im Shader) |
| `snow_patch_1..3.png` | 64×64 | Schneeflecken, Alpha |

HUD-Icons 16×16 (mit Umriss wie die übrigen UI-Icons) unter `icons/ui/`: `time_dawn`,
`time_day`, `time_dusk`, `time_night`, `weather_clear`, `weather_wind`, `weather_rain`,
`weather_snow`.

Loops unter `sfx/ambient/weather/` (mono, 24 s, −18 LUFS, True Peak ≤ −3,2 dBTP, Naht mit
50 ms Überblendung, `loop=true` im Import): `rain_light`, `rain_heavy`, `wind`, `snow`,
`night_forest`. Test: `tests/graphics/test_weather.gd`.

## Wasser (#81, v1.7, additiv; Vertrag: ADR 0003)

| Datei | Größe | Art |
|---|---|---|
| `water/water_1..2.png` | 128×128 | deckend, nahtlos, hell |
| `water/shallow.png` | 128×128 | deckend, nahtlos, Kiesgrund ist gemalt; mehr Durchsicht über Alpha im Shader |
| `water/shore_n.png` | 128×32 | Uferstreifen auf dem Landfeld, Wasserseite oben, links/rechts nahtlos |
| `water/shore_corner.png` | 32×32 | Wasser an der Ecke oben links, für Landfelder mit Wasser nur in der Diagonale |
| `biomes/forest/clutter/{reeds,water_stones}_1..3.png` | 64×64 | wie Boden-Clutter |
| `icons/items/boat.png` | 24×24 | Inventar-Icon |

Audio: `sfx/ambient/water_lake.ogg` (24 s, Loop, −20 LUFS), `sfx/splash_1..2.ogg`.
Test: `tests/graphics/test_water_assets.gd`.

## UI-Skin (`ui/`, #80, v1.8, additiv; Vertrag: `docs/ui-skins.md`)

9-Slice-Texturen für `data/ui/skin.tres`, Dateiname = Feldname, Rand = `<feld>_margin`:
`panel`, `window`, `dialog_box`, `slot_frame`, `portrait_frame`, `combat_panel`, `combat_panel_active` (32×32),
`title_bar` (36×16), `line_edit` (32×14), `button_normal/hover/pressed/disabled` (36×18),
`view_frame` (48×48). Verzierung nur in den Ecken, Kanten und Fläche einfarbig je Zeile/Spalte.
`frame_pillar.png` (112×250, linke Party-Spalte, rechts gespiegelt) und `frame_ground.png`
(128×128, kachelbar) sind der Hintergrund des Spielrahmens (`UiGameGround`);
Der User hat sich für diesen Steingrund (Variante A, Stein mit Rissen) entschieden.
`title_bg.png` (640×360) ist der Titelhintergrund, noch nicht eingebunden.

Nach Änderungen: `pipeline.py build gfx/ui/`, `--import`, dann
`godot --headless -s res://scripts/ui/theme_builder_cli.gd`.
Test: `tests/graphics/test_ui_skin_assets.gd`.

## Deko & Objekte

Seit v1.11 (#80) gemalt, 96×96, Stil und Palette wie die NPC-Figuren (`docs/style-study-monsters.md`).

| Ordner | IDs |
|---|---|
| common | `chest`, `chest_open`, `sign`, `lever_up`, `lever_down`, `torch_wall`, `button`, `keyhole`, `inscription` (Wandtafel), `note`, `notebook` (am Boden, 32×32) |
| forest | `bush`, `stump`, `mushrooms`, `campfire`, `signpost`, `rock`, `border_stone`, `flood_stone`, `well_slab`, `barge` |
| cellar | `barrel`, `crate`, `shelf`, `cobweb`, `bottles`, `bones` |
| vault | `altar`, `statue`, `bones`, `crystal`, `portal`, `sarcophagus`, `niche` (Knochennische), `tablet`, `memorial` (Schrifttafeln; alle drei Wand-Sprites) |

## Icons

Seit Paket E düster, Palette `ui-dark.hex` (wie die Porträts), Größen unverändert.
Steinknöpfe unten rechts: `icons/ui/{camp,home}.png`, 16×16, gleiche Palette. Bücherregal
darüber: `ui/book_niche.png`, 112×71, deckend, eigene Palette `books-dark.hex` (64 Farben).

Seit v1.9 (#80) KI-Icons aus 4×4-Bögen: Items, Zauber und Schulen 24×24, Status und UI 16×16.
Allgemeine IDs (`sword`, `key` …) zeigen dasselbe Motiv wie die passende Item-ID
(`ICON_SAME` in `recipes.py`). Test: `tests/graphics/test_icons.gd`.

**Items** (`icons/items/`): `sword`, `dagger`, `axe`, `mace`, `staff`, `bow`,
`shield`, `helmet`, `armor_leather`, `armor_chain`, `robe`, `boots`, `gloves`,
`ring`, `amulet`, `potion_health`, `potion_mana`, `potion_antidote`, `key`,
`key_gold`, `scroll`, `book`, `gold`, `food`, `torch`, `wood`, `stone`, `ore`,
`herb`, `gem`, `bone`, `pelt`. Außerdem je ein Icon für jede Item-ID aus
`data/items/*.json` (`res://assets/gfx/icons/items/<item_id>.png`, z. B. `long_sword`,
`potion_heal`, `seal_moon`, `wine_key`; vollständige Liste in `assets/manifest.json`).

**Zauber** (`icons/spells/`): `fireball`, `flame`, `ice_shard`, `frost`,
`lightning`, `chain_lightning`, `magic_missile`, `heal`, `heal_all`, `cure`,
`holy_light`, `shield`, `haste`, `bless`, `sleep`, `light`, `poison`,
`entangle`, `regen`, `silence`; neu, noch keinem Zauber zugeordnet: `levitate`, `recall`,
`detect_secrets`, `disintegrate`, `revive`.

**Status** (`icons/status/`): `poison`, `sleep`, `paralyze`, `silence`, `blind`,
`shield`, `haste`, `bless`, `regen`.

**UI** (`icons/ui/`): `hp`, `mp`, `xp`, `gold`, `attack`, `defend`, `flee`,
`spellbook`, `inventory`, `map`, `quest`, `settings`.

## Effekte (VFX)

`slash`, `hit`, `fire`, `ice`, `lightning`, `arcane`, `holy`, `nature`,
`poison`, `heal`, `buff`, `debuff`, `death`.
Beispiel: `res://assets/gfx/vfx/fire.png` (256×64 = 4 Frames).

## SFX (`res://assets/sfx/<id>.ogg`)

| Gruppe | IDs |
|---|---|
| Bewegung | `step_forest`, `step_cellar`, `step_vault`, `bump`, `stairs`, `fall` |
| Objekte | `door_open`, `door_close`, `door_locked`, `grate`, `lever`, `chest_open`, `trap`, `secret` |
| Beute | `pickup_gold`, `pickup_item`, `potion` |
| Kampf | `swing`, `hit`, `hit_crit`, `miss`, `block`, `monster_hurt`, `monster_die`, `party_hurt`, `party_die`, `victory`, `defeat` |
| Zauber | `spell_fire`, `spell_ice`, `spell_lightning`, `spell_arcane`, `spell_holy`, `spell_nature`, `spell_heal`, `spell_buff`, `spell_fail`, `spell_poison`, `spell_resurrection` |
| UI | `ui_click`, `ui_hover`, `ui_confirm`, `ui_cancel`, `ui_error`, `ui_open`, `ui_close`, `level_up`, `quest_update` |

**Gegnerlaute** (`res://assets/sfx/monster/<id>.ogg`, v1.2, additiv): ein kurzer Laut
(0,7–2,5 s, kein Loop) je ID aus `data/monsters/*.json`, z. B.
`Audio.sfx("monster/wolf")`. Der Kampf (`CombatSfx.for_event`) spielt sie bei Tod und Schaden über Zeit, Fallback `monster_die`/`monster_hurt`. IDs: `bandit`, `bandit_archer`,
`bandit_leader`, `bat`, `boar`, `cultist`, `druid`, `ghost`, `ghoul`, `giant_rat`,
`giant_spider`, `ink_shade`, `ogre`, `rat`, `rat_king`, `rune_golem`, `skeleton`,
`skeleton_archer`, `slime`, `treant`, `velmor`, `wolf`, `wraith`, `zombie`. KI-generiert
(ElevenLabs, siehe `CREDITS.md`); neue Gegner brauchen einen eigenen Laut (Test
`test_every_monster_has_own_sfx`).

Zauber-Sounds: `SpellSfx.key_for(spell)` wählt nach Effekt (Wiederbeleben →
`spell_resurrection`, Gift verursachen → `spell_poison`), Kategorie (Heilung → `spell_heal`,
Unterstützung/Schutz → `spell_buff`) und sonst Schule (`spell_<school>`). Die Sounds
`spell_fire/ice/lightning/arcane/holy/heal/poison/resurrection` sind ElevenLabs-Sounds des
Projektinhabers (Ausnahme, siehe `CREDITS.md`).

## Musik & Ambient

- Musik: `res://assets/music/forest.ogg`, `cellar.ogg`, `vault.ogg`, `combat.ogg`,
  `boss.ogg`, `title.ogg`, `town.ogg`
- Ambient: `res://assets/sfx/ambient/forest.ogg`, `cellar.ogg`, `vault.ogg`

## Schrift (für den UI-Bereich)

| Datei | Zweck | Größe | Lizenz |
|---|---|---|---|
| `res://assets/fonts/Alegreya-SemiBold.ttf` | **UI-Standard** (alle Texte) | `font_size = 12`, Zeilenhöhe 12 px über `UiThemeBuilder` | SIL OFL 1.1 |
| `res://assets/fonts/Alegreya-ExtraBold.ttf` | Überschriften, Titel | `font_size = 15` und größer | SIL OFL 1.1 |
| `res://assets/fonts/PublicPixel.ttf` | nur Debug-Overlay | `font_size = 8` | CC0 (GGBotNet) |

Alle enthalten ä ö ü Ä Ö Ü ß (Tests: `tests/graphics/test_asset_manifest.gd`,
`tests/ui/test_text_fits.gd`). Alegreya wird mit Kantenglättung importiert und in
Fensterauflösung gezeichnet. Nicht direkt laden, sondern über `UiThemeBuilder.font()`
bzw. `heading_font()` (Zeilenhöhe, Ziffern) oder einfach das Projekt-Theme erben. Der
Lizenztext `assets/third_party/alegreya/OFL.txt` ist in allen Exporten enthalten.

## Audio-API (Autoload `Audio`, `scripts/core/audio.gd`)

```gdscript
Audio.sfx("door_open")                     # ID aus der SFX-Tabelle oben
Audio.play_sfx(path_or_stream, volume_db := 0.0, pitch := 1.0, pitch_variation := 0.0)
Audio.ui("ui_click")                       # UI-Bus, eigener Pool
Audio.play_music("res://assets/music/boss.ogg", fade := 1.5)   # Crossfade, Loop
Audio.play_ambient(path, fade := 1.5); Audio.stop_music(fade); Audio.stop_ambient(fade)
Audio.apply_biome(theme)                   # Musik + Ambient aus BiomeTheme
Audio.set_bus_volume(&"Music", 0.7)        # linear 0..1; get_bus_volume, set_bus_mute
Audio.save_settings(); Audio.load_settings()   # user://audio.cfg (beim Start geladen)
```

Busse: `Master`, `Music`, `SFX`, `Ambient`, `UI`. SFX-Pool: 12 Stimmen
(älteste wird ersetzt), gleicher Sound max. alle 40 ms. Musik/Ambient loopen.

**Automatik** (je Flag abschaltbar): `auto_biome_audio` (bei `Events.map_loaded`
Biom-Musik und -Ambient), `auto_footsteps` (Schritt `BiomeTheme.step_sfx` bei
`Events.player_moved`, `bump` bei `Events.player_bumped`), `auto_combat_music`
(`combat.ogg` bei `Events.combat_started`, bei `combat_ended` `victory`/`defeat`
und zurück zur vorherigen Musik). Andere Bereiche spielen ihre Sounds selbst,
z. B. Levels `Audio.sfx("door_open")`, Zauber `Audio.play_sfx(spell["sfx"])`.

## Übersicht & Lücken

![Sprites: Gegner, NPCs, Portraits, Deko](images/assets_sprites.png)
![Icons und VFX](images/assets_icons.png)
![Porträts](images/assets_portraits.png)
![Icons](images/assets_icons_ai.png)
![Monster](images/assets_monsters.png)
![NPC-Figuren und Deko](images/assets_npc_deco.png)

Bekannte Lücken / Kandidaten für Eigenproduktion (#9):

- **Gegner-Animation (#14):** derzeit je ein Einzelbild; Idle-2-Frame, Treffer- und
  Tod-Frame fehlen (Renderer kann bisher nur Einzelbilder). Vorschlag: zusätzliche
  Dateien `<id>_hit.png`, `<id>_idle2.png` (additiv, gleiche Größe).
- **Wald (#11):** Baumwand, Tor, Gitter sind prozedural (`selfmade.py`), Himmel ist
  eine Farbe; Wasser/Sumpf-Boden fehlt. `wall_2` (Dickicht) und `floor` sind KI-generiert.
- **KI-Texturen (ElevenLabs):** Wand, Wand 2 und Boden für Keller/Gewölbe sowie Wald-Dickicht
  und -Boden (Rezepte `EL` in `recipes.py`, Credits in `CREDITS.md`). Decken und die
  Wald-Baumwand blieben CC0 (KI-Fassung nach Palettenreduktion zu rot/verrauscht).
- **VFX:** `slash`, `hit`, `lightning`, `arcane`, `holy`, `nature`, `buff` prozedural.
- **Musik:** `title` und `vault` sind ruhige Ambient-Stücke; ein eigenes Titelthema fehlt.

## Pipeline (Issue #10)

```bash
python3 -I tools/assets/fetch_packs.py      # Quellen -> build/asset_src/ (nicht im Repo)
python3 -I tools/assets/pipeline.py build   # Grafiken bauen (optional Filter: monsters …)
python3 -I tools/assets/audio_build.py      # SFX/Musik/Ambient bauen (ffmpeg)
python3 -I tools/assets/pipeline.py sheet /tmp/sheet.png icons   # Kontaktbogen
python3 -I tools/assets/pipeline.py quantize in.png out.png --size 64  # Einzeldatei angleichen
python3 tools/assets/manifest.py            # assets/manifest.json neu schreiben
```

- **Rezepte** (`tools/assets/recipes.py`): Quelle + Ausschnitt/Sheet-Zelle +
  Farbe (Hue/Sättigung/Helligkeit, Tint für Silhouetten) + Ebenen. Biom-Texturen
  werden automatisch aufgehellt (der Renderer dunkelt ab), danach Alpha 0/255 und
  Resurrect-64-Palette, Icons optional mit 1 px Outline.
- **Lücken** füllt `tools/assets/selfmade.py` (prozedurale CC0-Pixelart).
- **KI-Bilder** (Paket `elevenlabs:`): 1024²-Master unter `build/asset_src/elevenlabs/files/`
  (nicht per `fetch_packs.py` abrufbar). Rezept-Optionen `box` (Box-Filter auf n×n),
  `median` (Rauschfilter), `seam` (Kachelnähte an beiden Achsen angleichen). Fehlt ein
  Master, überspringt `build` die Datei und lässt die Version im Repo stehen.
- **Eigene Grafiken ersetzen Fremd-Assets**: Datei mit gleichem Namen und gleicher
  Größe unter dem Manifest-Pfad ablegen und das Rezept entfernen (sonst
  überschreibt der nächste `build` sie). `tests/graphics/` prüft Größe, Palette und
  Alpha.
- Screenshots: `xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 res://tools/assets/biome_shots.tscn -- --out=docs/images`
