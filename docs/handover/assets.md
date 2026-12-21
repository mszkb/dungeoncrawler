# Übergabe: Assets-Session (Grafik und Ton)

Stand 2026-12-21. Für eine frische Session, die Assets für #80/#81 oder Neues übernimmt.
Regeln stehen in `CLAUDE.md`, Verträge in `docs/assets.md`, `docs/ui-skins.md` (Branch
`claude/ui-skin`) und `docs/adr/0003-water.md` (Branch `claude/plans-water-ui`).

## Stand der Phasen

| Phase | Stand |
|---|---|
| Wald W7, Clutter, Himmel, Wetter, Umgebungsgeräusche | auf `main` |
| 1 UI (#80) | Serie fertig, Stil vom User abgenommen; noch nicht auf `main` |
| 4 Wasser (#81) | Serie fertig, Stil abgenommen; noch nicht auf `main` |
| 2 Porträts (#80) | Serie fertig (16 Party, 12 NPC), Stil vom User gewählt; noch nicht auf `main` |
| 3 Icons, Monster, NPCs, Deko (#80) | nicht begonnen, nach Phase 2 |
| Innenraum-Serie Keller/Gewölbe | nur Spike, Serie wartet auf Freigabe des Users |

## Offene Branches

| Branch | Commit | Inhalt |
|---|---|---|
| `claude/assets-water` | `3cac907` | Wasser-Assets, von `main`, CI grün |
| `claude/assets-ui-active` | `d566562` | UI-Texturen, Skin und Theme eingebunden, Wasser; CI grün, enthält die älteren `assets-ui`-Branches |
| `claude/assets-portraits` | `917ce9c` | Porträts, auf `assets-ui-active`; in `claude/ui-frame` enthalten |
| `claude/assets-ui-frame` | dieser Branch | Säule und Steingrund für den Spielrahmen (vom User gewählt), auf `claude/ui-frame` |
| `claude/assets-interior-w7-spike` | `03384d0` | Wand, Bogen, Leuchte je Biom, Mock-Ansicht |

Offen: `npc_ferryman` hat noch keinen Dialog.

## Erzeugen mit ElevenLabs

- Flow `Fc6ZujyYgOMYfQwN0KEu`. Ablauf: `creative_add_flow_node` → `creative_run_flow_nodes`
  (`generations_count` 1) → `creative_get_flow_run_status` pollen → `download_url` laden.
- Bilder: `gpt-image-2.5-sunburst`, `quality` medium, `resolution` 1K, `background`
  transparent bzw. opaque. Ton: `eleven_text_to_sound_v3`, `prompt_influence` 0.5–0.6,
  höchstens 30 s, Loops mit `loop: true`.
- Preise: Bild 1:1 = 98, 2:3 = 81, 16:9 = 63, 3:1 = 42; Ton ~1,7 je Sekunde. `estimate_only`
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
- Ton: *„distant, ominous, realistic, not cartoonish, no music“*

## Pipeline (`tools/assets/`)

`manifest.py` (Liste → `assets/manifest.json`) → `recipes.py` (Rezepte) →
`pipeline.py build <Filter>` → `godot --headless --import`. Ton: `audio_build.py <Filter>`.
Selbst Gezeichnetes: `selfmade.py`. Rezept-Schlüssel: `ai_sprite` (`part`, `fill`, `bright`),
`alpha_tile`, `panorama`, `clouds`, `shore`, `nine` (`margin`, `gain`, `grey`, `fill`,
`without`), `sheet` (`quadrant` 0–3, `bright`, `without`), `stone` (`box`, `ramp`, `cuts`, `wrap`), sonst `src` mit `box`, `seam`, `levels`.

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
  `tests/world` nicht vergessen.

## Credits

Kontostand 15 318 von 203 115. Phase 1 + 4 zusammen 1 165, Porträts 784 (8 Bilder, davon
eins verworfen), Spielrahmen 98. Dreimal lag der Kontostand ~190 über der Summe der
Einzelpreise, zuletzt nach dem Spielrahmen (ungeklärt); bei den Porträts stimmte er genau.
Schätzung offen: Phase 3 ~1 820, Innenraum ~3 000–3 500.

## Nächste Schritte

1. UI, Wasser und Porträts nach `main`, nur mit ausdrücklicher Freigabe des Users.
2. Phase 3 mit einem Icon-Testbild beginnen (Lesbarkeit bei 16 px).
