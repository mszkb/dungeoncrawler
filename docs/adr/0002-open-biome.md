# ADR 0002: Offene Optik für den Wald (Wizardry-7-Stil)

Status: umgesetzt auf Branch `claude/forest-w7-renderer`; Release 0.4.0 nach Freigabe durch den Projektinhaber.

## Kontext

Im Wald wirkten die Wandwürfel wie Hecken. Man sah das Raster, und hinter den Wänden war es
dunkel. Gewünscht ist eine Optik wie in Wizardry 7: freigestellte Bäume, kein sichtbares
Raster, Himmel und Baumlinie im Hintergrund. Spiellogik (Gangbarkeit, Kollision, Automap)
und die Regeln aus ADR 0001 (Low-Res-3D + Billboards, Sicht max. 5 Felder, keine
Bewegungsanimation) bleiben.

## Entscheidung

Additiv im `DungeonView`, nur für Biome, die die neuen `BiomeTheme`-Felder setzen
(Gruppe „Offene Optik“):

| Feld | Wirkung |
|---|---|
| `wall_sprites` | Massive Zellen, die (auch diagonal) an ein offenes Feld grenzen, bekommen 1–2 Billboards statt Wandflächen. Deren Breite ist `wall_sprite_width` Zellen (Standard 1,3, die Nachbarn überlappen). Der Anker sitzt unten mittig, die Bäume drehen zur Kamera. Variante und Versatz (`wall_sprite_jitter`) hängen deterministisch vom Zell-Hash ab. |
| `thicket_sprites` | Dickicht (#87, `OpenThicket`): dunkles, breites Unterholz (`thicket_width`, `thicket_tint`) hinter den Stämmen jeder Baum-Zelle. Lücken im Waldrand gibt es damit nur, wo ein Weg ist. Wände und unentdeckte Geheimgänge zwischen zwei offenen Feldern sind ebenfalls Dickicht (immer `[0]`, heller) statt einer flachen Kachel. |
| `floor_variants` | Ersetzen `floor_tex`. Mit `floor_blend` (Standard) ist `[0]` die Basis, `[1..3]` liegen in großen, unregelmäßigen Flecken darüber (`open_floor.gdshader`, Rauschmaske in Weltkoordinaten, Ränder auf 1/16 Zelle gerastert, Anteile `floor_coverage`, Fleckgröße `floor_blend_scale`). So entsteht kein Zellraster, Herbstlaub bleibt sparsam. Ohne `floor_blend` wechselt die Textur pro Zelle. Boden liegt auch unter den Bäumen. |
| `backdrop` | Panorama, horizontal nahtlos, mit der Baumlinie unten. Ein Quad liegt vor der fernen Clip-Ebene der Kamera (`backdrop_panorama.gdshader`). Pro 90°-Drehung springt es um ein Viertel, ohne Überblendung. Darüber steht `sky_color`, darunter `fog_color`. Steuerung über `backdrop_scale` (Standard 2) und `backdrop_offset` (Unterkante relativ zum Horizont). |
| `deco_sprites` | Kleine Billboards (Büsche, Farn) am Rand offener Felder, Anteil `deco_chance`, Größe `deco_size`. |
| `clutter_sprites` | Boden-Clutter (Steine, Pilze, Laub, Zweige, Gras, Wurzeln, Moos): 0..`clutter_per_cell` kleine Billboards je offenem Feld, Breite `clutter_size` (Wald 0,35), Position und Motiv per Zell-Seed. Felder mit Entities bleiben frei; in der Zelle der Party ist Clutter ausgeblendet (sonst riesig vor der Kamera). Unabhängig von `wall_sprites` nutzbar (z. B. später Keller/Gewölbe). |

Türen und Gitter bleiben Flächen.
Licht und Nebel macht weiter `dungeon_surface.gdshader`; Assets kommen deshalb hell und
ohne Nebel. Alpha ist hart (Schwelle 0,5), deshalb gibt es keine Sortierprobleme.

## Maße (400×250-Ansicht, vertikales FOV 60°)

Seit v0.9.1 ist die Ansicht 218 px hoch; das FOV sinkt auf 53,4°, der Maßstab bleibt.

Eine Wand der Höhe 1 ist auf Distanz 1 ~120 px hoch, auf Distanz 2 ~77 px, direkt
vor der Party ~270 px. Bäume mit 128×192 px laufen auf Distanz 1 etwa 1:1.
Panorama: 360° ≈ 1600 px, z. B. 800×80 bei Skalierung 2.

## Folgen

- Keller und Gewölbe sind unverändert (Tests `tests/graphics/test_open_biome.gd`).
- Leistung: Startkarte mit ~390 Billboards (Bäume und Deko). Lokal (Xvfb) gleiche Bildzeit wie vorher
  (~9 ms mit Spielrahmen). Web: siehe Bericht zum Branch.
- Bilder: `docs/images/forest_before_*.png` und `forest_w7_*.png`
  (`tools/forest_shots.tscn`).
- Dickicht vorher/nachher: `docs/images/forest_thicket.png` (Bildzeit rund +4 %).
- Seitliches Dickicht am eigenen Feld (#87, `OpenThicket.SIDE_LAYERS`): steht, wo das Feld links oder
  rechts zu ist. Freier Boden bis zum Bildrand heißt damit: Hier geht es ab. Vorher/nachher:
  `docs/images/wald_seiten_vorher_nachher.png`.
- Ferne Bäume (#87): `ambient` 0,3 lässt ihnen Zeichnung statt einfarbiger Schatten.
  `backdrop_offset` 20 zieht die Baumlinie bis zum Bodenende (sonst glatter grüner Streifen),
  `backdrop_haze` mischt Dunst über das Panorama. Vorher/nachher: `docs/images/forest_horizon.png`.
- Waldrand bis zum Boden dicht (#87): Der Boden läuft unter und hinter den Bäumen bis über die
  Sichtgrenze weiter (`OpenThicket.ground_cells`, auch außerhalb der Karte), niedriges Gebüsch
  (`thicket_base_sprites`) schließt die Lücken am Stammfuß, dahinter steht eine zweite Reihe.
  Geprüft: leere Fläche in 0 von 1124 Ansichten der Waldkarte (vorher 874).
  Vorher/nachher: `docs/images/forest_edge.png`.

## Nachtrag 2026-12-22: Fernsicht (`FarView`)

Anlass: Der Hintergrund wirkte verwaschen, und ein heller Baum im Panorama kam nie näher.

- Das Panorama ist nur noch eine Silhouette ohne einzelnes Motiv.
- Bäume 5 bis 9 Felder voraus stehen als Umriss in der Ferne und wachsen mit jedem Schritt. Es sind
  die Bäume der Karte. Der Projektinhaber hat diese Ausnahme von „Sichtweite max. 5 Felder“ gewählt;
  Gegner, Gegenstände, Boden und Deko enden weiterhin bei 5 Feldern. Ohne Fackel im Dunkeln entfallen
  die Umrisse.
- Wolken in einfacher Größe (`clouds_scale = 1`): Im Spielfenster (rund 216 px hoch) ragten von den
  doppelt großen Wolken nur Zacken zwischen den Baumkronen hervor.
- Nebel gibt es nur bei passendem Wetter (`mist` in `data/world/weather.json`).
- Seeufer sind unregelmäßig (`shore_wobble`, `water.gdshader`): Die Böschung ragt nur optisch ins
  Wasserfeld, Laufwege bleiben gleich.
- Leistung im Web-Build (Chromium, SwiftShader ohne Grafikkarte, Mittel aus je zwei Läufen): etwa
  30,6 statt 28,1 ms pro Bild (+9 %), pro Schritt 2,3 statt 1,3 ms.
