# UI-Skins (#80) – Bestandsaufnahme und Plan

Status: **Plan**, noch nicht umgesetzt.

## Wo das Aussehen heute entsteht

| Stelle | Was | Skin-fähig? |
|---|---|---|
| `scripts/ui/theme_builder.gd` (`UiThemeBuilder.apply`) | **Zentrale Stelle:** alle Panels, PanelContainer, Popup, Tooltip, Buttons (4 Zustände + Fokus), LineEdit, ItemList, PopupMenu, ProgressBar, Slider, Checkbox-Icons; erzeugt `ui/theme.tres` | ja, `StyleBoxFlat` → `StyleBoxTexture` (9-Slice) |
| `UiScreen.make_window()` | Fensterrahmen und Titelleiste aller Fenster in der Mitte | ja, über Theme-Typvarianten `WindowFrame`/`TitleBar` |
| `scenes/ui/game_layout.tscn` | `ViewFrame` (Rahmen um die Ego-Ansicht), `BottomFrame`, `LogFrame` (Panels) | ja; ein verzierter Rahmen für die Ansicht wirkt am stärksten |
| `scripts/ui/hud/party_slot.gd` | eigene `_draw()`-Logik: Rahmen, Portrait-Rahmen, Balken | teilweise: Rahmen und Balken als Texturen, Rest bleibt `_draw` |
| `scripts/ui/hud/compass.gd` | eigene `_draw()` | Hintergrund-Textur möglich |
| `scenes/dialog/dialog_box.tscn`, `journal.tscn` | **eigene** `StyleBoxFlat`-Subresources | erst auf Theme-Typvarianten umstellen |
| `scripts/combat/ui/combat_ui_widgets.gd` | **eigene** Panels und Balken | auf Theme-Typvariante `CombatPanel` umstellen |
| `scripts/ui/widgets/ui_icons.gd` | prozedurale Pfeile/Icons der Bewegungs- und Aktionsknöpfe | durch Sprite-Icons ersetzbar (gleiche API) |
| `UiItemSlot` | eigene `_draw()` für Inventarfelder | Slot-Hintergrund als Textur |
| Titelmenü, Charaktererstellung | Deko gezeichnet bzw. Theme | Hintergrundbild und Logo möglich |

## Plan

1. **`UiSkin`-Resource** (`data/ui/skin.tres`): Texturen und 9-Slice-Ränder je Element.
   `UiThemeBuilder` nimmt `StyleBoxTexture`, wenn eine Textur da ist, sonst wie bisher
   `StyleBoxFlat`. Dadurch bleiben „Hoher Kontrast“ und der Rückfall erhalten.
2. **Theme-Typvarianten** einführen: `WindowFrame`, `TitleBar`, `ViewFrame`, `SlotFrame`,
   `DialogBox`, `CombatPanel`. Die drei Stellen mit eigenen StyleBoxen (Dialog, Journal,
   Kampf) werden darauf umgestellt. Ohne Assets sieht danach alles aus wie heute.
3. Assets einbinden (Assets-Session), Screenshots, Freigabe.

## Asset-Bedarf (9-Slice, Pixelart, Resurrect 64, harte Kanten)

| Element | Größe | 9-Slice-Rand |
|---|---|---|
| Panel/Fenster | 24×24 | 8 |
| Titelleiste | 32×14 | 6 links/rechts |
| Button normal/hover/pressed/disabled | je 24×16 | 6 / 4 |
| Rahmen der Ego-Ansicht (verziert) | 48×48 | 12 |
| Party-Slot-Rahmen | 32×32 | 6 |
| Portrait-Rahmen | 40×40 | 4 |
| Inventar-Slot | 24×24 | – |
| Eingabefeld, Liste | 16×16 | 4 |
| Balken TP/MP (Hintergrund und Füllung) | 16×6 | 2 |
| Bewegungs-/Aktions-Icons | 16×16 | – |
| Kompass-Hintergrund | 84×40 | – |

**Portraits:** heute 32×32 (Party-Slot) und 48 px (Dialog, ganzzahlig skaliert).
Vorschlag: Portraits in **64×64** erzeugen und daraus 32×32 nach unten skalieren (Party);
den Dialog-Portraitrahmen auf 64 px vergrößern (der untere Rand hat 98 px Höhe).
