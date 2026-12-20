# ADR 0001 – Rendering der Ego-Perspektive (SPIKE #5)

**Status:** entschieden (M0) · **Entscheidung:** Option C – Hybrid
(Low-Res-3D für Architektur + 2D-Billboards für Gegner/Objekte)

## Kontext

Gesucht war die Technik für die Ego-Ansicht eines grid-basierten Dungeon Crawlers
im Stil von Wizardry 6/7, Dungeon Master und Legend of Grimrock. Vorgaben:

- Bewegung ohne Animation/Tween – der Frame wird sofort neu aufgebaut.
- Harte Sichtweite **5 Tiles**, dazu Seitensicht (Abzweigungen/Nischen erkennbar).
- Pixelart-Look, interne Auflösung 480×270.
- Zuerst **offene Fremd-Assets** (Kenney, OpenGameArt …), später eigene.
- Web-Export mit 60 fps (Idle-Aspekt).

## Prototypen

Beide Prototypen nutzen dieselbe Karte (`data/maps/test_16.json`), dieselben
64×64-Platzhaltertexturen und dieselbe Renderer-Schnittstelle
(`set_map`, `set_biome`, `set_view`, `rebuild`).

| Option | Prototyp | Datei |
|---|---|---|
| A – Sprite-Slices | Slice-Polygone pro Tiefe/Spalte, Maler-Algorithmus, Textur affin gefüllt | `scripts/render/spike/slice_view.gd` |
| B/C – Low-Res-3D (+ Billboards) | Mesh aus Karte, SubViewport, unbeleuchteter Shader mit Tiefenbändern | `scripts/render/dungeon_view.gd` |

Screenshots erzeugen: `tools/screenshot.tscn` (siehe Kopf der Datei).

![Vergleich: links 3D (Option C), rechts Slices (Option A)](../images/spike_compare.png)

*Links Option C, rechts Option A. Zeilen: Gang mit Tür, Kreuzung (Sichtgrenze),
Gitter, Gegner-Billboard (Skelett), Deko-Billboard (Fass).*

## Vergleich

| Kriterium | A – Slices | C – Hybrid 3D |
|---|---|---|
| Look | sehr authentisch, **wenn** Slices handgemalt sind; mit Fremd-Texturen affine Verzerrung (sichtbare Streifen/Knicke, s. Screenshot rechts) | sauber perspektivisch, wirkt dank 320×200-Viewport, Nearest-Filter und Tiefenbändern trotzdem „retro“ |
| Asset-Aufwand | pro Textur 5 Tiefen × Front/Links/Rechts (+ Türen, Deko) – Fremd-Assets praktisch nicht direkt nutzbar | **eine** Textur pro Wand/Boden/Decke; Kenney/OGA-Texturen direkt nutzbar |
| Gegner/Objekte | Skalierungsstufen pro Tiefe nötig | Billboard, Skalierung automatisch |
| Sichtgrenze 5 Tiles | per Konstruktion | `camera.far` + Shader-Cutoff (harte Grenze) + `DungeonMap.visible_cells()` |
| Licht/Nebel | manuell pro Slice | Shader-Uniforms pro Biom (Fackelradius, Nebelfarbe, Flackern) |
| Performance | sehr gut | sehr gut: wenige Draw Calls (ein Mesh je Textur), unshaded; Web-Export 60 fps (Software-GL getestet) |
| Erweiterbarkeit | Treppen/Gruben/Decken-Löcher je eigene Slices | Geometrie-Builder erweitern |

## Entscheidung

**Option C (Hybrid).** Ausschlaggebend sind die direkte Nutzbarkeit offener
Assets, der geringe Asset-Aufwand pro Biom und die einfache Umsetzung von
Licht/Nebel als Spielmechanik. Der Retro-Look wird erreicht durch:

1. **Low-Res-SubViewport** in der Größe des UI-Ausschnitts (z. B. 320×200 bei
   480×270 Gesamtauflösung) → echte große Pixel, kein Subpixel-Glätten.
2. **Nearest-Filter**, keine Mipmaps, kein MSAA, unbeleuchtetes Material.
3. **Tiefenbänder:** Helligkeit fällt in `light_steps` Stufen (Standard 5) ab –
   erinnert an die gestaffelte Abdunkelung klassischer Slice-Renderer.
4. **Harte Sichtgrenze** bei `light_radius` (5 Tiles): dahinter nur Nebelfarbe.
5. **Kamera ohne Tween**, Blick nur in 4 Richtungen; Billboards werden per
   Skript exakt zur Kamera gedreht.
6. Optional **Paletten-Shader** (`assets/shaders/palette_quantize.gdshader`), der
   Fremd-Assets auf die Projektpalette (Resurrect 64) abbildet.

Option A bleibt als Prototyp im Repo (`scripts/render/spike/`), wird aber nicht
weiterentwickelt. Falls später eigene, handgemalte Slices gewünscht sind, kann ein
Slice-Renderer dieselbe Schnittstelle implementieren.

## Konsequenzen

- Grafik-Pipeline (#10–#13): **eine kachelbare 64×64-Textur** pro Fläche;
  Türen/Gitter/offene Türrahmen mit Alpha; Treppen/Gruben als Boden-/Deckenvarianten.
- Gegner/NPCs/Deko (#14): **Billboard-Sprites** (64×64, Boss 128×128), Fußpunkt
  am unteren Bildrand.
- Renderer-Tuning pro Biom über `BiomeTheme` (`data/biomes/*.tres`).
- Renderer: `DungeonView` (`scenes/dungeon/dungeon_view.tscn`), Details in
  `docs/architecture.md`.
