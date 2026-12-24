# UI-Layout im Wizardry-7-Stil (Issue #72)

Fester Bildschirmrahmen statt schwebender Fenster. Grundauflösung **640×360**
(Stretch `canvas_items`: füllt jedes Fenster, Text in voller Auflösung; 1280×720 = ×2 und
1920×1080 = ×3 sind ganzzahlig, dort ist auch die Pixelgrafik ganz gleichmäßig; die alte Basis 480×270 ließ sich nicht ganzzahlig auf 720p
skalieren).

```
 0   4        116 120                         520 524       636 640
 +---+---------+---+---------------------------+---+---------+---+  0
     | Party   |   |   Balken: Kompass         |   | Party   |      4
     | VORNE   |   +---------------------------+   | HINTEN  |     32
     | Slot 1  |   |   DungeonView 400×218     |   | Slot 4  |     36
     | Slot 2  |   |   bzw. Vollbild-Ansicht   |   | Slot 5  |
     | Slot 3  |   |   (Inventar, Karte …)     |   | Slot 6  |
     +---------+   +---------------------------+   +---------+    254
     +---------+   +---------------------------+   +---------+    258
     | Karte   |   | Log, Aktionen + Pfeilkreuz|   | Bücher, |
     | (immer) |   | ODER Text ODER Kampf      |   | Rasten… |
     +---------+   +---------------------------+   +---------+    356
```

**Alles, was man liest oder bedient, liegt in der Mitte** unter bzw. in der Ansicht (#84):
Dialog, Steuerung und Kampfmenü. Außen stehen Anzeigen (Party, Karte); der Kompass
sitzt im Balken über der Ansicht. Unten rechts steht ein Bücherregal
wie in Might and Magic 6/7: Forscherbuch (rot), Karte (grün), Zauberbuch (blau); darunter
Steinknöpfe für Rasten und Menü. Die Basis ist ausgeblendet, solange `Idle.enabled` aus ist.

## Bereiche (Basis-Pixel)

| Bereich | Rechteck (x, y, w, h) | Inhalt |
|---|---|---|
| Party links | 4, 4, 112, 250 | Vorderreihe (row 0), bis 3 Slots à 112×80 |
| Mitte | 120, 4, 400, 250 | Balken und Ansicht bzw. ein Fenster, das beides überdeckt |
| – Balken | 120, 4, 400, 28 | `UiTopBar`: Kompass in der Mitte, links Fackel, rechts Proviant (`UiSurvivalStatus`, je 96 px); darunter 4 px Steg |
| – Ansicht | 120, 36, 400, 218 | `DungeonView` (Ego-Ansicht in echten Pixeln); Blickwinkel 53,4° statt 60°, damit die Sprites ihren Maßstab behalten |
| Party rechts | 524, 4, 112, 250 | Hinterreihe (row 1), bis 3 Slots à 112×80 |
| Unterer Rand | 4, 258, 632, 98 | drei Spalten wie oben |
| – links | 4, 258, 112, 98 | Mini-Map, in jedem Modus |
| – Mitte | 120, 258, 400, 98 | Controls oder Kampf; Text ragt bis y 206 in die Ansicht (400×150) |
| – rechts | 524, 258, 112, 98 | `%BookShelf` (`UiBookShelf`): Bild `assets/gfx/ui/book_niche.png` (112×71), Bände als `UiBookButton` mit eigenem Umriss, darunter Steinknöpfe; in jedem Modus zu sehen, Bände und Rasten nur beim Erkunden anklickbar, das Menü immer |
| Kompass | 216, 4, 208, 28 | Blickrichtung, Ort, Uhrzeit, Icons für Tageszeit und Wetter; in jedem Modus |

Party-Aufteilung: **links = Vorderreihe, rechts = Hinterreihe** (Party max. 6,
vorne max. 3). So ist die Formation direkt sichtbar. Slot: Portrait 44×44, daneben
Name, Klasse und Status, darunter roter Balken (Leben) und blauer (Mana) mit Zahl; Hervorhebung per `UiPartyBar.set_active_member(character)`
(Goldschimmer), im Kampf über das Kampf-Feld (ebenso).

## Gemeinsamer Rahmen

`UiGameFrame` (`scripts/ui/hud/game_frame.gd`) zeichnet ein durchgehendes Gitter aus
Stegen (Stein mit Bronzelippe) und Knoten über alle Bereiche. Die Rechtecke der Tabelle
oben bleiben gleich; der Rahmen füllt die Fugen und überdeckt die Ränder um 2 px, damit
entfallen Einzelrahmen von Ansicht, Slots und Log. Die Teilung unten hängt am Modus:

- Die senkrechten Hauptstege laufen in jedem Modus durch, die Außenspalten ändern sich nie.
- Controls: Querleiste zwischen Log und Tasten (`LOG_ROW`).
- Kampf: Querleiste zwischen Kampf-Log und Befehlen (`COMBAT_ROW`).
- Text: Die Oberkante der Mitte rückt nach oben in die Ansicht (`TEXT_ROW`).

Zwischen den Party-Slots gibt es keine Trennlinien. Dahinter liegt `UiGameGround`:
Steingrund (`UiSkin.frame_ground`, 128×128 gekachelt) und je Spalte eine Säule
(`UiSkin.frame_pillar`, 112×250, rechts gespiegelt); ohne Textur einfarbig.
Fenster in der Mitte (`UiScreen.fit_to`), Forscherbuch, Dialog und Kampf-Felder haben im
Rahmen keinen eigenen Rand (`FrameInset`, `FieldInset`), sondern den Steingrund
(`FrameGround`). Aktiver oder fokussierter Slot: weicher Goldschimmer (`FieldActive`).
Die Gruppenerstellung nutzt denselben Grund mit reinem Außenrahmen (`UiGameFrame.outer_only`).

## Unterer Rand: Modi

`UiBottomBar` (`scripts/ui/hud/bottom_bar.gd`) zeigt genau einen Modus:

- **Controls** (Standard): oben das Kurz-Log (3 Zeilen), darunter das Pfeilkreuz genau
  in der Mitte, links davon Benutzen und Inventar (`action_bar`), rechts Charakter und
  Zauber (`action_bar_right`). Am roten Buch unten rechts sitzt das Siegel
  für neue Einträge (`UiNewsMark`), bis das Buch aufgeschlagen wird.
- **Text**: Portrait links, daneben untereinander Name, Text (Schreibmaschine), Antworten
  und Stichwort-Feld. Lange Texte bekommen mehr Höhe, die Antworten scrollen dann.
  Quellen: Dialoge (`Dialog`), Flavor-Text/Schilder (`Dialog.show_text`),
  Meldungen beim Benutzen (verschlossene Tür, Truhe …), Bestätigungen.
  Während Text angezeigt wird, ist die Bewegung gesperrt (wie bisher bei Dialogen);
  weiter mit Leertaste/F/Enter/Klick, Antworten per Pfeiltasten/Ziffern/Maus.

Hinweise beim Benutzen sendet `DungeonObjects` als `Events.flavor_text`; der untere
Rand zeigt sie über `Dialog.show_text` (nur beim Erkunden). Routine wie „Die Tür
öffnet sich“ bleibt im Log, damit nicht jede Tür das Laufen unterbricht.

Moduswechsel: `UiBottomBar.push_text(owner)` / `pop_text(owner)` – der Text-Modus bleibt,
solange irgendein Besitzer ihn hält (robust gegen verschachtelte Texte). Signal
`mode_changed(mode)`. Der Dialog-Bereich hängt sich über `Events.dialog_started` /
`dialog_ended` ein; Hinweise beim **Anlaufen** (Wand, Tür) bleiben im Kurz-Log,
damit Laufen nicht ständig unterbrochen wird.

## Mitte: Vollbild-Ansichten

Inventar, Charakterbogen, Zauberbuch, Automap, Forscherbuch, Optionen, Basis/Idle,
Level-Up ersetzen Balken und DungeonView in der Mitte (400×250); Party-Panels und
unterer Rand bleiben sichtbar. Schließen mit Esc oder derselben Taste.
Pause-, Speicher- und Game-Over-Menü ebenfalls in der Mitte.
Technik: `UiScreenHost.content_rect` = Mitte; `UiScreen.fit_to(rect)` legt das Fenster
hinein (große `Window`-Panels füllen die Mitte, kleine werden zentriert, Überstand
wird abgeschnitten). Das Forscherbuch hängt im `OverlayHost` (ebenfalls die Mitte).

## Kampf

Gegner in der Mitte (über der DungeonView). Der untere Rand wechselt in den Modus
`COMBAT`: in der Mitte oben das Kampf-Log, darunter das Befehlsmenü (zentriert, 3 Zeilen je Spalte). Die Kampf-Felder der
Charaktere (Name, TP/MP, gewählter Befehl, Treffer-Flash) liegen in den Party-Slots
unter Portrait, Name und Klasse (`CombatUI.party_rect_for` → `GameLayout.combat_party_rect`);
der Charakter, der gerade seinen Befehl bekommt, hat einen Goldschimmer.
Nach dem Kampf kehrt der Controls-Modus zurück.

## Vollbild außerhalb des Rahmens

Hauptmenü und Charaktererstellung bleiben bildschirmfüllend (640×360), im
selben Stil (Palette, Rahmen, Alegreya).

## Umsetzung

| Schritt | Inhalt |
|---|---|
| A | 640×360, Rahmen, Party-Panels links/rechts, unterer Rand mit Controls/Text, Dialog im Text-Modus |
| B | Vollbild-Ansichten in der Mitte; Kampf-UI im Layout |
| C | Screenshots, Doku, Tastenübersicht, Release 0.3.0 |

Tests: `tests/ui/test_bottom_bar.gd` (Moduswechsel, Dialog/Flavor im unteren Rand,
Rückkehr der Controls), `tests/ui/test_center_views.gd` (Fenster in der Mitte,
Forscherbuch, Kampf im Rahmen), `tests/ui/test_game_layout.gd` (Maße, Party-Aufteilung).

![Rahmen](images/ui_layout.png) ![Dialog](images/ui_dialog.png)
![Flavor](images/ui_flavor.png) ![Kampf](images/ui_combat.png)
