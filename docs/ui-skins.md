
## Umsetzung Schritt 1 (Vorarbeit, Branch `claude/ui-skin`)

- `UiSkin` (`scripts/ui/ui_skin.gd`, Daten `data/ui/skin.tres`, noch ohne Texturen).
  `style_for(key)` liefert eine 9-Slice-`StyleBoxTexture` mit dem Rand `<key>_margin`.
- `UiThemeBuilder._apply_variations()` legt die Typvarianten an: `WindowFrame`,
  `TitleBar`, `ViewFrame`, `BottomFrame`, `LogFrame`, `DialogBox`, `PortraitFrame`,
  `SlotFrame`, `CombatPanel`, `CombatPanelSolid`, `CombatPanelActive`. Ohne Skin-Textur
  bleiben die bisherigen Farben, bei Hohem Kontrast werden nie Texturen genutzt. Mit Skin
  bekommen auch Buttons, Panels und LineEdit Texturen.
- Umgestellt sind Dialog-Box und Journal (keine eigenen StyleBoxen mehr), Kampf-Panels
  (`CombatUiWidgets.panel(…, variation)`, aktiver Charakter über `CombatPanelActive`),
  die Rahmen des Spielrahmens, Fenster (`make_window`) und Party-Slots (`SlotFrame`).
- Das Dialog-Portrait ist 64 px groß (64er-Master). Der Party-Slot skaliert auf 32 px.
- Die Assets-Session muss Texturen nur in `data/ui/skin.tres` eintragen und
  `godot --headless -s res://scripts/ui/theme_builder_cli.gd` ausführen; Code ist nicht nötig.

Tests: `tests/ui/test_ui_skin.gd`.
