# Steuerung & Debug-Werkzeuge

## Spiel

| Taste | Aktion |
|---|---|
| W / ↑ | vorwärts |
| S / ↓ | rückwärts |
| A / D | Seitenschritt links/rechts |
| Q / ← , E / → | drehen links/rechts |
| Leertaste / F | benutzen: Tür öffnen/schließen, Truhe öffnen, Hebel, NPC ansprechen |
| M / Tab | Karte (Automap, mit Legende) |
| I | Inventar |
| C | Charakterbogen |
| B | Zauberbuch |
| J | Forscherbuch: ←/→ Register, ↑/↓ Zeile, Enter Fund auflegen, 1–4 Deutung wählen, Bild↑/Bild↓ blättern |
| R | rasten: Fenster öffnen, nochmal R oder Enter bestätigt |
| L | Fackel anzünden / löschen |
| Esc | Pause / Menü |
| F5 / F9 | Schnellspeichern / Schnellladen |
| T | Kampf: Auto-Kampf an/aus |

Bildschirm (#72, [`ui-layout.md`](ui-layout.md)): Ego-Ansicht in der Mitte, Party
links (vorne) und rechts (hinten), unten ein gemeinsamer Rand. Dort stehen beim
Erkunden Karte, Log, Pfeilkreuz und Aktionen; bei Dialogen, Schildern und Hinweisen
(Truhe, verschlossene Tür) erscheint dort stattdessen der Text:

| Taste | Text-Modus (unten) |
|---|---|
| Leertaste / F / Enter / Klick | Text ganz zeigen bzw. weiter |
| 1–9, W/S bzw. ↑/↓ + Enter | Antwort wählen |

Im Kampf zeigt der untere Rand links die Befehle, rechts das Kampf-Log.

Das Tempo ist bewusst ruhig (#82): Ein Feldwechsel ist höchstens alle 250 ms möglich,
egal ob per Taste, gehaltener Taste oder Pfeilkreuz. Schnelleres Drücken verfällt.
Drehen ist nicht begrenzt. Werte: `data/world/movement.json`.

Läuft man gegen etwas, erklärt das Log, was im Weg ist und welche Taste hilft
(z. B. „Eine geschlossene Tür. [Leertaste] Öffnen.“, „Eine verschlossene Tür …“).

## Playtest / Debug (Issue #71)

| Taste | Aktion | Verfügbar |
|---|---|---|
| F3 | Debug-Overlay: Build/Commit, Karte, x/y, Blickrichtung, Feld + Kante + Entity vor dir (id, Typ, blocks, Sprite), Modus, fehlende Sprites, 2D-Karte mit Entity-Markern + Legende | immer |
| F4 | **Bug-Info kopieren**: Build, Karte, Position, Entity vor dir, Party, Flags, Quests, letzte Meldungen → Zwischenablage und Dialog zum Markieren | immer |
| F1 | Tastenübersicht | immer |
| F6 | Dev-Cheats: Teleport (`karte x y` oder `x y`), Item geben (`id anzahl`), Unverwundbar, Kämpfe aus, Noclip, Karte aufdecken | nur Debug: Debug-Build, `--debug` oder Web-URL mit `?debug=1` |
| G | **Im Kampf: sofort gewinnen**, auch per Klick auf „[G] Kampf gewinnen“ oben rechts. Erfahrung, Gold, Beute und Aufgaben laufen wie bei einem echten Sieg | nur Debug, wie F6 |

Im Browser schaltest du die Debug-Tasten ein, indem du `/?debug=1` an die Adresse hängst.
Spielstände bleiben dieselben. Ohne den Zusatz ist alles aus.

Cheat-Zustände sind Flags in `Game.flags`: `debug_god`, `debug_no_combat`,
`debug_noclip`. Code: `scripts/debug/debug_tools.gd`, `scripts/debug/debug_overlay.gd`.
Der Build-Commit kommt aus `build_info.json`, das die CI vor dem Export schreibt
(lokal: „dev“).
