# Credits & Lizenzen

Nur **CC0** oder **CC-BY** (3.0/4.0), dazu die Schrift Alegreya (OFL 1.1). Jede verwendete Datei hier eintragen:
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
| `assets/gfx/placeholder/*` | Projekt (generiert) | `tools/gen_placeholders.py`, `tools/gen_water_placeholder.py` | CC0 | Platzhalter (nur noch von Testkarten genutzt) |
| übrige Dateien unter `assets/gfx/` (Waldwand, Regen, Schnee, Laub, Staub, Buchseite `ui/book_page.png`, Eisenstab und Lineal `icons/items/iron_{rod,ruler}.png`) | Projekt (prozedural) | `tools/assets/selfmade.py` | CC0 | – |
| `assets/palettes/paper.hex` | Projekt | – | CC0 | Farben der Buchseite |
| `icon.svg` | Projekt | – | CC0 | – |

### KI-generierte Grafik (ElevenLabs)

**Ausnahme von der CC0/CC-BY-Regel, vom Projektinhaber beauftragt** (wie die Gegnerlaute).
Erzeugt über den ElevenLabs-Connector (Creator-Plan des Projektinhabers), Modell
**GPT Image 2.5 Sunburst** (`gpt-image-2.5-sunburst`, 1024×1024, Qualität „medium“), am
**2026-12-21**, eine Variante je Fläche. Lizenz: Nutzungsbedingungen von ElevenLabs
(https://elevenlabs.io/terms-of-use), keine CC-Lizenz. Verarbeitung mit
`tools/assets/pipeline.py` (Rezepte `EL`/`EL_TUNE` in `tools/assets/recipes.py`):
Box-Filter 1024→64, ggf. Median 3 und Farbton/Sättigung, Nähte an beiden Achsen
angeglichen, Helligkeit angehoben, auf Resurrect 64 reduziert. Master liegen
nicht im Repo. Alle Prompts beginnen mit: *„Chunky low-resolution pixel art … texture for a
1990s first-person dungeon crawler, drawn on a 32x32 pixel grid and upscaled with big hard
square pixels.“* und enden mit *„Seamless tileable left-right and top-bottom, … even
lighting, no vignette, no text, fills the whole frame.“*

| Datei | Prompt (Kern) |
|---|---|
| `assets/gfx/biomes/forest/wall_2.png` | … Dense impassable forest thicket: thick bushes and leafy shrubs with dark green and moss green leaves, a few twisted brown branches and one thin tree trunk. Leaves in 3 shades of muted green, highlight from top left. … no sky, no flowers … |
| `assets/gfx/biomes/forest/floor.png` | … ground texture … Forest floor seen from directly above: short dark grass in muted greens with patches of brown dirt, a few fallen leaves and small pebbles. 3 shades of green, 2 shades of brown. … top-down view … |

### KI-generierte Grafik: Wald im W7-Stil (ElevenLabs)

Gleiche Ausnahme und Lizenz wie oben (ElevenLabs-Nutzungsbedingungen, vom Projektinhaber
beauftragt). Modell **GPT Image 2.5 Sunburst** (`gpt-image-2.5-sunburst`, Qualität „medium“,
Sprites mit transparentem Hintergrund), **2026-12-21**, eine Variante je Datei.
Verarbeitung: `tools/assets/pipeline.py` (`ai_sprite`: Alpha hart, premultiplizierter
Box-Filter, Anker unten mittig; Böden: Box-Filter, Nähte angeglichen; Panorama: Ausschnitt,
Naht links/rechts), Palette Resurrect 64, Rezepte `W7` in `tools/assets/recipes.py`.
Alle Prompts beginnen mit *„Early 1990s VGA painted pixel art, 256-color, semi-realistic
hand-painted look of classic first-person fantasy RPGs.“*; Sprites enden mit *„Isolated on a
fully transparent background, no ground, no shadow, no text.“*, Böden mit *„Seamless tileable
left-right and top-bottom, even flat lighting, no vignette, no text, fills the whole frame.“*

| Datei (`assets/gfx/biomes/forest/w7/`) | Prompt (Kern) |
|---|---|
| `tree_1.png` | large old oak tree, thick gnarled trunk, visible roots, dense leafy crown |
| `tree_2.png` | tall dark spruce fir tree, dense layered drooping branches |
| `tree_3.png` | slender old birch tree, white and black speckled trunk, airy yellow-green crown |
| `tree_4.png` | dead gnarled leafless tree, hollow twisted trunk, crooked bare branches, hanging moss |
| `tree_5.png` | massive ancient beech tree, mossy grey trunk with ivy, broad rounded crown |
| `tree_6.png` | cluster of two tall pine trees, straight reddish-brown trunks |
| `tree_7.png` | dense impassable thicket: young oak rising out of bushes, brambles and ferns |
| `tree_8.png` | crooked old willow-like tree, twisted split trunk, drooping leafy curtains |
| `ground_1.png` | forest floor from above: mossy grass, fallen brown leaves, twigs, pebbles |
| `ground_2.png` | forest floor from above: thick layer of fallen autumn leaves with moss |
| `ground_3.png` | forest floor from above: packed earth trail with grass tufts and clover |
| `ground_4.png` | dark conifer floor from above: pine needles, cones, moss, small ferns |
| `backdrop.png` | panoramic backdrop: distant tree line silhouette, misty haze, overcast evening sky (Ausschnitt) |
| `deco_bush.png` | round leafy green bush with small dark berries |
| `deco_fern.png` | lush clump of large forest ferns |
| `deco_mushrooms.png` | cluster of forest mushrooms, red caps with white spots, brown toadstools |
| `deco_log.png` | fallen mossy log with branch stubs and fungus |
| `deco_rock.png` | large grey boulder partly covered in moss, small ferns at its foot |
| `deco_grass.png` | wide tuft of tall wild grass and reeds with small white wildflowers |

`assets/gfx/biomes/forest/w7/far_silhouette.png` (Fernsicht): keine neue Generierung, Umrisse der
Bäume oben, zusammengesetzt mit `tools/assets/far_forest.py`.

### KI-generierte Grafik: Boden-Clutter (ElevenLabs)

Gleiche Ausnahme und Lizenz wie oben. Modell **GPT Image 2.5 Sunburst**
(`gpt-image-2.5-sunburst`, 3:1, 1440×480, transparenter Hintergrund, Qualität „medium“),
**2026-12-21**. Je Motiv **ein** Bild mit drei freistehenden Varianten nebeneinander;
`tools/assets/pipeline.py` (`split_parts` + `ai_sprite`) schneidet sie an den Alpha-Lücken
auseinander, skaliert alle drei mit gleichem Maßstab auf 64×64 (Anker unten mittig, Alpha
hart, Resurrect 64). Prompt-Rahmen: *„Early 1990s VGA painted pixel art, 256-color,
semi-realistic hand-painted look of classic first-person fantasy RPGs[, dark cellar mood |
ancient crypt mood]. Three separate small ground clutter objects in a row with wide empty space
between them, not touching, not overlapping: left …, middle …, right …. Each a different size
and shape, viewed from the side at a slight top-down angle, light from the upper left, crisp
pixel edges. Isolated on a fully transparent background, no ground plane, no shadow, no text.“*

| Dateien (`assets/gfx/biomes/…`) | links · Mitte · rechts |
|---|---|
| `forest/clutter/stones_{1..3}.png` | cluster of three grey pebbles · larger flat mossy stone · pile of small rounded rocks with moss |
| `forest/clutter/mushrooms_{1..3}.png` | two small brown mushrooms · cluster of tall pale ochre toadstools · small red-capped mushroom with white spots |
| `forest/clutter/leaves_{1..3}.png` | flat scatter of brown fallen leaves · heap of dry autumn leaves · pile of dark wet leaves with a twig |
| `forest/clutter/twigs_{1..3}.png` | fallen forked branch · bundle of crossed dry twigs · broken mossy stick with leaves |
| `forest/clutter/tufts_{1..3}.png` | tuft of short green grass · young fern with three fronds · clump of clover and weeds with yellow flowers |
| `forest/clutter/roots_{1..3}.png` | gnarled root arching out of the ground · small rotten mossy stump · two thin twisted roots crossing |
| `forest/clutter/moss_{1..3}.png` | low cushion of bright green moss · flat moss patch with sprouts · mossy mound with a pebble |
| `cellar/clutter/rubble_{1..3}.png` | broken red-brown brick pieces · heap of brick rubble and mortar dust · single cracked brick |
| `cellar/clutter/bones_{1..3}.png` | single old long bone · small rat skeleton · scattered gnawed bones |
| `cellar/clutter/shards_{1..3}.png` | shards of a broken clay jug · broken green glass bottle · cracked clay bowl on its side |
| `cellar/clutter/puddles_{1..3}.png` | small round dark water puddle · larger irregular shallow puddle · tiny puddle with splash ring |
| `cellar/clutter/straw_{1..3}.png` | scatter of loose straw · heap of old straw with a broken plank · splintered wood scraps and a rusty nail |
| `cellar/clutter/containers_{1..3}.png` | small wooden keg with iron bands · small battered wooden crate · small barrel lying on its side |
| `vault/clutter/bonepiles_{1..3}.png` | human skull with jawbone · heap of old bones and ribs · scatter of finger bones and a broken femur |
| `vault/clutter/urns_{1..3}.png` | shards of a broken stone urn with ash · small intact funeral urn · toppled cracked urn spilling ash |
| `vault/clutter/dust_{1..3}.png` | scatter of grey pebbles and grit · low pile of stone dust and masonry · fallen carved stone fragment with a rune |
| `vault/clutter/candles_{1..3}.png` | short melted candle stub with flame · three burnt-down candles in wax · toppled unlit candle |
| `vault/clutter/crystals_{1..3}.png` | tiny glowing turquoise crystal splinters · cluster of violet crystal shards · broken crystal point on its side |

### KI-generierte Grafik: Himmel (ElevenLabs, #76)

Gleiche Ausnahme und Lizenz wie oben. Modell **GPT Image 2.5 Sunburst**
(`gpt-image-2.5-sunburst`, 3:1, 1440×480, transparenter Hintergrund, Qualität „medium“),
**2026-12-21**, Prompt-Rahmen wie oben (*„Early 1990s VGA painted pixel art …“*).

| Datei | Inhalt / Verarbeitung |
|---|---|
| `assets/gfx/biomes/forest/w7/backdrop_treeline.png` | ferne Nadelwald-Baumlinie, Himmel transparent; `pipeline.py` `panorama`: 3× wiederholt, Box-Filter auf 800 px, Ränder angeglichen, aufgehellt, Resurrect 64 |
| `assets/gfx/sky/clouds.png` | lose Wolken; `pipeline.py` `cloud_band`: Wolken einzeln herausgelöst, Maßstab 0,3, mit Lücken aufgereiht (nahtlos), Resurrect 64 |

### KI-generierte Grafik: Wetter (ElevenLabs, #77)

Gleiche Ausnahme und Lizenz wie oben. Modell **GPT Image 2.5 Sunburst**, **2026-12-21**,
Prompt-Rahmen wie oben (Draufsicht, *„seen straight from above“*).

| Datei | Format / Verarbeitung |
|---|---|
| `assets/gfx/weather/puddles.png` | 1:1 transparent; `pipeline.py` `alpha_tile` (ganzes Bild premultipliziert auf 128×128, Alpha hart, Rand frei = nahtlos), aufgehellt, Resurrect 64 |
| `assets/gfx/weather/snow_cover.png` | 1:1 deckend; Box-Filter 128×128, Nahtangleich, Resurrect 64 |
| `assets/gfx/weather/snow_patch_{1,2,3}.png` | ein 3:1-Bild mit drei Schneeflecken, per `ai_sprite` zerlegt (64×64, gleicher Maßstab) |

Die Wetter-Partikel (`assets/gfx/weather/rain_*`, `snow_*`, `leaf_*`, `dust_1`) sind
selbst gepixelt (`tools/assets/selfmade.py`, CC0, Projekt). HUD-Icons: siehe Effekte.

### KI-generierte Grafik: Wasser (ElevenLabs, #81)

Gleiche Ausnahme und Lizenz wie oben. Modell **GPT Image 2.5 Sunburst**, **2026-12-21**,
Prompt-Rahmen wie oben; Texturen und Ufer in Draufsicht, Clutter von der Seite.

| Datei | Inhalt / Verarbeitung |
|---|---|
| `assets/gfx/water/water_{1,2}.png` | tiefes Seewasser, 1:1; Box-Filter 128×128, Nahtangleich, aufgehellt, Resurrect 64 |
| `assets/gfx/water/shallow.png` | Flachwasser über Kies, 1:1; wie oben, ohne Aufhellen |
| `assets/gfx/water/shore_n.png`, `shore_corner.png` | Uferstreifen (Schaum, Schlamm, Sand, Gras), 3:1; `shore_strip`, Ecke daraus berechnet (`shore_corner`) |
| `assets/gfx/biomes/forest/clutter/{reeds,water_stones}_{1,2,3}.png` | je ein 3:1-Bild mit drei Varianten, per `ai_sprite` zerlegt |
| `assets/gfx/icons/items/boat.png` | Ruderboot, 3:1 mit drei Ansichten, verwendet die linke |

### Umfärbungen: Icons der Gruft (Paket A)

Bearbeitung der KI-Icons (gleiche Ausnahme und Lizenz), keine neue Generierung: `crypt_mace.png`
aus dem Motiv `mace`, `crypt_ring.png` aus `ring_vigor` (Grünspan), `crypt_key.png` aus `rusty_key`
(Bronze). Rezepte mit `ramp` in `tools/assets/recipes.py`.

### KI-generierte Grafik: UI-Skin (ElevenLabs, #80)

Gleiche Ausnahme und Lizenz wie oben. Modell **GPT Image 2.5 Sunburst**, **2026-12-21**,
Prompt-Rahmen *„Pixel art interface art of classic first-person fantasy RPGs of the early
1990s …“*. `pipeline.py` `nine_slice`: exakte Größe, Verzierung nur in den Ecken, Kanten und
Fläche auf den Median gesetzt, Resurrect 64 ohne Rot-, Orange- und Olivtöne (Bronze).

| Datei (`assets/gfx/ui/`) | Quelle |
|---|---|
| `panel.png`, `window.png`, `dialog_box.png` | ein 3:1-Bild (Stein, Stein mit Bronze-Ecken, Holz mit Bronze-Ecken) |
| `slot_frame.png`, `portrait_frame.png`, `combat_panel.png` | ein 3:1-Bild (Vertiefung, Bronzerahmen, Eisen mit Nieten); `combat_panel_active.png` ist das Kampf-Panel golden umgefärbt |
| `title_bar.png`, `line_edit.png` | ein 3:1-Bild (drittes Element nicht verwendet) |
| `button_{normal,hover,pressed}.png` | ein 3:1-Bild; `button_disabled.png` ist der entsättigte gedrückte Zustand |
| `view_frame.png` | 1:1, Steinrahmen mit Bronze-Ecken |
| `frame_pillar.png`, `frame_ground.png` | ein 1:1-Bild, links Säule, rechts Steinfläche (*„… one single weathered stone column … a flat dark stone slab surface … gloomy cold dark purple-grey stone, very dark and low contrast …“*); auf drei bzw. zwei Palettentöne reduziert (`stone_ramp`) |
| `title_bg.png` | 16:9, Waldpfad mit Kerkertor in der Dämmerung, 640×360, aufgehellt |

### KI-generierte Grafik: Bücherregal im Spielrahmen (ElevenLabs)

Gleiche Ausnahme und Lizenz wie oben, vom Projektinhaber beauftragt. Modell **GPT Image 2.5
Sunburst**, **2026-12-24**, zwei Bilder. Rezepte in `tools/assets/recipes.py`.

| Datei | Prompt (Kern) |
|---|---|
| `assets/gfx/ui/book_niche.png` | 3:2: *„Painted pixel art interface panel for an original grim dark-fantasy first-person party RPG … A shallow niche carved into cold dark purple-grey stone … exactly three big thick old leather books …“* (rot mit Schließe, grün mit Kompassrose und Kartenblatt, blau mit Silberstern, angelehnt); *„… No text, no letters … original design.“* |
| `assets/gfx/icons/ui/camp.png`, `assets/gfx/icons/ui/home.png` | aus einem 2×2-Bogen mit vier Gegenständen (*„Genuine low-resolution pixel art interface objects …“*): Lagerfeuer vor dem Zelt, Haus; Karte und Buch des Bogens sind nicht verwendet |

### KI-generierte Grafik: Monster (ElevenLabs, #80)

Gleiche Ausnahme und Lizenz wie oben. Modell **GPT Image 2.5 Sunburst**, 1:1, transparent,
**2026-12-21**, fünf Bögen (einer mit 3×3, vier mit 2×2 Figuren). Prompt-Rahmen: *„… hand-painted
VGA fantasy art: airbrushed, semi-realistic, serious horror mood … NOT cartoon, NOT comic:
absolutely no black outlines … Form is modeled only by light and shadow … down to pure black …
One cold light from above left, a faint dull red rim light from below right … unsettling and
wrong in details … original creature designs, not from any film or existing game.“* Ohne
Referenzbilder. `pipeline.py` `painted_cell`: weich auf 48 bis 160 px verkleinert, je nach
Körpergröße, dann eigene Palette `assets/palettes/monster-dark.hex` (128 Farben, aus den Bildern
gewonnen, `tools/assets/dark_palette.py`).

Alle Dateien in `assets/gfx/monsters/`; Zuordnung zu den Bögen in `tools/assets/recipes.py`
(`MONSTER_SHEETS`, `MONSTER_SAME`). Eine erste, comichaftere Serie (sechs Bögen) wurde ersetzt.

### KI-generierte Grafik: Kampfposen der Monster (ElevenLabs, #80)

Gleiche Ausnahme und Lizenz wie oben. Modell **GPT Image 2.5 Sunburst** (Bildbearbeitung), 1:1,
transparent, **2026-12-22**, sieben Bögen. Vorlage war jeweils der eigene Monster-Bogen oben, damit die
Figur dieselbe bleibt. Prompt-Rahmen: *„Animation frames for the … creatures of the reference image.
Every creature stays exactly identical … same light from above left with dull red rim light on the
right, same painted low-resolution style … Only the pose changes … in a second idle pose, … ; the
same … attacking, …“*. `pipeline.py` `pose_cell`: Maßstab, Farbe und Standpunkt an das Grundbild
angeglichen, Palette `monster-dark.hex`.

Dateien: `assets/gfx/monsters/*/*_idle.png` und `*_attack.png`; Zuordnung in
`tools/assets/recipes.py` (`POSE_SHEETS`).

### KI-generierte Grafik: Innenräume Keller und Gewölbe (ElevenLabs, #80)

Gleiche Ausnahme und Lizenz wie oben. Modell **GPT Image 2.5 Sunburst**, 1:1, **2026-12-22**, ein
Bogen mit Flächen (deckend) und zwei mit Bauteilen (transparent), ohne Referenzbilder. Prompt-Rahmen:
*„… for a very dark early 1990s first-person dungeon crawler, hand-painted VGA fantasy art:
airbrushed, semi-realistic, serious gloomy mood, slightly grainy low-resolution pixel texture …
orthographic, no perspective … muted dirty colors, deep blacks, no black outlines … no letters“*.
`pipeline.py` `interior`: Nähte geschlossen, Helligkeit gesetzt, Bauteile auf die Fläche gesetzt,
128×128, eigene Palette `assets/palettes/interior-dark.hex` (128 Farben, aus den Bildern gewonnen).

| Datei | Motiv (Kern) |
|---|---|
| `assets/gfx/biomes/cellar/{wall,wall_2,floor,ceiling}.png` | rough grey-brown field stones · same with mold, iron ring and slime · worn uneven dark flagstones · blackened oak planks with a thick beam, cobwebs |
| `assets/gfx/biomes/vault/{wall,wall_2,floor,ceiling}.png` | precise cold blue-black ashlar with fine cracks · one block with a dim angular rune · polished slabs · dark stone slabs |
| `assets/gfx/biomes/cellar/{door,door_open,grate,stairs_down,stairs_up,pit}.png` | round-arched stone frame with oak door · same, empty · rusted iron lattice · stairwell opening · oak ceiling hatch with ladder · collapsed hole |
| `assets/gfx/biomes/vault/{door,door_open,grate,stairs_down,stairs_up,pit}.png` | pointed-arch frame with closed metal double door · same, empty · bronze lattice · carved stairwell · ceiling shaft with bronze ladder · broken slabs |
| `assets/gfx/biomes/{cellar,vault}/{arch,pillar}.png` | keine neue Generierung: Bogen aus dem leeren Türrahmen (`wide_arch`), Säule aus dem Mauerwerk (`pillar`) |
| `assets/gfx/deco/vault/niche.png` | burial niche filled with stacked skulls and bones |

### KI-generierte Grafik: Erster Turm (ElevenLabs)

Gleiche Ausnahme und Lizenz wie oben. Modell **GPT Image 2.5 Sunburst**, **2026-12-23**, drei
Bilder: Dom 2:3 transparent, Einzelteile 1:1 transparent (2×2), Flächen 1:1 deckend (2×2).
Prompt-Rahmen wie bei den Monstern, dazu *„No eyes, no faces, no symbols … original design“*.
Palette `assets/palettes/tower-dark.hex`, aus diesen Bildern berechnet.

| Datei | Motiv |
|---|---|
| `assets/gfx/deco/forest/tower.png` | Kölner Dom, Westfassade, eigene gemalte Deutung des realen Bauwerks ohne Bildvorlage: the west front of Cologne Cathedral … two enormous identical Gothic towers … soot-blackened sandstone … all windows completely black and dead … one very large pointed-arch portal closed by one flat plate of black iron, no handle … one thin perfectly straight vertical slot … not a copy of any photograph |
| `assets/gfx/deco/forest/tower_open.png` | derselbe Dom; Durchgang aus dem Bogen der Einzelteile, Torflügel und Stab in der Fuge zusammengesetzt (`tools/assets/tower.py`) |
| `assets/gfx/deco/vault/{pin_table,slit_window,wall_marks}.png` | massive low round table with five iron pins, one driven completely into the stone · arrow slit, night sky, sill worn hollow · slab with horizontal scratched lines at equal distances |
| `assets/gfx/biomes/tower/{wall,wall_2,floor,ceiling}.png` | enormous smooth fitted stone blocks · same with crack and iron clamp · worn slabs in curved segments · black-brown timber beams |
| `assets/gfx/biomes/tower/{arch,pillar,stairs_up}.png` | keine neue Generierung: Spitzbogen und Luke aus den Bögen von Gewölbe und Keller, Säule aus dem Mauerwerk |

### KI-generierte Grafik: Spielstart (ElevenLabs)

Gleiche Ausnahme und Lizenz wie oben. Modell **GPT Image 2.5 Sunburst**, 3:2, transparent,
**2026-12-23**, ein Bogen mit 3×2 Motiven, Prompt-Rahmen wie bei den Monstern, Palette `deco-dark`.

| Datei | Motiv |
|---|---|
| `assets/gfx/deco/inn/{bed,table,guestbook}.png` | narrow oak bed, clean linen, blanket folded open · oak table with spread cloth and a small folded note, der leere Abdruck ist nachbearbeitet (`dent`) · standing desk with large open book, few illegible lines, scraped-off patches |
| `assets/gfx/deco/inn/{window,chalk}.png` | small window covered by wool blankets, daylight only along the edges · five separate chalk strokes of different lengths |
| `assets/gfx/deco/forest/threshold.png` | single worn stone doorstep, center polished by many feet, tufts of grass |

### KI-generierte Grafik: NPC-Figuren und Deko (ElevenLabs, #80)

Gleiche Ausnahme und Lizenz wie oben. Modell **GPT Image 2.5 Sunburst**, 1:1, transparent,
**2026-12-21**, vier Bögen mit je 3×3 Motiven, Prompt-Rahmen wie bei den Monstern (*„hand-painted
VGA fantasy art: airbrushed, semi-realistic, serious gloomy mood … absolutely no black outlines …
all seen straight from the front … original designs, not from any film or existing game“*), ohne
Referenzbilder. `pipeline.py` `painted_cell`: weich auf 96×96 verkleinert, eigene Palette
`assets/palettes/deco-dark.hex` (128 Farben, aus den Bildern gewonnen).

Alle Dateien in `assets/gfx/npc/` und `assets/gfx/deco/`; Zuordnung in `tools/assets/recipes.py`
(`SCENE_SHEETS`). `npc/velmor.png` stammt aus einem Monster-Bogen, `lever_down.png` ist
`lever_up.png` gespiegelt.

### KI-generierte Grafik: Steine, Inschriften, Zettel, Kahn (ElevenLabs)

Gleiche Ausnahme und Lizenz wie oben. Modell **GPT Image 2.5 Sunburst**, 1:1, transparent,
**2026-12-22**, ein Bogen mit 3×3 Motiven, Prompt-Rahmen wie bei NPC-Figuren und Deko (*„… All
inscriptions are only illegible weathered scratches and worn notches, no real letters …“*), ohne
Referenzbilder, Palette `deco-dark.hex`.

Dateien: `assets/gfx/deco/forest/{border_stone,flood_stone,well_slab,barge}.png`,
`assets/gfx/deco/common/{inscription,note,notebook}.png`, `assets/gfx/deco/vault/{tablet,memorial}.png`.

`assets/gfx/biomes/forest/{door,door_open,grate,stairs_down,pit}.png`: keine neue Generierung,
Bauteile aus dem Keller-Bogen (siehe Innenräume), Treppe und Grube auf dem Waldboden.

### KI-generierte Grafik: Effekte, Zeit- und Wettersymbole (ElevenLabs)

Gleiche Ausnahme und Lizenz wie oben. Modell **GPT Image 2.5 Sunburst**, 1:1, transparent,
**2026-12-22**, vier Bögen mit 4×4 Feldern, je Zeile ein Effekt in vier Bildern. Prompt-Rahmen:
*„Spell effect animation sheet for a very dark early 1990s first-person dungeon crawler, hand-painted
VGA pixel art … frame 1 starts small, frame 2 grows, frame 3 is the violent peak filling the cell,
frame 4 breaks apart and dies. Bodies fully opaque with ragged hard edges … no soft transparent
glow …“*, ohne Referenzbilder. `pipeline.py` `effect_strip`, Palette `vfx-dark.hex` (128 Farben, aus
den Bildern gewonnen); Symbole mit `dark_icon`, Palette `ui-dark.hex`.

Dateien: alle in `assets/gfx/vfx/`, dazu `assets/gfx/icons/ui/{time,weather}_*.png`. Zuordnung:
`VFX_SHEETS` in `tools/assets/recipes.py`.

### KI-generierte Grafik: Icons (ElevenLabs, #80)

Gleiche Ausnahme und Lizenz wie oben. Modell **GPT Image 2.5 Sunburst**, 1:1, transparent,
**2026-12-21**, sechs Bögen mit je 4×4 Icons. Prompt-Rahmen: *„Genuine low-resolution pixel
art icon sheet for an early 1990s DOS dungeon crawler inventory. Exactly 16 separate icons in
a strict 4 by 4 grid … Each icon is only 24 by 24 pixels, enlarged with nearest neighbor …
Only 5 to 8 flat colors per icon, no gradients … one bold thick simple readable silhouette,
black outline, light from the upper left … Gritty, worn, grim dark-fantasy mood … no text, no
letters, original designs.“* Seit Paket E (**2026-12-22**) düster bearbeitet, ohne neue
Generierung: `pipeline.py` `dark_icon` dunkelt ab, dämpft die Farben und beleuchtet von oben links,
24×24 bzw. 16×16, Palette `assets/palettes/ui-dark.hex` (128 Farben, aus den Bildern gewonnen).

Alle Dateien in `assets/gfx/icons/{items,spells,schools,status}/` (außer `items/boat.png`, siehe
Wasser) und `assets/gfx/icons/ui/` (`time_*`, `weather_*`: siehe Effekte). Welches Motiv aus
welchem Bogen stammt, steht in `tools/assets/recipes.py` (`ICON_SHEETS`, `ICON_SAME`).

### KI-generierte Grafik: Stadt Hagenbrück (ElevenLabs)

Gleiche Ausnahme und Lizenz wie oben. Modell **GPT Image 2.5 Sunburst** (1:1, 1K, Qualität „medium“),
**2026-12-24**, vier Bilder. `tools/assets/pipeline.py` schneidet sie zu, Palette `town-dark`.

| Bild | Prompt (Kern) | Dateien |
|---|---|---|
| Flächen, 3×3 | surface texture sheet for a very dark early 1990s first-person dungeon crawler, hand-painted VGA fantasy art: half-timbered walls, upper storeys, roof, town wall, cobbles | `biomes/town/`: `wall`, `wall_2`, `wall_3`, `upper`, `upper_2`, `roof`, `stone`, `floor`, `floor_2` |
| Teile, 3×3, transparent | object sheet, same style: town gate shut and open, house door, well, cart, market stall, jug sign, peat, trough | `biomes/town/`: `door`, `door_open`; `deco/town/`: `house_door`, `well`, `cart`, `stall`, `jug_sign`, `peat`, `trough` |
| Figuren, 2×2, transparent | character figure sheet, same style: gate guard, gate warden, carter, peat cutter | `npc/`: `gate_guard`, `gate_warden`, `carter`, `peat_cutter` |
| Porträts, 2×2 | genuine low-resolution pixel art portraits of the same four people | `portraits/`: `npc_gate_guard`, `npc_gate_warden`, `npc_carter`, `npc_peat_cutter` |

Ohne neue Generierung: `biomes/town/gate_view.png` (`tools/assets/town.py`, aus den Flächen oben
zusammengesetzt) und die Fernsichten `biomes/town/skyline.png`, `biomes/pass/skyline.png`,
`biomes/moor/skyline.png` (`tools/assets/horizon.py`, selbst gezeichnet; der Dom in der Stadt ist der
Umriss von `deco/forest/tower.png`, der Waldrand die Kronenlinie von `biomes/forest/w7/far_silhouette.png`,
Lizenz jeweils wie dort).

### KI-generierte Grafik: Südbrücke und Stadtleute (ElevenLabs)

Gleiche Ausnahme und Lizenz wie oben. Modell **GPT Image 2.5 Sunburst** (1:1, 1K, Qualität „medium“),
**2026-12-24**, zwei Bilder. Paletten `deco-dark` (Figuren), `ui-dark` (Porträts), `town-dark` (Bauteile).

| Bild | Prompt (Kern) | Dateien |
|---|---|---|
| Figuren und Teile, 3×3, transparent | figure and object sheet for a very dark early 1990s first-person dungeon crawler, hand-painted VGA fantasy art: bridge master, turnip merchant, widow, child, ruined bridge pier, hoist, boots, stones, parapet | `npc/`: `bridge_master`, `turnip_merchant`, `widow`, `child`; `deco/bridge/`: `pier`, `hoist`, `boots`, `stones`; `biomes/bridge/parapet` |
| Porträts, 2×2 | genuine low-resolution pixel art portraits of the same four people | `portraits/`: `npc_bridge_master`, `npc_turnip_merchant`, `npc_widow`, `npc_child` |

Ohne neue Generierung: `biomes/bridge/water_1`, `water_2` (`tools/assets/wilds.py`, aus dem Seewasser wie beim
Moor), `biomes/bridge/foam` (selbst gezeichnet, CC0) und `biomes/bridge/skyline.png` (`tools/assets/horizon.py`,
selbst gezeichnet, CC0).

### KI-generierte Grafik: Nordpass und Moor (ElevenLabs)

Gleiche Ausnahme und Lizenz wie oben. Modell **GPT Image 2.5 Sunburst** (1:1, 1K, Qualität „medium“),
**2026-12-24**, zwei Bilder und eine Bearbeitung. Palette `wilds-dark`, Gegner `monster-dark`.

| Bild | Prompt (Kern) | Dateien |
|---|---|---|
| Gegner und Teile, 2×2, transparent | creature sheet for a very dark early 1990s first-person dungeon crawler, hand-painted VGA fantasy art: mountain troll, bog choker, rockslide, dead swamp tree | `monsters/pass/mountain_troll`, `monsters/moor/bog_choker`, `deco/pass/rockslide`, `biomes/moor/`: `tree_1`, `tree_2`, `tree_3` |
| Flächen, 2×2 | surface texture sheet, same style: cliff face, cliff with trickle of water, pass gravel, moor ground | `biomes/pass/`: `wall`, `wall_2`, `floor`; `biomes/moor/floor` |
| Kampfposen, 2×2, Bearbeitung des ersten Bilds | animation frames for the two creatures, only the pose changes | `mountain_troll_idle`, `_attack`, `bog_choker_idle`, `_attack` |

Ohne neue Generierung (`tools/assets/wilds.py`): die Untergründe `biomes/ground/`: `earth`, `mud`,
`grass`, `rock`, `rubble` (aus den Flächen oben umgefärbt); `biomes/moor/water_1`, `water_2` (aus dem Seewasser
`assets/gfx/water/`) und `biomes/moor/planks` (aus dem Holz des Stadttors).

### KI-generierte Grafik: Porträts (ElevenLabs, #80)

Gleiche Ausnahme und Lizenz wie oben. Modell **GPT Image 2.5 Sunburst**, 1:1, **2026-12-21**,
je Bild vier Köpfe als 2×2. Prompt-Rahmen: *„Genuine low-resolution pixel art, early 1990s
DOS dungeon crawler character portraits. Each portrait is only 32 by 32 pixels, enlarged with
nearest neighbor … Only 12 to 16 flat colors per portrait, no gradients, no smooth shading,
no realism … stiff head and shoulders, face straight to the viewer … harsh light from the
left with the right half of the face in deep shadow, solid flat very dark background … crude,
characterful, a bit grotesque, dry humor … Original designs, not from any film or existing
game, … no noble or heroic look, no text, no frame.“* Seit Paket E
(**2026-12-22**) düster bearbeitet, ohne neue Generierung: `pipeline.py` `dark_portrait`, 64×64,
fast schwarzer Grund, Palette `assets/palettes/ui-dark.hex`.

| Bild | Dateien (`assets/gfx/portraits/`), oben links, oben rechts, unten links, unten rechts |
|---|---|
| Krieger | `warrior_2` (Mensch), `warrior_1` (Zwerg), `warrior_3` (Elf), `warrior_4` (Halbling) |
| Schurke | `rogue_1` (Halbling), `rogue_2` (Mensch), `rogue_3` (Elfe), `rogue_4` (Zwergin) |
| Kleriker | `cleric_1` (Mensch), `cleric_2` (Zwergin), `cleric_3` (Elf), `cleric_4` (Halblingfrau) |
| Magier | `mage_1` (Elfe), `mage_2` (Mensch), `mage_3` (Zwerg), `mage_4` (Halbling) |
| NPC 1 | `npc_innkeeper` (auch `cellar_innkeeper`), `npc_merchant`, `npc_guard`, `npc_mayor` |
| NPC 2 | `npc_velmor`, `npc_ghost`, `npc_chronicler`, `npc_hermit` (auch `forest_hermit`) |
| NPC 3 | `npc_priest`, `npc_prisoner`, `npc_signpost`, `npc_ferryman` |
| Gewölbetor | `gate_vault` = Ausschnitt (32,30)–(96,94) aus `assets/gfx/biomes/vault/door.png`, Palette `ui-dark` |

## Audio

Alle Dateien mit `tools/assets/audio_build.py` verarbeitet (Stille am Anfang entfernt,
Pegel normalisiert, ggf. gekürzt/gefiltert, nach Ogg Vorbis konvertiert). Zuordnung
Datei ↔ Quelle: siehe `SFX`/`AMBIENT`/`MUSIC` in `tools/assets/audio_build.py`.

| Datei | Autor | Quelle | Lizenz | Änderungen |
|---|---|---|---|---|
| `assets/sfx/{step_*,stairs,door_open,door_close,lever,chest_open,pickup_gold}.ogg` | Kenney | https://opengameart.org/content/50-rpg-sound-effects | CC0 | Schritte gefiltert (Wald: Tiefpass, Gewölbe: Echo) |
| `assets/sfx/{ui_*,spell_fail,quest_update}.ogg` | Kenney | https://opengameart.org/content/interface-sounds | CC0 | Pegel |
| `assets/sfx/{pickup_item,potion,swing,miss}.ogg` | artisticdude | https://opengameart.org/content/rpg-sound-pack | CC0 | Pegel |
| `assets/sfx/{bump,door_locked,secret,hit,hit_crit,monster_die}.ogg` | rubberduck | https://opengameart.org/content/80-cc0-rpg-sfx | CC0 | gekürzt, Filter |
| `assets/sfx/{fall,grate,trap,block}.ogg` | rubberduck | https://opengameart.org/content/100-cc0-metal-and-wood-sfx | CC0 | gekürzt |
| `assets/sfx/{monster_hurt,party_hurt,party_die}.ogg` | rubberduck | https://opengameart.org/content/80-cc0-creature-sfx | CC0 | `party_die` verlangsamt |
| `assets/sfx/{spell_nature,spell_buff}.ogg` | JaggedStone | https://opengameart.org/content/magic-spell-sfx | CC0 | Hoch-/Tiefpass |
| `assets/sfx/{victory,defeat,level_up}.ogg` | wobbleboxx | https://opengameart.org/content/level-up-power-up-coin-get-13-sounds | CC0 | gekürzt, ausgeblendet |
| `assets/sfx/{spell_fire,spell_ice,spell_lightning,spell_arcane,spell_holy,spell_heal,spell_poison,spell_resurrection}.ogg` | KI-generiert mit ElevenLabs (Sound Effects), vom Projektinhaber erzeugt | ElevenLabs (Konto des Projektinhabers) | ElevenLabs-Nutzungsbedingungen (Ausnahme, s. „KI-generiert (ElevenLabs)“) | Stille entfernt, `loudnorm` −16 LUFS, mono, Ogg Vorbis q4 |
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

### KI-generiert (ElevenLabs)

**Zauber-Sounds** (`spell_fire/ice/lightning/arcane/holy/heal/poison/resurrection`, Zeile
oben): vom Projektinhaber selbst mit ElevenLabs Sound Effects erzeugt (2026-12-21),
gleiche Lizenzlage wie unten. Verarbeitung per ffmpeg: Stille an Anfang und Ende entfernt,
`loudnorm` −16 LUFS, mono, Ogg Vorbis q4 (je < 40 KB); nicht über `audio_build.py`.

**Gegnerlaute – Ausnahme von der CC0/CC-BY-Regel, vom Projektinhaber beauftragt.** Erzeugt mit dem
ElevenLabs-Connector im bezahlten Creator-Plan des Projektinhabers, Modell
**ElevenLabs Sound Effects v3** (`eleven_text_to_sound_v3`), am **2026-12-21**,
`prompt_influence` 0.5, eine Variante je Laut. Lizenz: keine CC-Lizenz, sondern die
Nutzungsbedingungen von ElevenLabs (https://elevenlabs.io/terms-of-use): Bei bezahlten
Plänen liegen die Nutzungsrechte an den Ausgaben beim Kontoinhaber, kommerzielle Nutzung
ist erlaubt. Verarbeitung mit `tools/assets/audio_build.py` (`MONSTER`): Stille am Anfang
entfernt, Spitze auf −3 dBFS, mono, Ogg Vorbis. Die MP3-Master liegen nicht im Repo.

| Datei | Prompt | Länge (s) |
|---|---|---|
| `assets/sfx/monster/bandit.ogg` | Rough male thug aggressive battle grunt, short wordless shout, outdoors forest, close | 1.2 |
| `assets/sfx/monster/bandit_archer.ogg` | Wooden bow creak drawn taut then arrow release twang and whoosh, short, outdoors | 1.3 |
| `assets/sfx/monster/bandit_leader.ogg` | Deep commanding male war cry, wordless roar with sword drawn from scabbard metal scrape, outdoors, close | 1.8 |
| `assets/sfx/monster/bat.ogg` | Bat high-pitched screech with fast leathery wing flaps, short, stone cellar | 1.0 |
| `assets/sfx/monster/boar.ogg` | Wild boar angry snort and aggressive squealing grunt, short, outdoors forest | 1.3 |
| `assets/sfx/monster/cultist.ogg` | Hooded cultist low menacing wordless chant hum rising to a hiss, short, reverberant stone cellar | 1.8 |
| `assets/sfx/monster/druid.ogg` | Rustling leaves and creaking branches with a low wordless male growl, nature magic swell, short, forest | 1.6 |
| `assets/sfx/monster/ghost.ogg` | Ghost eerie breathy wail fading in and out, airy whoosh, reverberant crypt | 1.8 |
| `assets/sfx/monster/ghoul.ogg` | Ghoul wet gurgling snarl and hungry raspy growl, short, close, stone cellar | 1.4 |
| `assets/sfx/monster/giant_rat.ogg` | Large rat aggressive hissing squeal with teeth chatter, deeper than a normal rat, short, stone cellar | 1.2 |
| `assets/sfx/monster/giant_spider.ogg` | Giant spider clicking mandibles and chittering hiss with skittering legs, short, close | 1.3 |
| `assets/sfx/monster/ink_shade.ogg` | Shadow creature dark liquid bubbling whisper and low hollow moan, sinister, reverberant vault | 1.6 |
| `assets/sfx/monster/ogre.ogg` | Huge ogre deep booming bellow roar with heavy chest rumble, short, outdoors forest | 1.8 |
| `assets/sfx/monster/rat.ogg` | Small rat quick high squeaks and scurrying claws on stone, short | 0.9 |
| `assets/sfx/monster/rat_king.ogg` | Swarm of many rats shrieking together with a deep monstrous chittering screech, chaotic, reverberant cellar | 2.0 |
| `assets/sfx/monster/rune_golem.ogg` | Stone golem grinding rock joints with a low magical resonant hum and heavy thud, short, reverberant vault | 1.8 |
| `assets/sfx/monster/skeleton.ogg` | Skeleton warrior rattling bones, dry clattering bone clicks and a hollow raspy hiss, short, close, dry dungeon room | 1.5 |
| `assets/sfx/monster/skeleton_archer.ogg` | Bone clatter followed by old bow creak and arrow release twang, dry, short, crypt | 1.4 |
| `assets/sfx/monster/slime.ogg` | Slime blob wet squelching gloop and bubbling ooze, short, close | 1.2 |
| `assets/sfx/monster/treant.ogg` | Ancient tree creature deep creaking wood groan and cracking bark, slow low rumble, outdoors forest | 2.0 |
| `assets/sfx/monster/velmor.ogg` | Undead sorcerer boss deep distorted wordless laugh with dark magical energy swell, reverberant vault | 2.5 |
| `assets/sfx/monster/wolf.ogg` | Wolf aggressive snarl and short bark growl, close, outdoors forest | 1.3 |
| `assets/sfx/monster/wraith.ogg` | Wraith chilling high shriek with cold wind rush, ghostly, short, reverberant crypt | 1.6 |
| `assets/sfx/monster/zombie.ogg` | Zombie slow low guttural moan and groan, rotten wet breath, close, crypt | 1.6 |

Aus vorhandenen Lauten abgeleitet, tiefer und langsamer: `mountain_troll.ogg` (aus `ogre.ogg`),
`bog_choker.ogg` (aus `slime.ogg`).

**Zufällige Umgebungsgeräusche (#75, Testsatz und Serie)** – gleiche Ausnahme, gleiches Modell
(`eleven_text_to_sound_v3`, `prompt_influence` 0.5, eine Variante), **2026-12-21**.
Verarbeitung mit `tools/assets/audio_build.py` (`AMBIENT_RANDOM`): Stille am Anfang entfernt,
0,3 s Ausblenden am Ende, `loudnorm` −24 LUFS (TP −2), Limiter 0,6, mono, Ogg Vorbis q4.

| Datei | Prompt | Länge (s) |
|---|---|---|
| `assets/sfx/random/forest_owl.ogg` | A single eerie owl hooting twice in a dark forest at night, distant, slight natural reverb, quiet background, no music | 3.1 |
| `assets/sfx/random/forest_wolf.ogg` | Lone wolf howling far away across a dark forest valley, long mournful howl fading out, distant and echoing, ominous, no music | 5.9 |
| `assets/sfx/random/forest_branch.ogg` | A dry branch snapping somewhere in the undergrowth nearby, followed by a short rustle of leaves as if something unseen moves away, then silence, forest at night, no music | 2.8 |
| `assets/sfx/random/cellar_drips.ogg` | Slow irregular water drips falling into a small puddle in a damp stone cellar, hollow echo, a few drops only, quiet, no music | 4.6 |
| `assets/sfx/random/cellar_chains.ogg` | Heavy iron chains rattling briefly and dragging over stone somewhere in a dark dungeon cellar, muffled by distance, reverberant, ominous, no music | 3.7 |
| `assets/sfx/random/cellar_scratch.ogg` | Something scratching and clawing slowly behind a thick brick wall, muffled, a few scrapes then it stops, creepy, dungeon cellar, no music | 3.5 |
| `assets/sfx/random/vault_scream.ogg` | A faint distant agonized scream echoing through long stone crypt corridors, very far away, long cathedral reverb tail, haunting, no music | 4.6 |
| `assets/sfx/random/vault_stone.ogg` | A heavy stone slab slowly grinding and sliding somewhere in an ancient crypt, low rumbling scrape that stops with a dull thud, echoing vault, no music | 4.2 |
| `assets/sfx/random/vault_whispers.ogg` | Several ghostly voices whispering unintelligibly in an echoing stone crypt, rising and fading away, no words understandable, eerie, no music | 4.3 |
| `assets/sfx/random/cellar_beam.ogg` | Old wooden ceiling beams creaking under weight in a damp cellar, slow long creak, settling timber, dark, realistic, no music | 3.4 |
| `assets/sfx/random/cellar_door.ogg` | A heavy wooden door creaking slowly open somewhere far away down a cellar corridor, rusty hinges, echoing, then silence, ominous, realistic, no music | 3.7 |
| `assets/sfx/random/cellar_footsteps.ogg` | Slow footsteps on stone in a distant cellar corridor, echoing, a few steps then they stop, as if someone is listening, dark dungeon, realistic, no music | 3.7 |
| `assets/sfx/random/cellar_groan.ogg` | A low pained human groan from behind a wall in a dark cellar, muffled, weak, fading, disturbing, realistic, no music | 2.3 |
| `assets/sfx/random/cellar_knock.ogg` | Three slow dull knocks on the other side of a thick stone wall in a dark cellar, muffled, then silence, eerie, realistic, no music | 2.3 |
| `assets/sfx/random/cellar_metal.ogg` | A rusty metal object scraping slowly across a stone floor somewhere in a dark cellar, distant, reverberant, unsettling, realistic, no music | 2.7 |
| `assets/sfx/random/cellar_pebbles.ogg` | Small pebbles and mortar crumbs trickling down from a crumbling brick wall in a quiet cellar, brief, close, realistic, no music | 2.5 |
| `assets/sfx/random/cellar_rats.ogg` | Rats squeaking and scurrying somewhere in the dark of a stone cellar, brief, distant, claws on stone, realistic, not cartoonish, no music | 2.8 |
| `assets/sfx/random/cellar_thud.ogg` | A single dull heavy thud from somewhere above the cellar ceiling, dust trickling down, muffled, ominous, realistic, no music | 2.5 |
| `assets/sfx/random/cellar_whisper.ogg` | A single hoarse whisper close by in a dark damp cellar, unintelligible, no words understandable, then silence, creepy, realistic, no music | 2.7 |
| `assets/sfx/random/forest_bell.ogg` | A tiny lonely bell ringing faintly three times from somewhere deep in a dark forest, as if out of nowhere, long reverb, eerie and mysterious, no music | 4.5 |
| `assets/sfx/random/forest_crows.ogg` | A few crows cawing harshly far away over a dark forest at dusk, sparse calls, distant, ominous, realistic, not cartoonish, no music | 3.8 |
| `assets/sfx/random/forest_footsteps.ogg` | Slow heavy footsteps on forest floor somewhere behind, crunching twigs and leaves, four or five steps then they stop, distant, menacing, realistic, no music | 3.5 |
| `assets/sfx/random/forest_growl.ogg` | A low deep animal growl from the darkness between the trees, distant and muffled, short, then silence, threatening beast, realistic, not cartoonish, no music | 2.8 |
| `assets/sfx/random/forest_nightbird.ogg` | A strange lonely night bird call, a slow eerie whistling cry repeated twice far away in a dark forest, haunting, realistic, no music | 3.4 |
| `assets/sfx/random/forest_rustle.ogg` | Something small but unseen rustling through dry leaves and bushes at the side, stopping suddenly, tense silence, forest at night, realistic, no music | 2.1 |
| `assets/sfx/random/forest_scream.ogg` | A single faint human scream very far away through a dark forest, cut short, then silence with soft wind, distant echo, unsettling, realistic, not cartoonish, no music | 3.9 |
| `assets/sfx/random/forest_treecreak.ogg` | An old tall tree trunk creaking and groaning slowly as it sways in the wind, long wooden creak, dark forest, realistic, no music | 2.9 |
| `assets/sfx/random/forest_wind.ogg` | A single cold gust of wind sweeping through tall pine treetops, rising and dying away, needles hissing, lonely and dark, realistic, no music | 4.1 |
| `assets/sfx/random/forest_wings.ogg` | A large bird suddenly taking off from a branch nearby, heavy wing flaps disappearing into the distance, dark forest at night, startling, realistic, no music | 2.2 |
| `assets/sfx/random/vault_bones.ogg` | Dry bones rattling and clattering briefly somewhere in a dark ossuary, as if a pile collapsed or something stirred, echoing crypt, realistic, not cartoonish, no music | 2.6 |
| `assets/sfx/random/vault_breath.ogg` | Slow heavy raspy breathing close by in the darkness of a stone crypt, two or three breaths, then silence, as if something unseen is near, creepy, realistic, no music | 3.7 |
| `assets/sfx/random/vault_crystal.ogg` | A single cold crystal resonance ringing softly in an ancient vault, glassy shimmering tone slowly fading with long reverb, mysterious, no music | 4.9 |
| `assets/sfx/random/vault_draft.ogg` | A cold draft of air moaning softly through cracks in an ancient crypt, low hollow wind tone swelling and fading, desolate, no music | 4.1 |
| `assets/sfx/random/vault_footsteps.ogg` | Slow dragging footsteps echoing through a long stone vault corridor far away, shuffling, a few steps then stopping, undead presence, realistic, no music | 3.6 |
| `assets/sfx/random/vault_murmur.ogg` | A low murmur of several distant voices chanting softly in an echoing stone crypt, unintelligible, no words understandable, rising and fading, ominous ritual, no music | 5.8 |
| `assets/sfx/random/vault_rumble.ogg` | A deep low rumble rolling through the stone walls of an underground crypt, like distant collapse or something huge moving below, slowly fading, ominous, no music | 4.9 |
| `assets/sfx/random/vault_sigh.ogg` | A long ghostly sigh drifting through an empty stone crypt, breathy and sorrowful, echoing and fading away, eerie, no words, no music | 3.6 |
| `assets/sfx/random/vault_stonedrop.ogg` | A small stone falling from the vaulted ceiling and clattering on the floor of a vast empty crypt, sharp click then long echo, realistic, no music | 2.5 |
| `assets/sfx/random/vault_toll.ogg` | A single deep funeral bell toll heard faintly from far above through thick stone, long fading resonance, mournful, crypt atmosphere, no music | 6.0 |

**Wetter- und Nacht-Loops (#77)** – gleiche Ausnahme, gleiches Modell mit `loop=true`, 24 s,
**2026-12-21**. Verarbeitung mit `audio_build.py` (`WEATHER_LOOPS`): Mono, feste Verstärkung
auf −18 LUFS, Limiter 0,6, Nahtstelle mit 50 ms Überblendung geglättet, Ogg Vorbis q2.
`rain_heavy` ist die zweite Fassung (die erste hatte einen Donnerschlag, der im Loop alle 24 s
wiederkehrt; nicht verwendet).

| Datei | Prompt |
|---|---|
| `assets/sfx/ambient/weather/rain_light.ogg` | Steady light rain falling on a forest at night, soft patter on leaves and ground, gentle continuous texture, no thunder, no birds, no music, seamless loop |
| `assets/sfx/ambient/weather/rain_heavy.ogg` | Heavy steady downpour in a dark forest, dense rain hammering leaves and ground, water dripping and running, constant even intensity from start to end, no thunder, no lightning, no sudden events, no music, seamless loop |
| `assets/sfx/ambient/weather/wind.ogg` | Strong cold wind blowing through a forest, gusts rising and falling, branches swaying and leaves rustling, continuous, bleak and lonely, no music, seamless loop |
| `assets/sfx/ambient/weather/snow.ogg` | Quiet winter forest during snowfall, soft muffled low wind, very calm and hushed, faint airy whoosh, cold and still, continuous, no music, seamless loop |
| `assets/sfx/ambient/weather/night_forest.ogg` | Forest at night ambience, crickets chirping steadily, a soft breeze, one distant owl hoot now and then, dark and calm, continuous, no music, seamless loop |

**Wasser (#81)** – gleiche Ausnahme, gleiches Modell, `prompt_influence` 0.6, **2026-12-21**.
Loop wie die Wetter-Loops verarbeitet, aber −20 LUFS; Platscher auf −7 dBFS.

| Datei | Prompt |
|---|---|
| `assets/sfx/ambient/water_lake.ogg` | Calm forest lake shore, small waves lapping gently against mud and stones, soft continuous water movement, constant even intensity, no birds, no sudden events, no music, seamless loop |
| `assets/sfx/splash_1.ogg` | Single footstep splashing into shallow water, short, close, realistic, no music |
| `assets/sfx/splash_2.ogg` | Single heavier boot step wading through knee-deep water, short slosh with a few drops, close, realistic, no music |

## Schriften

| Datei | Autor | Quelle | Lizenz | Änderungen |
|---|---|---|---|---|
| `assets/fonts/Alegreya-SemiBold.ttf`, `assets/fonts/Alegreya-ExtraBold.ttf` | Juan Pablo del Peral, Huerta Tipográfica (Copyright 2011 The Alegreya Project Authors) | https://github.com/huertatipografica/Alegreya (variable Fassung aus https://github.com/google/fonts) | SIL Open Font License 1.1 (`assets/third_party/alegreya/OFL.txt`), Ausnahme vom Projektinhaber freigegeben | feste Schnitte 600 und 800 aus der variablen Schrift |
| `assets/fonts/PublicPixel.ttf` | GGBotNet | https://opengameart.org/content/public-pixel-font | CC0 | – |
