# Architektur & Konventionen

Godot **4.8** (stabil), GDScript, Renderer **Compatibility** (OpenGL/WebGL2 – Web-Export).
Interne Auflösung **640×360** (seit #72), Stretch `canvas_items` + `fractional` (füllt das Fenster, Text in voller Auflösung, 1280×720 Fenster). Bildschirmaufteilung: [`docs/ui-layout.md`](ui-layout.md).

## Verzeichnisse

```
addons/gut/          GUT 9.7.1 (Unit-Tests) – nicht verändern
assets/              gfx/ sfx/ music/ fonts/ palettes/ shaders/   (Lizenzen: CREDITS.md)
data/                maps/*.json, biomes/*.tres, später classes/, spells/, monsters/, dialogs/ …
docs/                Doku, ADRs (docs/adr/), Bilder (docs/images/) – .gdignore
scenes/              main/ dungeon/ ui/ … (.tscn)
scripts/             core/ dungeon/ render/ debug/ main/ + ein Ordner pro Bereich
tests/               unit/ integration/ + ein Ordner pro Bereich (GUT, Präfix test_)
tools/               Hilfsskripte (Screenshots, Platzhalter-Generator, Test-Runner)
ui/                  Themes, Fonts-Ressourcen (Bereich UI)
```

## Autoloads (Reihenfolge = Ladereihenfolge)

| Name | Datei | Aufgabe | Bereich |
|---|---|---|---|
| `Events` | `scripts/core/events.gd` | Globaler Signal-Bus (bereichsübergreifend) | Engine |
| `SaveSystem` | `scripts/core/save_system.gd` | Slots, JSON, Provider-Registry, Zeitstempel | Engine |
| `Game` | `scripts/core/game.gd` | Karte, Party-Position (`mover`), Modus, Flags, Input-Sperre | Engine |
| `Audio` | `scripts/core/audio.gd` | Musik/Ambient/SFX, Busse | Grafik/Audio |
| `Party` | `scripts/party/party.gd` | Charaktere, Formation, Inventar | Klassen/Party |
| `Spells` | `scripts/spells/spells.gd` | Zauber-DB, Mana, Wirkung | Zauber |
| `Combat` | `scripts/combat/combat.gd` | Kampfablauf | Kampf |
| `Dialog` | `scripts/dialog/dialog.gd` | Dialog-Engine | Dialoge |
| `Quests` | `scripts/dialog/quests.gd` | Quests (im Buch: „Aufgaben“) | Dialoge |
| `Idle` | `scripts/idle/idle.gd` | Ressourcen, Tick, Offline | Idle |
| `Survival` | `scripts/survival/survival.gd` | Fackeln, Dunkelheit, Proviant, Rasten ([`survival.md`](survival.md)) | Überleben |
| `Research` | `scripts/dialog/research.gd` | Forscherbuch: Funde, Fragen, Deutungen ([`story.md`](story.md)) | Dialoge |

Bereichs-Autoloads sind in M0 **Stubs** (registriert, leer). Der zuständige
Bereich füllt sie. Neue Autoloads nur, wenn unvermeidbar – dann in
`project.godot` **am Ende** des `[autoload]`-Blocks anhängen.

## Kern-Klassen

| Klasse | Datei | Zweck |
|---|---|---|
| `Dir` | `scripts/core/dir.gd` | Richtungen N/E/S/W, Vektoren, Drehen, Parsen |
| `DungeonMap` | `scripts/dungeon/dungeon_map.gd` | Zellen, Kanten (Wände/Türen), Entities, Exploration, `visible_cells()` |
| `MapLoader` | `scripts/dungeon/map_loader.gd` | JSON ↔ `DungeonMap`, Validierung (Format: `docs/map-format.md`) |
| `GridMover` | `scripts/dungeon/grid_mover.gd` | Position/Blickrichtung, Bewegungsregeln, Kollision, Automap-Markierung |
| `PlayerController` | `scripts/dungeon/player_controller.gd` | Eingaben → `GridMover`, Tasten-Repeat, `interact()` |
| `DungeonView` | `scripts/render/dungeon_view.gd` | Ego-Renderer (ADR 0001), Szene `scenes/dungeon/dungeon_view.tscn` |
| `BiomeTheme` | `scripts/render/biome_theme.gd` | Texturen + Licht/Nebel/Audio pro Biom (`data/biomes/*.tres`) |
| `DungeonObjects` | `scripts/levels/dungeon_objects.gd` | Türen öffnen, Schilder, Treppen (Bereich Levels erweitert) |
| `MapDebugView`, `DebugOverlay` | `scripts/debug/` | 2D-Draufsicht + Positionsanzeige (F3) |

## Datenfluss

```
Input ──> PlayerController ──> Game.mover (GridMover) ──signals──> Game ──> Events
                                                                         │
     Events.player_moved / player_turned / edge_changed / map_loaded ────┤
                                                                         ├─> DungeonView (rendert neu, ohne Tween)
                                                                         ├─> UI (Automap, Kompass, Log)
                                                                         └─> Levels (cell_entered → Trigger, Fallen, Treppen)
Events.interact_requested ──> DungeonObjects (Türen, Hebel …)
Events.encounter_triggered ──> Combat ──> combat_started / combat_ended
Events.dialog_requested ──> Dialog
```

- **Keine Tweens bei Bewegung.** Position/Blick ändern sich in einem Frame;
  der Renderer setzt nur die Kamera neu. Idle-Animationen (Fackel-Flackern,
  2-Frame-Gegner) sind erlaubt.
- `Game.mode` (`MENU`, `EXPLORE`, `COMBAT`, `DIALOG`, `IDLE`, `CUTSCENE`) steuert,
  wer Eingaben bekommt; zusätzlich `Game.push_input_block(reason)` / `pop_input_block`.
- Zustandsänderungen an der Karte immer über `Game.set_edge()` (emittiert
  `edge_changed`) bzw. nach Entity-Änderungen `Events.entity_changed.emit(id)`.

## Renderer-Schnittstelle

```gdscript
view.set_map(map)               # Geometrie bauen, Biom aus map.biome
view.set_biome(theme)           # Tileset/Atmosphäre wechseln
view.set_view(pos, facing)      # Kamera setzen (sofort)
view.rebuild()                  # nach Kartenänderung
view.set_actor(id, cell, tex)   # dynamischer Gegner/NPC als Billboard
view.remove_actor(id); view.clear_actors()
view.palette_enabled = true     # Palette-Shader (Fremd-Assets angleichen)
```

`follow_game = true` (Standard): der View hört selbst auf den Events-Bus.
Die Auflösung des 3D-Bildes = Größe des Controls in Basis-Pixeln (z. B. 320×200).

## Savegames

`SaveSystem.register_provider(key, obj)`; `obj` implementiert
`save_data() -> Dictionary` und `load_data(data: Dictionary)`. Datei:
`user://saves/slot_<n>.json` mit `timestamp` (Unix) für Offline-Fortschritt
(`SaveSystem.seconds_since_save()`). Beim Laden kommt `game` zuerst.

## Daten-Schnittstellen zwischen Bereichen

Siehe [`docs/interfaces.md`](interfaces.md) – Minimalverträge (Charakter,
Item, Monster, Zauber, Dialog), gegen die alle Bereiche programmieren können,
bevor die eigentliche Implementierung fertig ist.

## Code-Konventionen

- GDScript mit statischen Typen, Tabs, `gdformat` (Zeilenlänge 100) und
  `gdlint` (Konfiguration `gdlintrc`) müssen sauber sein.
- Klassen `PascalCase` (`class_name` nur für wiederverwendete Typen),
  Dateien/Funktionen/Variablen `snake_case`, Konstanten `UPPER_CASE`,
  private Member mit `_`.
- Kommentare/Doku-Kommentare (`##`) und Spieltexte auf **Deutsch**,
  Bezeichner englisch.
- Datengetrieben: Inhalte (Karten, Klassen, Zauber, Monster, Dialoge) als JSON
  oder `.tres` unter `data/`, nicht hart im Code.
- Keine Szenen anderer Bereiche umbauen – stattdessen instanziieren.
- Signale bereichsübergreifend über `Events`, bereichsintern im eigenen Autoload.

## Tests & CI

Godot-Installation (URL, Version, Befehle): siehe `CLAUDE.md`, Abschnitt „Godot installieren“.

- `tools/run_tests.sh` – Import + alle GUT-Tests headless (`.gutconfig.json`).
- Lint: `gdlint scripts tests tools`, `gdformat --check scripts tests tools`.
- GitHub Actions: `.github/workflows/ci.yml` (Lint, Tests, Exporte Linux/Windows/Web
  als Artefakte auf `main`/manuell).
- Screenshots mit echtem Rendering: `xvfb-run … godot --rendering-driver opengl3 res://tools/screenshot.tscn -- --out=docs/images`.

## Parallele Arbeit (Bereiche & Besitz)

| Bereich | Branch | Eigene Verzeichnisse | Issues |
|---|---|---|---|
| Engine / Integration | `main` (früher `claude/m0-fundament`, `claude/integration`) | `scripts/{core,dungeon,render,debug,main}`, `scenes/{main,dungeon}`, `tests/{unit,integration}` | #1–#7, #60–#61 |
| Grafik & Audio | `claude/grafik-audio` | `assets/`, `data/biomes/`, `tools/assets/`, `CREDITS.md`, `docs/style-guide.md`, `docs/assets.md`, `tests/graphics/` | #9–#16 |
| UI | `claude/ui` | `scripts/ui/`, `scenes/ui/`, `ui/`, `scripts/main/`, `scenes/main/` (Spielablauf/Menüs), `tests/ui/` | #17–#23 |
| Klassen & Party | `claude/klassen-party` | `scripts/party/`, `scenes/party/` (Charakter-Generator #31), `data/classes/`, `data/items/`, `tests/party/` | #24–#31 |
| Kampf | `claude/kampf` | `scripts/combat/`, `scenes/combat/`, `data/monsters/`, `data/encounters/`, `data/combat/`, `docs/combat.md`, `tests/combat/` | #32–#39 |
| Zauber | `claude/zauber` | `scripts/spells/`, `scenes/spells/`, `data/spells/`, `tests/spells/` | #40–#44 |
| Dialoge & Story | `claude/dialoge` | `scripts/dialog/`, `scenes/dialog/`, `data/dialogs/`, `data/quests/`, `docs/story.md`, `tests/dialog/` | #45–#49 |
| Levels & Objekte | `claude/levels` | `scripts/levels/`, `scenes/levels/`, `data/maps/` (außer `test_16.json`), `docs/level-design.md`, `tools/maps/`, `tests/levels/` | #4, #50–#55 |
| Idle | `claude/idle` | `scripts/idle/`, `data/idle/`, `docs/idle-design.md`, `tests/idle/` | #56–#59 |

Bereichslogik, die im Spiel „mitlaufen“ muss (Begegnungen, NPC-Interaktion,
Idle-Tick …), hängt am **eigenen Autoload** und hört auf `Events` – keine Nodes
in fremde Szenen (z. B. `main.tscn`) einbauen. Zuständigkeiten bei Entities:
`npc` → Dialoge, `monster_spawn`/`encounter_zone` → Kampf, alle übrigen → Levels.
Die `DungeonView` findet man mit `DungeonView.find_in(get_tree())`.

Gemeinsame Dateien (`project.godot`, `scripts/core/events.gd`,
`docs/interfaces.md`, `README.md`) nur **minimal** und **anhängend** ändern.
Abhängigkeiten zu anderen Bereichen: gegen `docs/interfaces.md` programmieren,
fehlende Teile als Stub/Mock im **eigenen** Verzeichnis anlegen.
