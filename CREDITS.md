# Credits & Lizenzen

Nur **CC0** oder **CC-BY** (3.0/4.0). Jede verwendete Datei hier eintragen:
Datei/Ordner · Autor · Quelle · Lizenz · Änderungen.

## Software & Bibliotheken

| Komponente | Autor | Quelle | Lizenz |
|---|---|---|---|
| Godot Engine 4.8 | Godot Engine contributors | https://godotengine.org | MIT |
| GUT 9.7.1 (`addons/gut/`) | Butch Wesley & contributors | https://github.com/bitwes/Gut | MIT |
| gdtoolkit (nur Entwicklung) | Pawel Lampe & contributors | https://github.com/Scony/godot-gdscript-toolkit | MIT |

## Paletten

| Datei | Autor | Quelle | Lizenz | Änderungen |
|---|---|---|---|---|
| `assets/palettes/resurrect-64.hex`, `.png` | Kerrie Lake | https://lospec.com/palette-list/resurrect-64 | frei nutzbar (Lospec-Palette; Credits erwünscht) | als 64×1-PNG exportiert |

## Grafik

| Datei | Autor | Quelle | Lizenz | Änderungen |
|---|---|---|---|---|
| `assets/gfx/placeholder/*` | Projekt (generiert) | `tools/gen_placeholders.py` | CC0 | Platzhalter (nur noch von Testkarten genutzt) |
| `assets/gfx/biomes/*/{ceiling,door,door_open,stairs_down}.png` (Keller, Gewölbe; Wald: `stairs_down`), `assets/gfx/monsters/**`, `assets/gfx/npc/*`, `assets/gfx/portraits/*` (Kopfausschnitte), `assets/gfx/deco/common/chest*.png`, `deco/forest/{bush,rock}.png`, `deco/cellar/crate.png`, `deco/vault/{altar,statue,portal,sarcophagus,crystal}.png`, `assets/gfx/vfx/{fire,ice,poison,debuff,death,heal}.png` | Dungeon-Crawl-Stone-Soup-Tile-Künstler, gesammelt von MedicineStorm | https://opengameart.org/content/dungeon-crawl-32x32-tiles | CC0 | 32→64 px skaliert (Nearest), Farbton/Sättigung/Helligkeit angepasst, auf Resurrect 64 reduziert, Portraits ausgeschnitten, Grube/Runen/Leiter überlagert (Rezepte: `tools/assets/recipes.py`) |
| `assets/gfx/icons/items/{staff,bow,shield,helmet,ring,amulet,potion_health,potion_mana,potion_antidote,key,key_gold,scroll,book,gold,food,ore,gem,amulet_wisdom,antidote,cage_key,cellar_key,forest_key,iron_helm,iron_shield,leather_cap,long_bow,names_book,oak_staff,potion_heal,potion_minor_heal,ration,ring_vigor,rusty_key,scroll_revive,seal_moon,seal_star,seal_sun,short_bow,smelling_salts,ulf_ring,vault_key,wine_key,wooden_shield}.png`, `assets/gfx/icons/ui/{gold,spellbook}.png` | Kyrise | https://opengameart.org/content/kyrises-free-16x16-rpg-icon-pack | **CC-BY 4.0** | aus Spritesheet ausgeschnitten, teils Farbton geändert, auf Resurrect 64 reduziert |
| `assets/gfx/icons/items/{sword,dagger,axe,mace,armor_leather,armor_chain,robe,plate_armor,long_sword,short_sword,spear,war_hammer,battle_axe,chain_mail,leather_armor}.png` | Shade | https://opengameart.org/content/16x16-weapon-rpg-icons, https://opengameart.org/content/16x16-assorted-rpg-icons | CC0 | ausgeschnitten, Palette |
| `assets/gfx/icons/spells/*`, `icons/schools/*`, `icons/status/*`, `icons/ui/{hp,attack,defend,flee,inventory,map,quest,settings}.png`, `icons/items/{boots,gloves,leather_boots,leather_gloves,crowbar,lockpick}.png` | OwlishMedia | https://opengameart.org/content/rpg-ui-icons | CC0 | 32→16 px verkleinert, Silhouetten eingefärbt, Palette |
| übrige Dateien unter `assets/gfx/` (Waldwände/-tor, Gitter, Deckenluken, Grube, Runen, Deko wie Fass/Hebel/Fackel/Schild/Spinnennetz, einzelne Icons, VFX `slash`, `hit`, `lightning`, `arcane`, `holy`, `nature`, `buff`) | Projekt (prozedural) | `tools/assets/selfmade.py` | CC0 | – |
| `icon.svg` | Projekt | – | CC0 | – |

### KI-generierte Grafik (ElevenLabs)

**Ausnahme von der CC0/CC-BY-Regel, vom Projektinhaber beauftragt** (wie die Gegnerlaute).
Erzeugt über den ElevenLabs-Connector (Creator-Plan des Projektinhabers), Modell
**GPT Image 2.5 Sunburst** (`gpt-image-2.5-sunburst`, 1024×1024, Qualität „medium“), am
**2026-12-21**, eine Variante je Fläche. Lizenz: Nutzungsbedingungen von ElevenLabs
(https://elevenlabs.io/terms-of-use), keine CC-Lizenz. Verarbeitung mit
`tools/assets/pipeline.py` (Rezepte `EL`/`EL_TUNE` in `tools/assets/recipes.py`):
Box-Filter 1024→64, ggf. Median 3 und Farbton/Sättigung, Nähte an beiden Achsen
angeglichen, Helligkeit angehoben, auf Resurrect 64 reduziert. Die Gruben (`pit.png`)
liegen auf dem jeweiligen neuen Boden (Grube selbst: `selfmade.py`, CC0). Master liegen
nicht im Repo. Alle Prompts beginnen mit: *„Chunky low-resolution pixel art … texture for a
1990s first-person dungeon crawler, drawn on a 32x32 pixel grid and upscaled with big hard
square pixels.“* und enden mit *„Seamless tileable left-right and top-bottom, … even
lighting, no vignette, no text, fills the whole frame.“*

| Datei | Prompt (Kern) |
|---|---|
| `assets/gfx/biomes/cellar/wall.png` | Chunky low-resolution pixel art wall texture for a 1990s first-person dungeon crawler, drawn on a 32x32 pixel grid and upscaled with big hard square pixels. Exactly 4 horizontal rows of large stone-and-brick blocks, each block about 16 pixels wide and 8 pixels tall, staggered running bond, thick dark mortar lines 1 pixel wide. Warm ochre, rust and brown tones, 3 shades per block, highlight on the top-left edge of each block, a single small crack. Seamless tileable left-right and top-bottom, flat front view, even lighting, no vignette, no moss, no text, fills the whole frame. |
| `assets/gfx/biomes/cellar/wall_2.png` | … (wie oben) Exactly 4 horizontal rows of large old cellar bricks, … several bricks cracked or partly broken out, one small wooden plank peg, a damp dark stain. … |
| `assets/gfx/biomes/cellar/floor.png` | … floor texture … Cellar floor seen from directly above: 4 by 4 large square worn flagstones with dark gaps, grey-brown stone with a little dirt and straw, a few cracks. … top-down view … |
| `assets/gfx/biomes/vault/wall.png` | … Ancient crypt vault wall: exactly 4 horizontal rows of large cut stone blocks, each block about 16 pixels wide and 8 pixels tall, staggered, thin dark joints 1 pixel wide. Cold blue-grey and slate violet stone in 3 shades, highlight on the top-left edge, a few chips. … |
| `assets/gfx/biomes/vault/wall_2.png` | … wie `vault/wall`, dazu: two blocks carved with simple glowing turquoise runes … no text or letters … |
| `assets/gfx/biomes/vault/floor.png` | … Crypt floor seen from directly above: 2 by 2 large polished square slate tiles in cold blue-grey with thin dark joints, a subtle inlaid diamond pattern, slight wear. … top-down view … |
| `assets/gfx/biomes/forest/wall_2.png` | … Dense impassable forest thicket: thick bushes and leafy shrubs with dark green and moss green leaves, a few twisted brown branches and one thin tree trunk. Leaves in 3 shades of muted green, highlight from top left. … no sky, no flowers … |
| `assets/gfx/biomes/forest/floor.png` | … ground texture … Forest floor seen from directly above: short dark grass in muted greens with patches of brown dirt, a few fallen leaves and small pebbles. 3 shades of green, 2 shades of brown. … top-down view … |

## Audio

Alle Dateien mit `tools/assets/audio_build.py` verarbeitet (Stille am Anfang entfernt,
Pegel normalisiert, ggf. gekürzt/gefiltert, nach Ogg Vorbis konvertiert). Zuordnung
Datei ↔ Quelle: siehe `SFX`/`AMBIENT`/`MUSIC` in `tools/assets/audio_build.py`.

| Datei | Autor | Quelle | Lizenz | Änderungen |
|---|---|---|---|---|
| `assets/sfx/{step_*,stairs,door_open,door_close,lever,chest_open,pickup_gold}.ogg` | Kenney | https://opengameart.org/content/50-rpg-sound-effects | CC0 | Schritte gefiltert (Wald: Tiefpass, Gewölbe: Echo) |
| `assets/sfx/{ui_*,spell_fail,quest_update}.ogg` | Kenney | https://opengameart.org/content/interface-sounds | CC0 | Pegel |
| `assets/sfx/{pickup_item,potion,swing,miss,spell_arcane}.ogg` | artisticdude | https://opengameart.org/content/rpg-sound-pack | CC0 | Pegel |
| `assets/sfx/{bump,door_locked,secret,hit,hit_crit,monster_die,spell_fire}.ogg` | rubberduck | https://opengameart.org/content/80-cc0-rpg-sfx | CC0 | gekürzt, Filter |
| `assets/sfx/{fall,grate,trap,block}.ogg` | rubberduck | https://opengameart.org/content/100-cc0-metal-and-wood-sfx | CC0 | gekürzt |
| `assets/sfx/{monster_hurt,party_hurt,party_die}.ogg` | rubberduck | https://opengameart.org/content/80-cc0-creature-sfx | CC0 | `party_die` verlangsamt |
| `assets/sfx/{spell_ice,spell_lightning,spell_holy,spell_nature,spell_heal,spell_buff}.ogg` | JaggedStone | https://opengameart.org/content/magic-spell-sfx | CC0 | Hoch-/Tiefpass |
| `assets/sfx/{victory,defeat,level_up}.ogg` | wobbleboxx | https://opengameart.org/content/level-up-power-up-coin-get-13-sounds | CC0 | gekürzt, ausgeblendet |
| `assets/sfx/ambient/forest.ogg` | TinyWorlds | https://opengameart.org/content/forest-ambience | CC0 | mono |
| `assets/sfx/ambient/cellar.ogg` | qubodup | https://opengameart.org/content/dripping-water-loop | CC0 | mono |
| `assets/sfx/ambient/vault.ogg` | JaggedStone | https://opengameart.org/content/loopable-dungeon-ambience | CC0 | mono |
| `assets/music/forest.ogg` („Dark Forest Theme“) | cynicmusic | https://opengameart.org/content/dark-forest-theme | CC0 | – |
| `assets/music/cellar.ogg` („Spooky Dungeon“) | You're Perfect Studio (Memoraphile) | https://opengameart.org/content/spooky-dungeon | CC0 (gewählt aus CC0/CC-BY/OGA-BY) | – |
| `assets/music/vault.ogg` („Dungeon Ambience“) | yd | https://opengameart.org/content/dungeon-ambience | CC0 | – |
| `assets/music/combat.ogg` („Battle Theme A“) | cynicmusic | https://opengameart.org/content/battle-theme-a | CC0 | – |
| `assets/music/boss.ogg` („Epic Boss Battle“) | Juhani Junkala (SubspaceAudio) | https://opengameart.org/content/boss-battle-music | CC0 | – |
| `assets/music/title.ogg` („Mysterious Ambience“, song21) | cynicmusic | https://opengameart.org/content/mysterious-ambience-song21 | CC0 (gewählt aus Mehrfachlizenz) | – |
| `assets/music/town.ogg` („Town Theme RPG“) | cynicmusic | https://opengameart.org/content/town-theme-rpg | CC0 | – |

## Schriften

| Datei | Autor | Quelle | Lizenz | Änderungen |
|---|---|---|---|---|
| `assets/fonts/Pixelzone.ttf` | GGBotNet | https://opengameart.org/content/ggbotnet-fonts-cc0-all-in-1 | CC0 (`assets/third_party/ggbotnet_fonts/LICENSE.txt`) | – |
| `assets/fonts/PublicPixel.ttf` | GGBotNet | https://opengameart.org/content/public-pixel-font | CC0 | – |
