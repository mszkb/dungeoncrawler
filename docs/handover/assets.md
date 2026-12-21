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
| 2 Porträts (#80) | nicht begonnen, zuerst Testbild (eine Klasse, vier Rassen als 2×2) |
| 3 Icons, Monster, NPCs, Deko (#80) | nicht begonnen, nach Phase 2 |
| Innenraum-Serie Keller/Gewölbe | nur Spike, Serie wartet auf Freigabe des Users |

## Offene Branches

| Branch | Commit | Inhalt |
|---|---|---|
| `claude/assets-water` | `3cac907` | Wasser-Assets, von `main`, CI grün |
| `claude/assets-ui` | dieser Branch | UI-Texturen, Titelbild, dieses Protokoll; auf `claude/ui-skin` + Wasser |
| `claude/assets-ui-wired` | auf `claude/assets-ui` | `skin.tres` und Theme gefüllt, Screenshots; CI rot (s. u.) |
| `claude/assets-interior-w7-spike` | `03384d0` | Wand, Bogen, Leuchte je Biom, Mock-Ansicht |

`assets-ui-wired` braucht Anpassungen im UI-Code (Integrations-Session ist informiert):
zwei Tests setzen einen leeren Skin voraus (`test_ui_skin`, `test_widgets`), das
Automap-Fenster wird 10 px zu hoch (Innenabstand = 9-Slice-Rand), der Goldrahmen des
aktiven Charakters im Kampf entfällt, `title_bg.png` ist nicht eingebunden.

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
- Ton: *„distant, ominous, realistic, not cartoonish, no music“*

## Pipeline (`tools/assets/`)

`manifest.py` (Liste → `assets/manifest.json`) → `recipes.py` (Rezepte) →
`pipeline.py build <Filter>` → `godot --headless --import`. Ton: `audio_build.py <Filter>`.
Selbst Gezeichnetes: `selfmade.py`. Rezept-Schlüssel: `ai_sprite` (`part`, `fill`, `bright`),
`alpha_tile`, `panorama`, `clouds`, `shore`, `nine` (`margin`, `gain`, `grey`, `fill`,
`without`), sonst `src` mit `box`, `seam`, `levels`.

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

Kontostand 14 246 von 203 115. Phase 1 + 4 zusammen 1 165. Zweimal lag der Kontostand
~190 über der Summe der Einzelpreise (ungeklärt), bei der letzten Serie stimmte er genau.
Schätzung offen: Porträts ~690, Phase 3 ~1 820, Innenraum ~3 000–3 500.

## Nächste Schritte

1. UI-Code anpassen lassen, dann `assets-ui-wired` grün bekommen; `main` nur mit
   ausdrücklicher Freigabe des Users.
2. Porträts: 64×64-Master, bisherige Dateinamen `assets/gfx/portraits/<id>.png`, der
   Party-Slot skaliert auf 32. Testbild zeigen, dann Serie (16 Party, 12 NPC).
3. Phase 3 mit einem Icon-Testbild beginnen (Lesbarkeit bei 16 px).
