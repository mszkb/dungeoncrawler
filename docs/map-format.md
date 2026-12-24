# Map-Format (Issue #3)

Karten liegen als JSON in `data/maps/<id>.json`. JSON ist diff-freundlich, per Hand
editierbar und lässt sich von externen Tools (Tiled-Export, Tabellen, Skripte)
erzeugen. Laden: `MapLoader.load_map("<id>")` → `DungeonMap`.
Prüfen: `MapLoader.last_errors` bzw. Test `test_all_shipped_maps_valid`.

## Koordinaten

- `x` nach Osten, `y` nach Süden (wie Zeilen einer Textdatei), Ursprung oben links.
- Richtungen: `N`, `E` (auch `O`), `S`, `W` bzw. `0..3`.
- Welt (3D): Zelle `(x, y)` liegt bei `X ∈ [x, x+1]`, `Z ∈ [y, y+1]`, Norden = `-Z`.

## Aufbau

```json
{
  "format": 1,
  "id": "cellar_1",
  "name": "Alter Keller",
  "biome": "cellar",
  "width": 16,
  "height": 16,
  "start": {"x": 1, "y": 1, "facing": "E"},
  "legend": {"c": {"type": "chest", "props": {"blocks": true}}},
  "layout": ["+-+-+ ...", "..."],
  "entities": [ {"id": "door_a", "type": "door", "x": 3, "y": 1, "facing": "E", "props": {"locked": true, "key": "rusty_key"}} ],
  "meta": {"author": "...", "music": "..."}
}
```

| Feld | Pflicht | Bedeutung |
|---|---|---|
| `format` | nein (1) | Formatversion |
| `id` | ja | eindeutige Karten-ID = Dateiname |
| `biome` | ja | ID eines `BiomeTheme` in `data/biomes/` (`forest`, `cellar`, `vault`, `tower`, `town`, `pass`, `moor`, `bridge`) |
| `width`/`height` | empfohlen | sonst aus `layout` abgeleitet |
| `start` | ja | Startposition + Blickrichtung |
| `layout` | ja | Zeichenraster, s. u. |
| `legend` | nein | Zellzeichen → Entity-Vorlage (Zelle wird Boden, bzw. `"cell": "<"` etc.) |
| `entities` | nein | Objekte mit `id`, `type`, `x`, `y`, optional `facing`, `props` |
| `meta` | nein | frei (Autor, Musik-Override, Notizen …); `ground` siehe unten |

## Layout-Raster

Das Raster hat `2*height+1` Zeilen mit je `2*width+1` Zeichen. Zellen liegen auf
ungeraden Zeilen/Spalten, **Wände auf den Kanten dazwischen** (Wizardry-Stil,
„dünne Wände“). Zusätzlich gibt es Felszellen `#` für Blockwände (Grimrock-Stil);
eine offene Kante zu einer Felszelle wird automatisch als Wand gezeigt. Beides
lässt sich mischen.

```
+-+-+-+        Ecke ("+", beliebiges Zeichen)
|. .D.|        Zellen ".", Kanten " " / "|" / "D"
+ +G+-+
|.S.|#|
+-+-+-+
```

| Position | Zeichen | Bedeutung |
|---|---|---|
| Kante | `" "` | offen |
| Kante | `-` oder `\|` | Wand |
| Kante | `D` | Tür (geschlossen) |
| Kante | `O` | Tür (offen) |
| Kante | `S` | Geheimtür (sieht aus wie Wand, blockiert bis aufgedeckt) |
| Kante | `G` | Gitter (blockiert Bewegung, nicht Sicht); im Biom `bridge` die Brüstung (`grate`, `grate_text`) |
| Zelle | `.` oder `" "` | Boden |
| Zelle | `#` | Fels (nicht begehbar, wirkt als Wand) |
| Zelle | `<` / `>` | Treppe hoch / runter (Ziel über Entity `stairs`) |
| Zelle | `^` | Grube |
| Zelle | `~` | Tiefes Wasser (blockiert; mit `Party.can_traverse("water")` begehbar, #81) |
| Zelle | `;` | Flachwasser / Furt (begehbar, Tag `terrain:shallow`) |
| Zelle | sonst | Boden + Entity aus `legend` (ID automatisch `<type>_<x>_<y>`) |

Zu kurze Zeilen werden mit Leerzeichen aufgefüllt (Editoren kürzen gern).

## Entities

Pflicht: `id` (eindeutig pro Karte), `type`, `x`, `y`. Optional `facing`, `props`.
Konventionen für `props`, die die Engine bereits versteht:

| prop | Wirkung |
|---|---|
| `blocks: true` | Feld nicht betretbar (Truhe, Fass, Statue, sichtbarer Gegner) |
| `sprite: "res://…png"` | Billboard auf dem Boden, `sprite_size` (Standard 0.8 Tiles; Monster nach Bildhöhe: 96 px = 0.8, unter Decken höchstens 0.96) |
| `floor_sprite: "res://…png"` | flach auf dem Boden, `floor_size` = Kantenlänge in Tiles (Standard 0.6; Bohlensteg 1.0) |
| `wall_sprite: "res://…png"` | flaches Bild vor der Wand an Seite `facing` der Zelle (Hebel, Schild, Fackel) |

Reservierte Typen (Semantik liefert der jeweilige Bereich):

| type | Bereich | Bedeutung / props |
|---|---|---|
| `door` | Levels | Metadaten zur Tür auf Kante (`x`,`y`,`facing`): `locked`, `key`; `password_dialog` + `password_flag`: fragt mit Schlüssel im Gepäck zusätzlich nach einem Wort, das Flag öffnet; `look`: Türbild aus einem anderen Biom |
| `stairs` | Levels | `target_map`, `target_x`, `target_y`, `target_facing` |
| `sign` | Levels | `text` |
| `chest` | Levels/Items | `loot`, `locked`, `trap` |
| `switch`, `lever`, `plate` | Levels | `targets` (Entity-/Kanten-IDs), `once` |
| `trap` | Levels | `kind`, `damage`, `hidden` |
| `teleporter` | Levels | wie `stairs` |
| `secret` | Levels | Auslöser für Geheimtür (`edge`: `[x, y, "E"]`) |
| `npc` | Dialoge | `dialog`, `sprite` |
| `monster_spawn` | Kampf | `group`, `sprite`, `respawn` |
| `encounter_zone` | Kampf | `table`, `chance` |
| `deco` | Grafik | reine Deko |
| `light` | Levels | Lichtquelle (später) |
| `safe_zone` | Levels | Rast-Zone `w`,`h`: kein Überfall. `kind` (`camp`/`inn`), `text` = warum es sicher ist, endet mit „… könnt ihr sicher rasten.“ |
| `campfire` | Grafik/Überleben | leuchtendes Lagerfeuer (`sprite`, `blocks`), Benutzen öffnet das Rast-Fenster; steht immer in einer `safe_zone` |
| `trigger` | Levels/Dialoge | `on_enter`: Aktion/Event |

## Laufzeit & Savegames

Die geladene `DungeonMap` ist der Laufzeitzustand (Türen, entfernte Entities,
Automap). `Game` hält alle besuchten Karten in `map_states` und speichert Kanten,
Zellen, Exploration und Entities pro Karte im Savegame.

## Mehrere Ebenen

Jede Ebene ist eine eigene Karte. Treppen/Teleporter verweisen per
`target_map` auf die Zielkarte; `Events.map_change_requested` lädt sie
(`Game.load_map`).

## Editor-Workflow (#4)

Aktuell: Text-Editor mit Monospace-Schrift; `MapLoader.to_dict()` /
`MapLoader.save_map()` schreiben das Format zurück (Grundlage für Konverter oder
einen In-Game-Editor). Entschiedener Workflow (#4): Block-Skizzen + Konverter
und `tools/maps/map_tool.gd` – siehe [`docs/level-design.md`](level-design.md).

## Karten ändern und alte Spielstände

Karten dürfen zwischen Versionen wachsen. Beim Laden vergleicht `MapMigration`
(`scripts/core/map_migration.gd`) die Karte beim Speichern, den Spielstand und die heutige Karte:
Neue oder geänderte Felder, Kanten und Entities kommen aus der heutigen Karte, der Fortschritt
bleibt (besiegte Gegner, leere Truhen, offene Türen). Dafür gilt:

- **Entity-IDs stabil halten.** Eine neue ID ist für alte Stände ein neues Objekt, auch wenn nur
  der Platz wechselt (`monster_spawn_X_Y`). Ein besiegter Gegner steht dann am neuen Platz wieder da.
- **Kartengröße nicht ändern.** Sonst beginnt die Karte im alten Stand von vorn.
- Spielstände bis v0.9.5 kennen ihre Fassung nicht; dafür liegen die alten Karten in
  `data/saves/legacy_maps.json`. Ab v0.10.0 steht sie im Spielstand (`base`).

## Untergrund (`meta.ground`)

`"ground": [[Variante, x, y, Breite, Höhe], …]` legt je Rechteck einen anderen Boden, rein optisch.
Variante 1 bis 4 ist der Eintrag in `floor_variants` des Bioms, 0 die Basis mit ihren Flecken; spätere
Rechtecke liegen oben. Das Biom braucht `floor_blend = true`. Die Übergänge laufen unregelmäßig aus
(`open_floor.gdshader`), Spielstände sind nicht betroffen.
