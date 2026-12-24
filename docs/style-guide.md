# Stil-Guide & Palette (Issue #8)

Ziel: ein einheitlicher Pixelart-Look, auch wenn Assets aus verschiedenen offenen
Quellen stammen. Referenzen: Wizardry 6/7, Dungeon Master, Legend of Grimrock.

![Biome: Wald, Keller, Gewölbe mit echten Assets](images/assets_biomes.png)

*Echte Assets (Dungeon Crawl Stone Soup CC0 + eigene CC0-Pixelart, auf Resurrect 64
reduziert) – je Biom: Gang, Gitter, Gegner, Deko. Erzeugt mit
`tools/assets/biome_shots.tscn`. Asset-Liste und Pfade: [`docs/assets.md`](assets.md).*

## Auflösung & Größen

| Element | Größe | Hinweis |
|---|---|---|
| Interne Auflösung | **640×360** | Stretch `canvas_items`, füllt das Fenster im Seitenverhältnis 16:9; ganzzahlig bei 1280×720 und 1920×1080; bis v0.2 480×270 |
| Dungeon-Viewport | ca. **320×200** | Größe legt das UI-Layout fest (#17); 3D rendert exakt in dieser Auflösung |
| Wand-/Boden-/Decken-Texturen | Wald **64×64**, Innenräume **128×128**, kachelbar | 32×32 erlaubt (wird 2× gezeichnet), nie größer als 128 |
| Türen, Gitter, offene Türrahmen | wie die Wand des Bioms, mit Alpha | Alpha hart (0 oder 255), Schwellwert 0.5 |
| Gegner-Sprites | **48×48 bis 160×160**, je nach Körpergröße (`docs/assets.md`) | Fußpunkt unten mittig |
| NPC-Sprites | **96×96** | Fußpunkt unten mittig |
| Deko-Billboards (Fass, Statue) | 96×96 | wie Gegner |
| Wand-Sprites (Hebel, Fackel, Schild) | 96×96 mit Alpha | wird flach vor die Wand gelegt |
| Item-, Zauber-Icons | **24×24** (Status, UI 16×16) | 1 px dunkle Outline |
| Portraits | **64×64** | Party-Leiste |
| UI-Font | Pixel-Font, 8 px Höhe (Kleinbuchstaben 5–6 px) | s. u. |

Texturimport: `Lossless`, keine Mipmaps, kein 3D-VRAM-Komprimieren (als
`importer_defaults` in `project.godot` gesetzt), Filter **Nearest** (Projekt-Default).

## Palette

**Resurrect 64** von Kerrie Lake (Lospec) –
`assets/palettes/resurrect-64.hex` / `.png` (64×1, für Shader).
Gewählt, weil sie viele gedeckte Erd-, Grün- und Blau-Violett-Töne für alle drei
Biome plus kräftige Akzente (Feuer, Magie, Blut, Gold) bietet.

Regeln:

- Eigene Assets nur mit Palettenfarben. Ausnahme Monster, NPC-Figuren, Deko, Innenräume, Porträts, Icons und Effekte (#80):
  düster gemalt, ohne Umriss, Paletten `assets/palettes/{monster,deco,interior,ui,vfx}-dark.hex` (`docs/style-study-monsters.md`).
- Fremd-Assets: per Skript auf die Palette reduzieren (Asset-Pipeline #10) **oder**
  zur Laufzeit `DungeonView.palette_enabled = true` (Shader
  `assets/shaders/palette_quantize.gdshader`, optional leichtes Bayer-Dithering).
- Tiefen-Abdunkelung macht der Renderer (`BiomeTheme.light_*`) – Texturen also
  **hell und kontrastreich** anlegen, nicht vorab abdunkeln. Ausnahme Innenräume: gemalt, mittlere
  Helligkeit Wand etwa 0,23, Boden 0,20, Decke 0,14 (`INTERIOR` in `tools/assets/recipes.py`).

## Biom-Stimmungen

| Biom | Leitfarben (Palette-Index) | Nebel/Hintergrund | Licht |
|---|---|---|---|
| **Wald** (`forest`) | Grün 29/30/35/36, Rinde 24/25, Akzent Moosgrün 31 | Nebelgrün `#1a2b26`, kein Deckel (Himmel) | weich, weiter Abfall (`light_full` 1.2), kein Flackern |
| **Keller** (`cellar`) | Feldstein graubraun, Schimmel, Rost, schwarze Eiche (`interior-dark`) | fast schwarz `#0c0a0e` | Fackel, Flackern 0.05 |
| **Gewölbe** (`vault`) | blauschwarzer Quader, matte Runen, Bronze (`interior-dark`) | Blauschwarz `#0a0a1a` | kalt, kurzer Vollicht-Bereich (0.6), leichtes Flackern |
| **Turm** (`tower`) | große glatte Quader, Rost, schwarze Balkendecke (`tower-dark`) | fast schwarz `#06080c` (Karte) | wie Gewölbe, keine Musik |
| **Stadt** (`town`) | rußiges Fachwerk, grauer Quader, nasses Pflaster (`town-dark`) | Nebelgrün `#1a2b26`, Himmel | wie Wald, Tag und Nacht |
| **Nordpass** (`pass`) | grauer Granit, zwei Stockwerke hoch, Schotter (`wilds-dark`) | Nebelgrün `#1a2b26`, schmaler Himmel | wie Stadt |
| **Moor** (`moor`) | tote Bäume, Torf, schwarzes Wasser (`wilds-dark`) | Nebelgrün `#1a2b26`, Himmel | wie Wald |
| **Südbrücke** (`bridge`) | Pflaster, Brüstung aus Bruchstein, brauner Fluss mit Schaum (`town-dark`) | Nebelgrün `#1a2b26`, weiter Himmel | wie Stadt |

**Stadt:** `TownWalls` setzt auf jede Hauswand ein Obergeschoss und ein geneigtes Dach, am Kartenrand
steht die Stadtmauer.

**Fernsicht:** `skyline.png` (`tools/assets/horizon.py`) zeigt je Himmelsrichtung, was dort laut
`docs/weltplan.md` liegt. Stadt: Berge im Norden, Wald mit dem Dom im Osten, Fluss und Brücke im
Süden, Hügel im Westen. Der Dom steht nur in dieser einen Richtung.

**Boden:** Jede Karte mischt mehrere Untergründe (`biomes/ground/` und eigene) in Zonen
(`meta.ground`, `docs/map-format.md`), dazu Flecken und `floor_stain` gegen das Kachelraster.

Neue Biome: `BiomeTheme`-Resource in `data/biomes/<id>.tres` anlegen.

**Ferne im Wald:** Alles endet nach 5 Feldern. Einzige Ausnahme sind Baum-Umrisse 5 bis 9 Felder
voraus (`FarView`), einfarbig und ohne Details. Gegner, Gegenstände, NPCs und Deko erscheinen dort nie.
Das Panorama zeigt kein einzelnes Motiv, das man erreichen könnte.

## Pixel-Regeln

- **Outline:** Sprites (Gegner, Items, Icons) mit 1 px Outline in der dunkelsten
  Nachbarfarbe (nicht reines Schwarz; Index 0 `#2e222f` ist das „Schwarz“).
  Wandtexturen **ohne** Outline.
- **Licht von oben links**, Highlights 1 px, maximal 3–4 Schattierungsstufen je Material.
- **Dithering:** sparsam, nur 50 %-Schachbrett für Übergänge großer Flächen
  (Himmel, Nebel, Magie-Effekte). Kein Rauschen auf Sprites.
- **Keine Anti-Aliasing-Kanten** gegen Transparenz (Alpha nur 0/255).
- Animation: höchstens 2–4 Frames für Idle (Fackel, Gegner-Wackeln); **keine**
  Bewegungsanimation der Party.
- Kachelbarkeit prüfen (Textur 2×2 nebeneinander ansehen).

## Schrift

Seit v0.12.0 (Wahl des Projektinhabers): **Alegreya** (Huerta Tipográfica, SIL OFL 1.1),
eine Buchschrift mit Serifen. SemiBold in `font_size` 12 (12 px Zeilenhöhe) für alle
Texte, ExtraBold in 15 für Überschriften, immer mit gleich hohen Ziffern
(`UiThemeBuilder.DIGITS`). Der Text ist bewusst **nicht** im Pixelraster: Er wird in
voller Fensterauflösung gezeichnet (Stretch `canvas_items`), die Ego-Ansicht bleibt
Pixelgrafik. Alegreya ist rund 40 % breiter als die alte Pixelschrift;
`tests/ui/test_text_fits.gd` prüft, dass nichts aus den Fenstern ragt. Leben und Mana
zeigen roter und blauer Balken mit Zahl, ohne „TP“/„MP“ daneben.
Verworfen: Pixelzone (bis v0.11.0, zu schmal und schlecht lesbar), Aileron (zu modern).
**Public Pixel** (CC0) nutzt nur noch das Debug-Overlay.
Details: [`docs/assets.md`](assets.md#schrift-für-den-ui-bereich).

## Asset-Pipeline (Issue #10)

- Fremd-Assets werden nie direkt eingecheckt, sondern per Rezept verarbeitet:
  `tools/assets/fetch_packs.py` → `pipeline.py build` / `audio_build.py`
  (Ablauf und Befehle: [`docs/assets.md`](assets.md#pipeline-issue-10)).
- **32×32-Quellen** werden ganzzahlig auf 64×64 skaliert (Nearest), **größere Icons**
  per Mehrheitsfilter auf 16×16 verkleinert; danach Alpha hart und Palette.
- Biom-Texturen: Helligkeit wird angehoben (Mittelwert ≈ 50 %), Farbstimmung über
  Hue/Sättigung im Rezept; die Tiefenabdunkelung bleibt Sache des Renderers
  (`BiomeTheme.light_*`, `tint`).
- Namensschema: `assets/gfx/<art>/<biom|gruppe>/<id>.png`, keine Atlanten – ein
  Bild pro ID, VFX als horizontaler Streifen (Frames = Breite / Höhe).
- Audio: Ogg Vorbis, SFX mono 44,1 kHz (Spitze −1 dBFS, UI leiser), Ambient mono,
  Musik stereo; Musik und Ambient sind als Loop importiert.

## Lizenzen

Nur **CC0** oder **CC-BY** (3.0/4.0). Jede Datei in `CREDITS.md` mit Autor,
Quelle (URL), Lizenz und Änderungen eintragen. Kein CC-BY-SA/NC/ND ohne Rücksprache.
Ausnahme: vom Projektinhaber beauftragte, mit ElevenLabs erzeugte Assets (Zauber-Sounds,
Gegnerlaute, Texturen), gekennzeichnet in `CREDITS.md`.
