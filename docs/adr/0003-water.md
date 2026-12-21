# ADR 0003: Wasser als Terrain (#81) – Entwurf

Status: **Vorschlag**, noch nicht umgesetzt (Freigabe durch den Projektinhaber ausstehend).

## Ziel

Wasser als natürliche Grenze in der Welt (See, Fluss, Kanal im Keller). Es bleibt
unpassierbar, bis die Party schwimmen kann oder ein Boot hat.

## Entscheidung (Vorschlag)

### Karte und Engine

- **Neue Zellentypen** in `DungeonMap.Cell`:

  | Typ | Zeichen | Verhalten |
  |---|---|---|
  | `WATER_DEEP` | `~` | blockiert ohne Freischaltung |
  | `WATER_SHALLOW` | `;` | begehbar, Platschen und Tag `terrain:shallow` |

  Beide sind *nicht* massiv. Die Sicht geht über das Wasser, und es stehen keine Bäume darauf.
- **`GridMover.block_reason()`** liefert `"water"`, wenn das Ziel tiefes Wasser ist und
  `traverse_check.call("water")` false ergibt. Analog zu `blocker_check` ist das eine
  Callable, die `Game` setzt.
- **Hooks für die Freischaltung**: `Party.can_traverse("water")` ist wahr bei
  Fähigkeit `swim` (Skill #79) **oder** Item mit `"traverse": ["water"]` (z. B. `boat`) im
  Inventar. Die Inhalte folgen später; bis dahin ist es immer false.
- **Hinweis beim Anlaufen** (Log, wie bei Wänden): „Tiefes Wasser. Ohne Boot oder
  Schwimmkunst kommt ihr hier nicht weiter.“
- **Tags:** `World.local_tags()` liefert `terrain:water`, wenn Wasser angrenzt, und
  `terrain:shallow`, wenn die Party im Flachwasser steht. Der Kampf übernimmt sie
  zusätzlich zu Zeit und Wetter (#78). Regeln z. B.: Blitz +20 % im Flachwasser, Feuer −10 %
  am Ufer.
- **Validator, Automap, Minimap, Idle-Auto-Erkundung:**
  - Tiefes Wasser gilt für die Wegsuche als blockiert, außer die Party darf hinein.
  - Die Karte färbt Wasser blau.
  - Der Validator prüft, dass jedes Wasserstück an Land grenzt.
- `docs/map-format.md` bekommt die neuen Zeichen.

### Renderer (nur additiv)

- **Wasserfläche:** Quad auf Bodenhöhe −0,05 mit `water.gdshader`:
  - Nahtlose Wasser-Textur mit langsam wanderndem UV. Das ist ein Umgebungs-Effekt,
    erlaubt; die Party bewegt sich weiterhin ohne Animation.
  - Ein Spiegelanteil mischt zur Himmelsfarbe der Tageszeit (`atmosphere().sky_bottom`).
  - Licht und Nebel in Stufen wie `dungeon_surface`.
  - Bei Regen Ringe (Rauschen), bei Schnee matter und heller.
- **Ufer:** Overlay-Streifen mit Alpha auf den Landzellen entlang der Wasserkante, je Seite
  gedreht. So entsteht keine harte Kante, ähnlich wie die Bodenflecken in `open_floor`.
- **Clutter am Wasser:** Schilf und Steine nur auf Uferzellen (`shore_clutter_sprites`).
- **Audio:** Wasser-Loop leise, sobald Wasser im Umkreis von 2 Feldern ist. Platschen beim
  Schritt ins Flachwasser.

### Demo

Ein Wald-Abschnitt (neue Karte oder Erweiterung des Düsterwalds) mit See und Fluss als
Barriere. Darin eine Furt (Flachwasser) und ein sichtbares, noch nicht erreichbares Ufer
mit Truhe als Anreiz. Ein Fährmann-NPC kann auf das spätere Boot hinweisen (Text).

## Grafik-Bedarf (Assets-Session)

| Datei | Maße | Hinweise |
|---|---|---|
| `water/water_1..2.png` | 128×128 | deckend, nahtlos, hell, ohne Nebel; 2 Varianten zum Mischen |
| `water/shallow.png` | 128×128 | Alpha mit durchscheinendem Grund, nahtlos |
| `water/shore_n.png` | 128×32 | Alpha, Wasserseite oben; wird für O/S/W gedreht |
| `water/shore_corner.png` | 32×32 | Alpha (optional) |
| `clutter/reeds_1..3`, `clutter/water_stones_1..3` | 64×64 | Alpha, Anker unten mittig |
| `icons/items/boat.png` | 24×24 | Inventar-Icon |
| `sfx/ambient/water_lake.ogg`, `sfx/splash_1..2.ogg` | – | Loop 20–30 s bzw. kurz |

## Aufwand (grob)

| Teil | Aufwand |
|---|---|
| Engine: Zellen, Mover, Loader/Validator, Hooks, Tags, Doku | klein–mittel |
| Renderer: Wasser-Shader, Ufer-Overlays, Clutter, Wetter/Zeit | mittel |
| Automap/Minimap/Wegsuche | klein |
| Audio | klein |
| Demo-Karte inkl. Texte | klein–mittel |
| Tests, Screenshots, Web-Messung | klein |

Gesamt etwa so groß wie Wald-W7 (v0.4.0). Reihenfolge: Engine + Platzhalter-Optik, dann
Assets, dann Demo-Karte. Jeder Schritt bekommt einen eigenen Branch, veröffentlicht wird
nach Freigabe.
