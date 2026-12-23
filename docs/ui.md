# Oberfläche (Bereich UI, #17–#23)

640×360 Pixel (seit #72, vorher 480×270), füllt das Fenster (Stretch `canvas_items`), Theme `ui/theme.tres` (erzeugt von
`UiThemeBuilder`, neu bauen: `godot --headless -s res://scripts/ui/theme_builder_cli.gd`).
Farben aus Resurrect 64 (`UiPalette`). Schrift: **Alegreya** SemiBold 12 px
(Zeilenhöhe per `FontVariation` auf 12 px gekürzt) für Fließtext, ExtraBold 15 px
für Fenstertitel (`UiWidgets.heading`). Fehlen sie,
fällt das Theme auf den Godot-Standardfont 8 px zurück (`UiThemeBuilder.base_size()`).
UI-Sounds über `Audio.ui()` (Klick, Fenster auf/zu, Bestätigen, Fehler, Stufenaufstieg).

Texturen, die nur in `_draw()` benutzt werden, cacht die UI (`UiData.item_icon`,
`UiThemeBuilder.heading_font`) – ohne Referenz gibt Godot sie nach dem Zeichnen frei
und es erscheint ein weißes Rechteck.

![Hauptlayout](images/ui_layout.png)

Rahmen im Wizardry-7-Stil (#72), Maße und Modi: [`docs/ui-layout.md`](ui-layout.md).

## Aufbau

| Datei | Inhalt |
|---|---|
| `scenes/main/main.tscn` + `scripts/main/main.gd` | Spielablauf: Titel → Party-Erstellung → Spiel; `Menus`-CanvasLayer mit `UiScreenHost` |
| `scenes/ui/game_layout.tscn` (`GameLayout`) | Rahmen: `UiTopBar` mit Kompass (120,4, 400×28), darunter `DungeonView` 400×218 (120,36), Party-Panels links/rechts (`UiPartyBar`), unterer Rand `UiBottomBar` (Controls: Mini-Map, Log, Pfeilkreuz/Kampfleiste, Aktionen · Text: Dialog-Box), `OverlayHost` (Journal), `Screens` (Fenster in der Mitte) |
| `scenes/ui/*.tscn` | Fenster (je eine Wurzel + Skript aus `scripts/ui/screens/`) |
| `scripts/ui/hud/` | Party-Slot/-Panels, unterer Rand (`bottom_bar.gd`), Kompass, Log, Automap-Ansicht, Kartennotizen |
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
| Textbox (#23, veraltet) | – (API) | `textbox.tscn`; im Spiel stattdessen Text-Modus des unteren Rands |
| Zauberbuch | B | `spellbook_screen.tscn` (rahmt `scenes/spells/spell_menu.tscn`) |
| Forscherbuch | J / Pausemenü | `scenes/dialog/journal.tscn` (Bereich Dialoge) |
| Game-Over | `Events.party_wiped` | `game_over_screen.tscn` |

Schnellspeichern F5 / Schnellladen F9 (Platz 1), Autosave (Platz 0) beim
Ebenenwechsel. Offene Fenster setzen `Game.push_input_block("ui_<Name>")`;
Esc schließt das oberste. Fenster öffnen nur in `EXPLORE`/`IDLE`, Pause immer.
Im Spiel liegen alle Fenster in der **Mitte** (`UiScreenHost.content_rect` = 400×250,
`UiScreen.fit_to()`); Party-Panels und unterer Rand bleiben sichtbar (#72).

| Inventar | Charakter | Level-Up |
|---|---|---|
| ![](images/ui_inventory.png) | ![](images/ui_character.png) | ![](images/ui_level_up.png) |
| **Karte** | **Basis** | **Willkommen zurück** |
| ![](images/ui_automap.png) | ![](images/ui_idle.png) | ![](images/ui_offline_report.png) |
| **Titel** | **Pause** | **Optionen** |
| ![](images/ui_title.png) | ![](images/ui_pause.png) | ![](images/ui_options.png) |
| **Dialog (Text-Modus)** | **Flavor-Text** | **Kampf** |
| ![](images/ui_dialog.png) | ![](images/ui_flavor.png) | ![](images/ui_combat.png) |
| **Forscherbuch** | **Hoher Kontrast** | **Zauberbuch** |
| ![](images/ui_journal.png) | ![](images/ui_contrast.png) | ![](images/ui_spellbook.png) |

## Spielablauf (#21)

- Als Hauptszene zeigt `main.tscn` den Titel. Eingebettet (Tests, Tools) oder mit
  `godot -- --skip-menu` startet sofort ein Spiel mit Standard-Party.
- „Neues Spiel“ instanziert `scenes/party/character_creation.tscn` (#31), sobald es
  sie gibt, und wartet auf eines der Signale `finished`/`party_created`/`completed`/
  `confirmed`/`done` (Abbruch: `cancelled`/`back`); der Generator ruft selbst
  `Party.start_new_party()`. Ohne Generator: Platzhalter mit Preset-Party „classic“.
- Laden setzt nach `Events.game_loaded` den Modus `EXPLORE` und blendet das HUD ein.

## Andere Bereiche einhängen

- **Kampf-UI (#38)**: `scenes/combat/combat_ui.tscn` liegt im `FullOverlay`; das Layout setzt
  `view_rect` (Mitte), `menu_rect`/`log_rect` (unterer Rand: Befehle links, Log rechts) und
  `party_rect_for` (Kampf-Feld unter Portrait/Name im Party-Slot). Der untere Rand wechselt
  in den Modus `COMBAT`; der handelnde Charakter hat einen goldenen Rahmen.
- **Dialog-Box (#46)**: hängt im Text-Modus des unteren Rands (`%TextHost`, 632×98);
  `UiBottomBar` schaltet über `Events.dialog_started`/`dialog_ended` um. Hinweise beim
  Benutzen (Schild, Truhe, verschlossene Tür) kommen über `Events.flavor_text` →
  `Dialog.show_text`; Anlaufen und Routine bleiben im Log.
- **Forscherbuch (#47)**: im `OverlayHost` (Mitte), Papierseite `ui/book_page.png`, bei
  hohem Kontrast Weiß auf Schwarz. Kein Intro nach der Party-Erstellung.
- **Zauberbuch**: `scenes/spells/spell_menu.tscn` (`SpellMenu`), Taste B.
- **Level-Up**: `Party.character_leveled_up` öffnet den Dialog, sobald wieder erkundet wird.
- **Auto-Kampf (#39)**: Preset je Charakter im Charakterbogen (`Combat.set_auto_rules`).
- **Game-Over**: bei `Events.party_wiped` und bei `combat_ended` mit `"defeat"`.
- Optionale Methoden, die die UI nutzt: [`docs/interfaces.md`](interfaces.md#ui-erwartungen-optional-besitz-ui--nachtrag-v01).

## Barrierefreiheit & Optionen (#21, #23)

Lautstärke je Bus (`Audio.set_bus_volume`), Paletten-Filter (`DungeonView.palette_enabled`),
Fenstergröße 1×–3× (640×360 … 1920×1080) / Vollbild, hoher Kontrast (Theme wird zur Laufzeit umgefärbt,
eigene Zeichnungen über Gruppe `ui_redraw`), große Schrift (Gruppe `ui_text_size`),
Textgeschwindigkeit, Sprache (DE; EN vorbereitet), Tastenbelegung.
Eingabe-Hinweise zeigen Tasten aus der InputMap und wechseln bei Gamepad-Eingabe auf
Gamepad-Namen; grafische Prompts (z. B. Kenney Input Prompts, CC0) können später
als Icons ergänzt werden.

## Eigene Musik (#73)

Optionen → **Musik**: Spieler wählen eigene Audiodateien (OGG, MP3, WAV), im Web
über die Datei-Auswahl des Browsers, auf dem Desktop Dateien oder einen ganzen Ordner.
„Eigene Musik statt Spielmusik“ schaltet um, dazu „Zufällige Reihenfolge“, „Weiter“
und „Leeren“. Wiedergabe über `Audio.playlist` (`MusicPlaylist`,
`scripts/core/music_playlist.gd`) auf dem Bus **Music**; Lautstärke und Stumm wie
bei der Spielmusik (Seite Audio). Ist die Liste aktiv, schweigt die Spielmusik
(Biom/Kampf). Wechsel werden gemerkt und laufen nach dem Abschalten weiter.
Ohne eigene Liste läuft die CC0-Spielmusik aus `assets/music/` (Credits in `CREDITS.md`).
Es kommen keine Spielerdateien ins Repo. Desktop speichert die Pfade in
`user://playlist.cfg`; im Web gilt die Auswahl bis zum Neuladen der Seite.
Tests: `tests/graphics/test_music_playlist.gd`.

## Screenshots erzeugen

```bash
xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 \
    res://scenes/ui/dev/ui_screenshots.tscn -- --out=docs/images [--only=layout,inventory]
```
