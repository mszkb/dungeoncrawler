# Oberfläche (Bereich UI, #17–#23)

480×270 Pixel, Integer-Skalierung, Theme `ui/theme.tres` (erzeugt von
`UiThemeBuilder`, neu bauen: `godot --headless -s res://scripts/ui/theme_builder_cli.gd`).
Farben aus Resurrect 64 (`UiPalette`). Schrift: **Pixelzone** 16 px (Versalhöhe 8 px,
Zeilenhöhe per `FontVariation` auf 12 px gekürzt) für Fließtext, **PublicPixel** 8 px
für Fenstertitel (`UiWidgets.heading`); beide CC0 von Grafik & Audio. Fehlen sie,
fällt das Theme auf den Godot-Standardfont 8 px zurück (`UiThemeBuilder.base_size()`).
UI-Sounds über `Audio.ui()` (Klick, Fenster auf/zu, Bestätigen, Fehler, Stufenaufstieg).

Texturen, die nur in `_draw()` benutzt werden, cacht die UI (`UiData.item_icon`,
`UiThemeBuilder.heading_font`) – ohne Referenz gibt Godot sie nach dem Zeichnen frei
und es erscheint ein weißes Rechteck.

![Hauptlayout](images/ui_layout.png)

## Aufbau

| Datei | Inhalt |
|---|---|
| `scenes/main/main.tscn` + `scripts/main/main.gd` | Spielablauf: Titel → Party-Erstellung → Spiel; `Menus`-CanvasLayer mit `UiScreenHost` |
| `scenes/ui/game_layout.tscn` (`GameLayout`) | HUD: `DungeonView` 320×200 (6,6), Log, Party-Leiste, Mini-Map, Pfeilkreuz/Kampfleiste, Kompass, Aktionsleiste, `OverlayHost`, `Screens` |
| `scenes/ui/*.tscn` | Fenster (je eine Wurzel + Skript aus `scripts/ui/screens/`) |
| `scripts/ui/hud/` | Party-Slot/-Leiste, Kompass, Log, Automap-Ansicht, Kartennotizen |
| `scripts/ui/widgets/` | `UiScreen`, `UiButton`, `UiTooltip`, `UiTypewriter`, `UiConfirm`, `UiItemSlot`, `UiIcons`, `UiInputHints`, `UiWidgets` |
| `scripts/ui/ui_data.gd` | Zugriff auf Party/Items/Idle mit Mocks (`scripts/ui/mocks/`) |
| `scripts/ui/inventory_logic.gd` | Ausrüsten/Ablegen/Benutzen/Verkaufen |
| `scripts/ui/ui_settings.gd` | Optionen in `user://settings.cfg` |
| `scenes/ui/dev/ui_screenshots.tscn` | Screenshots dieser Seite (s. u.) |

## Fenster & Tasten

| Fenster | Taste | Szene |
|---|---|---|
| Inventar & Ausrüstung (#18) | I | `inventory_screen.tscn` |
| Charakterbogen (#19) | C / Klick auf Portrait | `character_screen.tscn` |
| Stufenaufstieg (#19) | Button im Charakterbogen | `level_up_dialog.tscn` |
| Karte (#20) | M / Tab | `automap_screen.tscn` |
| Basis (#22) | Aktionsleiste / Titelmenü | `idle_screen.tscn` |
| Willkommen zurück (#22) | `Events.idle_report_ready` | `offline_report.tscn` |
| Pause (#21) | Esc | `pause_menu.tscn` |
| Optionen, Speicherplätze, Credits (#21) | Pause / Titel | `options_screen.tscn`, `save_slots.tscn`, `credits_screen.tscn` |
| Textbox (#23) | – (API) | `textbox.tscn` |
| Zauberbuch | B | `spellbook_screen.tscn` (rahmt `scenes/spells/spell_menu.tscn`) |
| Journal | J / Pausemenü | `scenes/dialog/journal.tscn` (Bereich Dialoge) |
| Game-Over | `Events.party_wiped` | `game_over_screen.tscn` |

Schnellspeichern F5 / Schnellladen F9 (Platz 1), Autosave (Platz 0) beim
Ebenenwechsel. Offene Fenster setzen `Game.push_input_block("ui_<Name>")`;
Esc schließt das oberste. Fenster öffnen nur in `EXPLORE`/`IDLE`, Pause immer.

| Inventar | Charakter | Level-Up |
|---|---|---|
| ![](images/ui_inventory.png) | ![](images/ui_character.png) | ![](images/ui_level_up.png) |
| **Karte** | **Basis** | **Willkommen zurück** |
| ![](images/ui_automap.png) | ![](images/ui_idle.png) | ![](images/ui_offline_report.png) |
| **Titel** | **Pause** | **Optionen** |
| ![](images/ui_title.png) | ![](images/ui_pause.png) | ![](images/ui_options.png) |
| **Textbox** | **Hoher Kontrast** | **Kampfmodus (HUD)** |
| ![](images/ui_textbox.png) | ![](images/ui_contrast.png) | ![](images/ui_combat.png) |

## Spielablauf (#21)

- Als Hauptszene zeigt `main.tscn` den Titel. Eingebettet (Tests, Tools) oder mit
  `godot -- --skip-menu` startet sofort ein Spiel mit Standard-Party.
- „Neues Spiel“ instanziert `scenes/party/character_creation.tscn` (#31), sobald es
  sie gibt, und wartet auf eines der Signale `finished`/`party_created`/`completed`/
  `confirmed`/`done` (Abbruch: `cancelled`/`back`); der Generator ruft selbst
  `Party.start_new_party()`. Ohne Generator: Platzhalter mit Preset-Party „classic“.
- Laden setzt nach `Events.game_loaded` den Modus `EXPLORE` und blendet das HUD ein.

## Andere Bereiche einhängen

- **Kampf-UI (#38)**: `scenes/combat/combat_ui.tscn` liegt im `FullOverlay`; die UI setzt
  `view_rect` (Ego-Ansicht), `party_rect` (Party-Leiste) und `log_rect` (Log) passend zum
  Layout. Sie blendet sich selbst ein; das HUD tauscht das Pfeilkreuz aus.
- **Dialog-Box & Journal (#46/#47)**: liegen im `FullOverlay` (480×270) und blenden sich
  selbst ein; nach der Party-Erstellung startet `Events.dialog_requested("intro", "")`.
- **Zauberbuch**: `scenes/spells/spell_menu.tscn` (`SpellMenu`), Taste B.
- **Level-Up**: `Party.character_leveled_up` öffnet den Dialog, sobald wieder erkundet wird.
- **Auto-Kampf (#39)**: Preset je Charakter im Charakterbogen (`Combat.set_auto_rules`).
- **Game-Over**: bei `Events.party_wiped` und bei `combat_ended` mit `"defeat"`.
- Optionale Methoden, die die UI nutzt: [`docs/interfaces.md`](interfaces.md#ui-erwartungen-optional-besitz-ui--nachtrag-v01).

## Barrierefreiheit & Optionen (#21, #23)

Lautstärke je Bus (`Audio.set_bus_volume`), Paletten-Filter (`DungeonView.palette_enabled`),
Fenstergröße 1×–4× / Vollbild, hoher Kontrast (Theme wird zur Laufzeit umgefärbt,
eigene Zeichnungen über Gruppe `ui_redraw`), große Schrift (Gruppe `ui_text_size`),
Textgeschwindigkeit, Sprache (DE; EN vorbereitet), Tastenbelegung.
Eingabe-Hinweise zeigen Tasten aus der InputMap und wechseln bei Gamepad-Eingabe auf
Gamepad-Namen; grafische Prompts (z. B. Kenney Input Prompts, CC0) können später
als Icons ergänzt werden.

## Screenshots erzeugen

```bash
xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 \
    res://scenes/ui/dev/ui_screenshots.tscn -- --out=docs/images [--only=layout,inventory]
```
