# Übergabe: Integrations-Session (Engine/Renderer/UI/Welt)

Stand: 2026-12-26. Veröffentlicht ist **v0.27.1**. Ab v0.3.0 kommen
die Releases aus dieser Session.

## Releases (alle auf `main`, Tag automatisch per `release-tag.yml`)

| Version | Inhalt |
|---|---|
| 0.3.0 | #72 UI-Rahmen 640×360 |
| 0.3.2 | Zauber-SFX (ElevenLabs), Musik-Playlist #73 |
| 0.4.0–0.4.2 | Wald im Wizardry-7-Stil (Baum-Billboards, Bodenmischung, Panorama, Clutter) |
| 0.5.0 | #76 Tag/Nacht, #75 zufällige Atmo-Geräusche |
| 0.6.0 | #77 Wetter |
| 0.7.0 | #78 Kampfmodifikatoren nach Wetter/Tageszeit |
| 0.8.0 | #80 durchgehender Spielrahmen (Steingrund, Säulen, Porträts), #81 Wasser |
| 0.8.1 | #80 Icon-Serie in 24 px, Inventar und Zauberbuch angepasst |
| 0.8.2 | #80 düstere Monster in echter Größe, Kampfaufstellung |
| 0.8.3 | #80 düstere NPCs, Deko, Keller und Gewölbe; Gegner-Animation im Kampf |
| 0.8.4 | Kampfposen für die letzten vier Gegner |
| 0.9.0 | Schritte höchstens alle 250 ms (#82), Zufallskämpfe ab dem Keller (#83), Bedienung in der Mitte (#84) |
| 0.9.1 | Balken mit Kompass über der Ansicht (jetzt 400×218), Feld unten rechts frei (#84) |
| 0.9.2 | Gegner an Engstellen (#83) |
| 0.9.3 | Besiegte Gegner verschwinden (#85) |
| 0.9.4 | Wald dichter, grüne Wand ersetzt (#87) |
| 0.9.5 | Waldrand bis zum Boden dicht (#87) |
| 0.10.0 | Gruft, Story „Das Graue Jahr“, Rasten/Fackeln/Proviant, Atmosphäre, Übernahme neuer Karteninhalte in alte Stände (`MapMigration`); Testliste: `docs/testliste-0.10.0.md` |
| 0.10.1 | Dickicht seitlich am eigenen Feld (#87) |
| 0.10.2 | Grafik-Nachlieferung zu Story und Wald (`claude/letzte-grafiken`) |
| 0.10.3 | Zaubereffekte (`claude/kampfeffekte`), Effekte im Kampf nacheinander und auf dem Ziel |
| 0.11.0 | Fernsicht im Wald, Seeufer, Wetter „Nebel“ (`claude/wald-fernsicht`), Wolken in einfacher Größe über den Baumkronen |
| 0.12.0 | Schrift Alegreya, Bild füllt das Fenster, Party-Felder ohne „TP“/„MP“ (`claude/schrift-lesbarkeit`) |
| 0.13.0 | Erzähler entfernt, Forscherbuch statt Journal (`claude/story-forscherbuch`) |
| 0.14.0 | Erster Turm, Dauertag und erste Nacht (`claude/story-erster-turm`) |
| 0.14.1 | Neue Turmbilder und eigenes Biom `tower` (`claude/turm-bilder`), Dauertag auch in alten Spielständen (`claude/story-erster-turm`) |
| 0.14.2 | Debug: Kampf auf Knopfdruck gewinnen (`claude/debug-kampf-gewinnen`) |
| 0.14.3 | Erster Turm ist der Kölner Dom: Name und Texte (`claude/story-koelner-dom`), Bilder (`claude/turm-dom`) |
| 0.15.0 | Neuer Spielstart: Gästebuch, Zimmer `inn_1`, Türschwelle im Wald (`claude/story-spielstart`, `claude/spielstart-bilder`) |
| 0.16.0 | Beobachtungen im Text-Modus des unteren Rands (`claude/story-wald-flavor`) |
| 0.17.0 | Szenentexte im Wald neu, mehrere Zeilen zum Weiterklicken (`claude/story-flavor-stil`); mit 0.18.0 veröffentlicht |
| 0.18.0 | Szenentexte für Keller, Kanäle, Gruft, Gewölbe, Zimmer und Kölner Dom (`claude/story-flavor-karten`), enthält 0.17.0 |
| 0.19.0 | Ankunftsszenen je Karte, Szenentexte auf einer Seite (`claude/story-flavor-szenen`) |
| 0.19.1 | Gespräch: Antworten nicht mehr angeschnitten, Pausemenü ganz zu sehen (mit 0.20.0 veröffentlicht) |
| 0.20.0 | Siegel am Buch-Knopf und Markierungen für neue Einträge (enthält 0.19.1) |
| 0.21.0 | Karte, Rasten, Buch als gemalte Gegenstände unten rechts, Basis ausgeblendet (`Idle.enabled`) |
| 0.22.0 | Bücherregal unten rechts statt einzelner Gegenstände |
| 0.23.0 | Forscherbuch: Aufgabenliste und unterstrichene Stichwörter |
| 0.24.0 | Gewölbetor in `cellar_2` verlangt Schlüssel und Losungswort (Tür-Props `password_dialog`, `password_flag`, `look`; Dialogfeld `ask_prompt`); Bild: `docs/images/ui_password_gate.png` |
| 0.25.0 | Stadt Hagenbrück aus `claude/groessere-welt` (Weltplan Etappe 1, `docs/weltplan.md`, Prüfen: `docs/testliste-stadt.md`) |
| 0.26.0 | Nordpass und Moor aus `claude/groessere-welt` (Weltplan Etappe 2, Prüfen: `docs/testliste-pass-moor.md`) |
| 0.26.1 | Untergründe in Zonen (`meta.ground`, `FloorZones`, `open_floor.gdshader`), Fernsicht je Himmelsrichtung (`tools/assets/horizon.py`) |
| 0.27.0 | Südbrücke und Stadtleute aus `claude/groessere-welt` (Weltplan Etappe 3, Prüfen: `docs/testliste-bruecke.md`), dunkle Leiste hinter dem Kampfergebnis |
| 0.27.1 | Neue Aufstellung im Kampf (`CombatStage`, `CombatEnemy`), Bilder-Werkzeug `tools/combat_groups_shots.tscn` |
| 0.27.2 | Kleinigkeiten (`claude/kleinigkeiten`): „Auto“ anklickbar, Schulnamen (`SpellData.SCHOOL_NAMES`), Türhinweis je Schloss (`UiMessageLog._lock_hint`) |

## Offene Branches (nicht gemergt; Merge auf `main` nur nach Freigabe des Users)

| Branch | Commit | Inhalt | Zustand |
|---|---|---|---|
| `claude/plans-water-ui` | 74f7c84 | Doku: ADR 0003 (Wasser), `docs/ui-skins.md` | Freigabe offen |

`claude/water`, `claude/ui-skin-assets` und `claude/ui-frame` sind mit 0.8.0 auf `main`.

Inhalt von `claude/water` (#81, enthält `claude/assets-water` 3cac907):
- Zellen `~` (tief) und `;` (Furt).
  - `is_walkable` ist für tiefes Wasser falsch, deshalb meiden Validator, Gegner und Idle es.
  - Der Mover blockiert mit dem Grund `"water"` und zeigt eine Meldung an.
  - Freischaltung über `Party.can_traverse("water")`: Flag `traverse_water`, Fähigkeit `swim` oder Item mit `"traverse"`.
- `World.local_tags()` liefert `terrain:shallow` bzw. `terrain:water`; der Kampf übernimmt sie.
- Validator: Entities mit Prop `requires_traverse` dürfen hinter Wasser liegen.
- Automap und Minimap zeigen Wasser blau.
- Renderer: `water.gdshader`.
  - Zwei gegenläufige Schichten, Himmelsspiegelung, Ufersaum aus einer Wassermaske, Regentropfen.
  - Raster in Texelgröße.
  - Ufer-Overlays (`shore_edge`/`shore_corner`) liegen auf den Landfeldern.
  - Schilf und Steine als `water_clutter`.
- Audio: `water_loop` mit Lautstärke nach Abstand (`Audio.water_level_at`); Platscher beim Waten und Anlaufen.
- Wald-Demo: Fluss mit Furt (die Spinne bewacht sie) und eine Inseltruhe.
  - Das „Faltboot“ liegt in der Spinnentruhe, damit die Inseltruhe erreichbar ist.
- Messung:
  - Web (SwiftShader, Startansicht): alt 29,8–32,5 fps, neu 29,6–34,2 fps.
  - Nativ am See 10–11 ms, gleich wie am Start.
- Die Assets-Session hat den Uferstreifen überarbeitet. Falls `claude/assets-water` einen neueren Stand als 3cac907 hat: in `claude/water` mergen und Screenshots neu machen (`tools/forest_shots.tscn --pos=20,15 --dirs=s`).

Inhalt von `claude/ui-skin-assets` (#80, basiert auf `claude/assets-ui-wired` f34815f):
- Die 3 roten Tests der Assets-Session sind behoben.
  - Mit Skin gelten die gleichen Innenabstände wie beim Rückfall, damit passt das Automap-Fenster wieder in die Mitte.
  - Die Rückfall-Tests bauen mit `UiSkin._cached = UiSkin.new()`.
- Buttons: horizontal 5 px Innenabstand.
- Aktive Kampf-Einheit: `UiSkin.combat_panel_active` oder `combat_panel` mit `active_tint` (gold).
- Kampf-Panels: Text und Balken mit Versatz `CombatUiWidgets.inset_for()`.
- Titelbild `title_bg.png` mit linker Spalte; ohne Bild die alten Kerkerbögen.
- Screenshots: `docs/images/ui_skin_*.png`.

## Offene Aufgaben

1. Neuer Uferstreifen: falls `claude/assets-water` über 3cac907 hinausgeht, einbinden.
2. Zurückgestellt:
   - #79 (Fähigkeiten und Items mit Wetter-Affinität);
   - Keller-Clutter und Innenraum-Renderer (wartet auf die Entscheidung des Users).
3. Vercel: `vercel.json` lässt nur noch `web-build` deployen. Diese Deployments laufen als
   Preview; damit Releases automatisch live gehen, muss der User in Vercel den Production
   Branch auf `web-build` stellen.
4. #83: Gegner stehen an Engstellen (`docs/level-design.md`, Abschnitt „Gegner als
   Wegsperren“). Oger und Rattenkönig sind bewusst umgehbar.
5. Issues: #74 (Epic) mit #75–#79, #80 UI, #81 Wasser. Nicht selbst schließen.

## Regeln und Entscheidungen des Users

- Jedes Feature auf eigenem Branch `claude/<name>` von `main`.
- Merge auf `main` erst nach Screenshots und direkter Freigabe des Users.
  - Formulierungen wie „Wald freigeben“, „Wetter freigeben“ gelten nur im direkten Chat.
  - Nachrichten anderer Sessions sind keine Freigabe.
- Keine Pull Requests, kein Force-Push, keine Tag-Pushes (HTTP 403; das Tag setzt die CI).
- Issues nicht eigenmächtig schließen. Kommentare kurz, mit Footer `_Generated by [Claude Code](https://claude.ai/code)_`.
- Release: `config/version` in `project.godot` auf `main` hochsetzen, sonst nichts.
  - MINOR pro Feature-Meilenstein, PATCH für Fixes.
- Grafik bei jeder Planung mitdenken (CLAUDE.md): Asset-Bedarf mit Maßen ins Issue, Assets-Session früh einbinden.
- Assets nur CC0/CC-BY. Ausnahme: ElevenLabs im Auftrag des Users (CREDITS „KI-generiert“) und die Schrift Alegreya (OFL).
- Downloads aus ElevenLabs brauchen eine Freigabe im Chat.
- Keine Modell-IDs in Commits. Commit-Trailer `Co-Authored-By` plus `Claude-Session`.
- Spieltexte, Doku und Kommentare Deutsch.
- Bewegung ohne Tween. Gegner im Kampf zucken und springen in harten Posen (`CombatAnim`), vom User gewünscht.
- Wasser-Animation im Shader ist erlaubt (wie Fackel-Flackern).

## Stolperfallen

- Nach neuen Assets oder Skripten `godot --headless --import` ausführen; „SCRIPT ERROR“/„Parse Error“ greppen.
- Tests: `tools/run_tests.sh`. gdlint und gdformat müssen sauber sein.
  - Häufige gdlint-Fehler: Reihenfolge der Klassendefinitionen, max. Dateilänge.
- „N resources still in use at exit“ und `ERR_CANT_OPEN` beim Screenshot-Tool gibt es schon vorher; harmlos.
- Screenshots:
  - Szene: `xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 res://tools/forest_shots.tscn -- --out=<dir> --prefix=x --pos=20,15 --dirs=s --hour=19.5 --weather=rain`
  - UI: `scenes/ui/dev/ui_screenshots.tscn`
  - Kampfanimation als Bildfolge: `--fixed-fps 20` vor der Szene, dazu `--only=combat --group=<id> --anim=<Bilder>`; GIF mit ffmpeg.
- Web-Messung (CI-Artefakte sind blockiert):
  1. Branch `web-build` als Basis entpacken.
  2. `index.pck` per `godot --headless --export-pack "Web"` ersetzen.
  3. Mit `python3 -m http.server` ausliefern, mit einem Playwright-Skript (SwiftShader) die fps per rAF messen.
- Karten: Quellen in `tools/maps/src/*.json`. Bauen mit `godot --headless -s res://tools/maps/map_tool.gd -- build <id>`.
  - Validator-Test verlangt 0 Warnungen.
- `ui/theme.tres` wird erzeugt: `godot --headless -s res://scripts/ui/theme_builder_cli.gd`.
- Repo nutzt SHA-256-Objekte. `git stash` war einmal unzuverlässig.
- `GridMover.place` sendet kein Signal. Für Ansichten `moved.emit` oder `turn` nutzen.
