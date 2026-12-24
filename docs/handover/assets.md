# Übergabe: Assets-Session (Grafik und Ton)

Stand 2026-12-23. Für eine frische Session, die Assets für #80/#81 oder Neues übernimmt.
Regeln stehen in `CLAUDE.md`, Verträge in `docs/assets.md`, `docs/ui-skins.md` (Branch
`claude/ui-skin`) und `docs/adr/0003-water.md` (Branch `claude/plans-water-ui`).

## Stand der Phasen

| Phase | Stand |
|---|---|
| Wald W7, Clutter, Himmel, Wetter, Umgebungsgeräusche | auf `main` |
| 1 UI (#80) | Serie fertig, Stil vom User abgenommen; mit v0.8.0 auf `main` |
| 4 Wasser (#81) | Serie fertig, Stil abgenommen; mit v0.8.0 auf `main` |
| 2 Porträts (#80) | Serie fertig (16 Party, 12 NPC), Stil vom User gewählt; mit v0.8.0 auf `main` |
| 3 Icons (#80) | Serie fertig, 24 px vom User gewählt; mit v0.8.1 auf `main` |
| 3 Monster (#80) | zweite Serie, düster gemalt, vom User gewählt, Größen nach Körpergröße; mit v0.8.2 auf `main` |
| Paket E: Porträts, Icons düster, Bögen und Säulen | mit v0.10.0 auf `main` |
| Story-Grafiken, Waldtor, Waldtreppe, Elfenhaut | mit v0.10.2 auf `main` |
| Kampfeffekte, Zeit- und Wettersymbole | mit v0.10.3 auf `main` |
| Fernsicht im Wald, Nebelwetter, Ufer | mit v0.11.0 auf `main` |
| Erster Turm: Einzelteile, Biom `tower` | mit v0.14.1 auf `main` |
| Erster Turm als Kölner Dom (`dom.png`) | mit v0.14.3 auf `main` |
| Spielstart: Zimmer der Herberge, Türschwelle | fertig auf `claude/spielstart-bilder` für `claude/story-spielstart` |
| 3 NPC-Figuren, Deko (#80) | Serie fertig im selben Stil, vom User gewählt; in `claude/ui-npc`, noch nicht auf `main` |
| Innenräume Keller/Gewölbe (#80) | Serie fertig, noch nicht auf `main` |
| Kampfposen (#80) | alle 24 Gegner fertig; noch nicht auf `main` |

## Offene Branches

UI, Spielrahmen, Porträts und Wasser sind mit v0.8.0 auf `main`.

| Branch | Commit | Inhalt |
|---|---|---|
| `claude/assets-interior-anim` | dieser Branch | Innenräume und Kampfposen, baut auf `claude/combat-anim` auf |
| `claude/combat-anim` | `bef821e` | Kampfanimation per Code, enthält `claude/ui-npc` |
| `claude/assets-npc-dark` | `13317ec` | NPC-Figuren und Deko, in `claude/ui-npc` enthalten |
| `claude/assets-interior-w7-spike` | `03384d0` | Wand, Bogen, Leuchte je Biom, Mock-Ansicht (überholt) |

`npc_ferryman` hat seit Paket B einen Dialog (`forest_ferryman`, `docs/story.md`). Wünsche für Notizen und Inschriften: `docs/story-paket-b.md`, Abschnitt „Grafik“.

## Erzeugen mit ElevenLabs

- Flow `yTAZ3DVRywuzw9SqaoAI`; der alte `Fc6ZujyYgOMYfQwN0KEu` (alle früheren Bilder) nimmt mit
  über 200 Knoten keine Starts mehr an („Query rejected by admin query settings“), dann einen neuen
  Flow anlegen. Ablauf: `creative_add_flow_node` → `creative_run_flow_nodes`
  (`generations_count` 1) → `creative_get_flow_run_status` pollen → `download_url` laden.
- Bilder: `gpt-image-2.5-sunburst`, `quality` medium, `resolution` 1K, `background`
  transparent bzw. opaque. Ton: `eleven_text_to_sound_v3`, `prompt_influence` 0.5–0.6,
  höchstens 30 s, Loops mit `loop: true`.
- Preise: Bearbeiten mit Vorlage (`creative_edit_image`) 1:1 = 341. Bild 1:1 = 98, 2:3 = 81, 16:9 = 63, 3:1 = 42; Ton ~1,7 je Sekunde. `estimate_only`
  schätzt Ton etwa dreifach zu hoch.
- **Drei Objekte in ein 3:1-Bild** packen (`split_parts` zerlegt an den Alpha-Lücken).

Prompt-Rahmen, die funktionieren (vollständige Beispiele in `CREDITS.md`):

- Welt: *„Early 1990s VGA painted pixel art, 256-color, semi-realistic hand-painted look of
  classic first-person fantasy RPGs. … crisp pixel edges, no text.“*
- Freigestellt: *„Three separate … in a row with wide empty space between them, not touching …
  Isolated on a fully transparent background, no ground plane, no shadow“*
- Kachel: *„Seamless tileable … seen straight from above (top-down orthographic) … even flat
  lighting, no vignette … tileable left-right and top-bottom“*
- UI/Icons: *„… each element drawn on a 32x32 pixel grid upscaled with big hard square pixels,
  few colors, simple bold shapes … borders plain and uniform, ornaments only in the corners“*
- Porträts: *„Genuine low-resolution pixel art, early 1990s DOS … only 32 by 32 pixels, enlarged
  with nearest neighbor … 12 to 16 flat colors … crude, characterful, a bit grotesque“*. „Painted“
  oder „semi-realistic“ wurde als zu realistisch und zu filmisch abgelehnt.
- Monster, NPC-Figuren, Deko: *„hand-painted VGA fantasy art: airbrushed, semi-realistic, serious
  horror mood … absolutely no black outlines …“*. Der gröbere Pixel-Stil war dem User zu comichaft.
- Ton: *„distant, ominous, realistic, not cartoonish, no music“*

## Pipeline (`tools/assets/`)

`manifest.py` (Liste → `assets/manifest.json`) → `recipes.py` (Rezepte) →
`pipeline.py build <Filter>` → `godot --headless --import`. Ton: `audio_build.py <Filter>`.
Selbst Gezeichnetes: `selfmade.py`. Rezept-Schlüssel: `ai_sprite` (`part`, `fill`, `bright`),
`alpha_tile`, `panorama`, `clouds`, `shore`, `nine` (`margin`, `gain`, `grey`, `fill`,
`without`), `sheet` (`quadrant` 0–3, `bright`, `without`), `painted` (`cell`, `grid`, `rim`, dunkle Palette), `interior` (`surfaces` = Raster, `mute`), `tower` (`tower.py`), `icon` (`cell`, `without`, `thin`, `grid`, `lift`, `foot`), `stone` (`box`, `ramp`, `cuts`, `wrap`), sonst `src` mit `box`, `seam`, `levels`.

UI ändern: bauen, importieren, `godot --headless -s res://scripts/ui/theme_builder_cli.gd`,
Screenshots mit `scenes/ui/dev/ui_screenshots.tscn` unter `xvfb-run`.

## Stolperfallen

- Die KI-Master liegen nur in `build/asset_src/elevenlabs/files/` (gitignored, nicht im Repo).
  In einer frischen Session fehlen sie; die Pipeline überspringt sie dann. Links laufen nach
  ~24 h ab, die Bilder bleiben im Flow abrufbar.
- Nie einen Generate-Call zum Wiederholen neu starten, er kostet erneut.
- Reihenfolge: nach neuen Rezepten erst `manifest.py`, sonst baut die Pipeline nichts.
- Harter Alpha (0/255) ist Pflicht, `test_asset_manifest` prüft es für jede Grafik.
- `test_asset_manifest` verlangt Loops für alles unter `sfx/ambient/`; `loop=true` muss nach
  dem ersten Import in der `.import`-Datei gesetzt werden. Einzelgeräusche: `sfx/random/`.
- Resurrect 64 hat kaum Bronze: Rot/Orange und Oliv per `without` ausschließen.
- Dunkle Motive verschwinden nach der Palette, mit `bright`/`gain` aufhellen.
- Mehrere Asset-Branches stapeln, sonst kollidiert das Manifest.
- Musik wird nicht per KI erzeugt. Anhören kann die Session nichts, das macht der User.
- Tests in 3 Teilen parallel dauern ~35 s (`gut_cmdln.gd -gconfig= -gdir=…,… -gexit`);
  `tests/world` und `tests/water` nicht vergessen.

## Credits

Verbraucht für dieses Projekt: Phase 1 + 4 zusammen 1 165, Porträts 784 (8 Bilder, davon eins
verworfen), Spielrahmen 98, Icons 588, Monster 588 (ersetzt) und 490, NPC und Deko 392,
Innenräume 294 (3 Bilder), Kampfposen 2 387 (7 Bearbeitungen),
Story-Grafiken 98, Effekte und Symbole 392, erster Turm 277 (3 Bilder, das Turmbild ersetzt), Kölner Dom 81, Spielstart 81, Stadt 392 (4 Bilder), Nordpass und Moor 537 (2 Bilder, 1 Bearbeitung), Südbrücke 196 (2 Bilder); dazu die
Serien vor #80. Verbrauch aus den
Einzelpreisen zählen, nicht aus dem Kontostand.

## Nächste Schritte

1. Alles nach `main` nur über die Integrations-Session und mit Freigabe des Users.
2. Boden-Clutter für Keller und Gewölbe liegt bereit, ist aber in keinem Biom eingetragen.
