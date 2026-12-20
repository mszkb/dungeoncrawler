# Level-Design (Bereich Levels & Objekte)

Issues: #4 (Editor-Workflow), #50 (dieses Dokument), #51–#53 (Karten),
#54 (Übergänge/Ambiente), #55 (Objekte). Code: `scripts/levels/`, Karten:
`data/maps/`, Quellen & Werkzeuge: `tools/maps/`, Tests: `tests/levels/`.

## Spielfluss & Schwierigkeitskurve

```
forest_1 ──Brunnen──> cellar_1 ──Treppe──> cellar_2 ──Treppe──> vault_1
 Wald                  Keller      └─Fallgrube─┘  Kanäle (dunkel)  Gewölbe + Endboss
```

| Karte | Name | Biom | Größe | Party-Level | Gegnergruppen | Mini-/Endboss | Neue Mechanik |
|---|---|---|---|---|---|---|---|
| `forest_1` | Der Düsterwald | forest | 24×24 | 1–3 | `forest_wolves`, `forest_bandits`, `forest_boars`, `forest_spiders` | `forest_ogre` (Oger) | Schlüssel/Tür, Hebel→Gatter, Geheimpfade (Suchen) |
| `cellar_1` | Der alte Keller | cellar | 24×24 | 3–5 | `cellar_rats`, `cellar_slimes` | `cellar_rat_king` | Druckplatte, versteckte Fallen, Fallgrube, Wandknopf, Dietrich, Hebel-Reihenfolge |
| `cellar_2` | Die Kanäle | cellar (dunkel) | 20×20 | 4–6 | `cellar_skeletons`, `cellar_bats`, `cellar_cultists` | – | Dunkelheit (Licht nützlich), Platte→Geheimtür, Giftgas, Schlüssel wird verbraucht |
| `vault_1` | Das Gewölbe der Siegel | vault | 32×32 | 6–9 | `vault_zombies`, `vault_ghosts`, `vault_golems` | `vault_lich` (Endboss) | Runen-Reihenfolge, Teleporter-Rätsel, Illusionswand, Tor mit drei Siegeln |

Kurve: Jede Ebene führt höchstens zwei neue Mechaniken ein und kombiniert sie mit
bekannten. Fallen werden ab `cellar_1` schmerzhaft (6–8 Schaden), im Gewölbe
10–12. Die Gegnerstärke selbst legt der Bereich Kampf über die Gruppen-IDs fest;
die Spalte „Party-Level“ ist das Ziel (Karten-`meta.recommended_party_level`).

Idle-Integration (#56–#59): Farmen ist an den `encounter_zone`s sinnvoll
(wiederholbar, Rastplatz in der Nähe): Waldlichtung/Wiese (`forest_paths`),
Kellergang (`cellar_halls`), Kanäle (`cellar_sewers`), Gewölbe-Halle
(`vault_crypt`). Rastplätze (`safe_zone`) liegen am Start jeder Hauptebene.

## Die Ebenen

Draufsichten (gelb: Türen, lila: Geheimtüren, blau: Gitter, grün: Objekte,
rot: Gegner/Start, dunkelgrün: Rastplatz) erzeugt
`tools/maps/level_screenshots.tscn`, Ego-Ansichten ebenso (`docs/images/levels/`).

### Level 1 – Der Düsterwald (`forest_1`, #51)

![forest_1](images/levels/map_forest_1.png)

- **Start:** Lagerplatz im Südwesten (Rastplatz) mit Einsiedler (`npc_hermit`,
  Dialog `hermit_intro`, Tutorial). Lagerfeuer als Deko.
- **Verzweigungen:** Kreuzung nördlich des Lagers → Banditenlager (NW),
  Lichtung (Mitte, Wegweiser), Nordpfad zur Ruine, Ostwiese, Südlichtung.
- **Schlüssel/Tür:** Banditenlager-Truhe enthält `forest_key` → verschlossenes
  Ruinentor (`door_ruin`).
- **Schalter:** Hebel an der Ostwiese (`lever_meadow`) öffnet das Gatter zur
  Spinnensenke (`gate_meadow`).
- **Geheimbereiche (2):** Westpfad an der Kreuzung (Nische mit Truhe), Spinnensenke
  nach Westen (Nische mit Edelstein/Schriftrolle) – beide durch Suchen (Interagieren
  an der Wand).
- **Mini-Boss:** Oger (`boss_forest_ogre`, Gruppe `forest_ogre`) im Hof der Ruine.
- **Ziel:** Brunnen in der Ruine (`stairs_well`) → `cellar_1`.
- Heilkräuter (`herb`) als Bodengegenstände.

### Level 2 – Der alte Keller (`cellar_1`, #52)

![cellar_1](images/levels/map_cellar_1.png)

- **Ankunft** im Nordwesten (Treppe hoch zurück in den Wald).
- **Lager** mit Kisten und Ratten; **Geheimtür** nach Osten zur Waffenkammer
  (Truhe verschlossen ohne Schlüssel → nur Dietrich/Dieb).
- **Händler** (`npc_merchant`, Dialog `merchant_cellar`) in einem Rastplatz;
  ein **Wandknopf** (`button_stash`) öffnet ein Versteck.
- **Fallenflur:** versteckte Dornen- und Pfeilfalle; eine **Druckplatte** hebt das
  Gitter einer Seitennische.
- **Zisterne:** Truhe mit `cellar_key` (Giftgasfalle), versteckte **Fallgrube**
  stürzt die Party nach `cellar_2` (16,12).
- **Hebelrätsel:** Tür mit `cellar_key` → drei Hebel; Hinweis-Schild „Erst die
  Mitte, dann der Norden, zuletzt der Süden“ (`seq_lair`) öffnet das Gitter zum
  **Rattenkönig** (`boss_rat_king`). Dahinter Truhe + Treppe nach `cellar_2`.

### Level 2b – Die Kanäle (`cellar_2`, #52)

![cellar_2](images/levels/map_cellar_2.png)

- **Dunkel:** `meta.ambience` senkt Licht (`light_full` 0.3) – Licht-Zauber/Fackel
  lohnt sich; ein Trigger weist darauf hin.
- Halle mit Skeletten, Truhe mit `wine_key` → **Weinkeller** mit Kultisten,
  dort `crypt_key`.
- **Druckplatte** im Westgang öffnet eine **Geheimtür** im Osten (nur per Schalter,
  `reveal: "switch"`) – Versteck mit Edelsteinen.
- Versteckte **Giftgasfalle** im Gang zur Gruft; Gruft-Tür verbraucht den Schlüssel.
- **Ziel:** Treppe hinab nach `vault_1`.

### Level 3 – Das Gewölbe der Siegel (`vault_1`, #53)

![vault_1](images/levels/map_vault_1.png)

- **Eingang** mit Rastplatz und Geisterpriester (`npc_priest`, Dialog
  `priest_vault`); verborgene Schatzkammer (Suchen).
- **Halle** in der Mitte mit Statuen; nach Norden das **Siegeltor** (`door_seals`,
  braucht `seal_sun`, `seal_moon`, `seal_star`, verbraucht sie).
- **Westflügel – Sonne:** drei Runen-Schalter, Reihenfolge Mitte → Unten → Oben
  (`seq_sun`, Hinweis-Inschrift) öffnen das goldene Gitter; Sonnensiegel liegt am Boden.
- **Ostflügel – Mond:** drei Teleporter. Oben → Golemkammer (Schatz, Rückportal),
  Mitte → zurück zum Eingang, **unten** → Mondkammer (Truhe mit `seal_moon`,
  Rückportal). Hinweis: „folge ihm, wenn er tief steht“.
- **Südflügel – Stern:** Halle mit versteckten Feuer- und Dornenfallen, Golem;
  eine **Illusionswand** im Süden (man läuft hindurch) führt zur Sternkammer.
- **Finale:** hinter dem Siegeltor ein Gang mit Dialog-Trigger
  (`lich_confrontation`), der **Lich** (`boss_lich`) blockiert den Gang. Dahinter
  der Altar mit Outro-Trigger (Dialog `outro`, Flag `vault_cleared`) – Ausblick auf
  NG+/Idle-Endlos-Modus liefert der Dialog-Bereich.

## Annahmen über IDs anderer Bereiche

Die Karten verwenden IDs, die parallel entstehen. Abweichungen bitte melden – die
Karten lassen sich in `tools/maps/src/` schnell anpassen.

| Bereich | IDs |
|---|---|
| Kampf (`monster_spawn.props.group`, Schema `<biom>_<name>`) | `forest_wolves`, `forest_bandits`, `forest_boars`, `forest_spiders`, `forest_ogre`*, `cellar_rats`, `cellar_slimes`, `cellar_rat_king`*, `cellar_skeletons`, `cellar_bats`, `cellar_cultists`, `vault_zombies`, `vault_ghosts`, `vault_golems`, `vault_lich`* (*Boss, `props.boss: true`) |
| Kampf (`encounter_zone.props.table`) | `forest_paths`, `cellar_halls`, `cellar_sewers`, `vault_crypt`; Zone = Rechteck `x`,`y`,`props.w`,`props.h`, `props.chance` je Schritt |
| Dialoge (`npc.props.dialog`, Trigger) | `hermit_intro`, `merchant_cellar`, `priest_vault`, `lich_confrontation` (Speaker `lich`), `outro` |
| Flags | gesetzt: `vault_cleared` (Outro). Erwartung: Kampf entfernt die `monster_spawn`-Entity nach dem Sieg (`Game.map.remove_entity` + `Events.entity_changed`) |
| Items (`data/items/`) | Schlüssel: `forest_key`, `cellar_key`, `wine_key`, `crypt_key`, `seal_sun`, `seal_moon`, `seal_star` (Typ `key`); Loot: `herb`, `potion_health`, `potion_mana`, `potion_antidote`, `torch`, `gem`, `scroll`, `ring`, `amulet`, `mace`, `shield`; `gold:<n>` = Gold |
| Grafik (Pfade aus `docs/assets.md`) | Monster `monsters/<biom>/<id>.png` (Oger/Rattenkönig/Kultisten nutzen vorerst `boar`/`rat`/`skeleton`), NPC `npc/<id>.png`, Deko `deco/...`, Truhe/Hebel/Knopf/Schild aus `deco/common/`, Bodengegenstände als Item-Icon |
| Party (Skills) | Dieb-Skills: `disarm` (Fallen), `lockpick` (Schlösser), `perception` (Fallen entdecken); ein `rogue` ohne Skill-Eintrag zählt mit Wert 1 |

## Objekte (#55) – Props-Referenz

Alle Objekte sind Entities im Kartenformat (`docs/map-format.md`). Laufzeitlogik:
`DungeonObjects` (`scripts/levels/dungeon_objects.gd`, hängt in `main.tscn`).
Zustand liegt in den Entity-`props` bzw. Kanten der `DungeonMap` und wird vom
Savegame (`Game.map_states`) automatisch gespeichert.

**Bedienung:** Interagieren (Taste/Klick) wirkt in dieser Reihenfolge:
1. Wand-Objekt an der Wand vor der Party (Entity in der eigenen Zelle mit
   `facing` = Blickrichtung): Hebel, Schalter, Wand-Schild, Wandknopf.
2. Kante vor der Party: Tür öffnen/schließen/aufschließen, Geheimtür suchen, Gitter (Hinweis).
3. Objekt auf dem Feld davor: Truhe, Schild/Wegweiser, Gegenstand, sichtbare
   Falle (entschärfen), Boden-Schalter.

Betreten eines Feldes: Treppe/Teleporter, Falle, Druckplatte, Gegenstand
(automatisch), Trigger, Rastplatz-Hinweis. Gegen eine Illusionswand laufen: man geht hindurch.

| type | Lage | props |
|---|---|---|
| `door` | Kante (`x`,`y`,`facing`) | `locked`, `key` (ID oder Liste), `consume_key`, `requires_flag`, `mechanism` (nur per Schalter), `difficulty` (Dietrich), `locked_text`, `unlock_text`, `text` |
| `gate` | Kante (Gitter `G`) | `text` (Hinweis beim Interagieren); öffnen nur über Schalter-Ziele |
| `secret` | Kante (`S`) oder Wandknopf mit `props.edge: [x,y,"E"]` | `reveal`: `"search"` (Interagieren an der Wand, Standard), `"button"` (Knopf an `x`,`y`,`facing`), `"switch"` (nur als Ziel); `text` |
| `illusion` | Kante (`S`) | `text`; man läuft beim Dagegenlaufen hindurch |
| `lever`, `switch` | Wand (`facing`) oder Boden | `targets`, `action` (`toggle`/`open`/`close`), `once`, `sequence` (ID), `wall_sprite`/`sprite`, `sprite_on`, `text`, `used_text` |
| `plate` | Boden | `targets`, `action`, `once`, `momentary` (beim Verlassen zurück), `sequence`, `text` |
| `sequence` | beliebig | `order` (Schalter-IDs), `targets`, `action` (Standard `open`), `text`, `fail_text` |
| `chest` | Boden, `blocks` | `loot`, `locked`, `key`, `difficulty`, `trap` ({`kind`,`damage`}), `sprite`, `sprite_open` |
| `item` | Boden | `item`, `count`, `name`, `auto_pickup` (Standard true), `sprite` |
| `trap` | Boden | `kind` (`spikes` vordere Reihe, `arrow` ein Opfer, `gas` alle + Gift, `fire` vordere Reihe, `pit` alle + optional Sturz `target_map`/`target_x`/`target_y`/`target_facing`, `alarm` → `group`), `damage`, `hidden`, `difficulty`, `once` (Standard true, Gruben bleiben scharf), `armed` |
| `stairs`, `teleporter` | Boden | `target_map` (Teleporter: Standard aktuelle Karte), `target_x`, `target_y`, `target_facing`, `active`, `text` |
| `trigger` | Boden | `text`, `category`, `set_flag`, `flag_value`, `dialog`, `speaker`, `encounter` (Gruppe), `targets`, `once` (Standard true), `requires_flag` |
| `safe_zone` | Rechteck `x`,`y`,`props.w`,`props.h` | – (`DungeonObjects.can_rest_here()`, `LevelRules.is_safe(map, cell)`) |
| `sign` | Wand (`facing`, `wall_sprite`) oder Boden (`sprite`) | `text` |

**Ziele** (`targets`): `"<entity_id>"` (Tür/Gitter/Geheimtür öffnen/schließen,
Falle scharf/entschärft, Teleporter/Treppe/sonstige `active` umschalten, Hebel
umlegen, Trigger auslösen), `"edge:<x>,<y>,<R>"` (beliebige Kante),
`"flag:<name>"` (Game-Flag). Ein geschlossener Kantenwert wird beim ersten Öffnen in
`props.closed_edge` gemerkt (Gitter wird wieder Gitter).

**Party-Zugriff:** `PartyAccess` prüft den `Party`-Autoload per `has_method`/`in`
(Vertrag `docs/interfaces.md`: `inventory.add_item/remove_item/count`, `gold`,
`members`, `Character.take_damage/is_alive/skills/row/status`). Solange
`Party.inventory` fehlt, nutzt Levels einen eigenen Fallback-Vorrat (Savegame-Key
`levels`), damit Schlüssel/Türen schon spielbar sind. Gegenstände lösen immer
`Events.item_picked_up` aus.

## Übergänge & Ambiente (#54)

- Treppen, Teleporter und Fallgruben senden `Events.map_change_requested` →
  `Game.load_map` (Engine). Besuchte Karten bleiben mit Zustand in `Game.map_states`.
- `LevelAmbience` (Kind von `DungeonObjects`) bei jedem Kartenwechsel:
  kurzer **Schwarz-Fade** (0,35 s, Eingabesperre `level_fade`; keine Kamera-Tweens),
  **Übergangstext** im Log (`meta.enter_text`), **Musik/Ambient** aus
  `meta.music`/`meta.ambient` oder dem BiomeTheme (`Audio.play_music/play_ambient`),
  **Licht/Nebel-Overrides** aus `meta.ambience` (`fog_color`, `sky_color`, `tint`,
  `light_full`, `ambient`, `light_curve`, `light_steps`, `flicker`) als Kopie des
  BiomeTheme. Die Sichtgrenze (5 Tiles) bleibt unberührt.
- Rastplätze: `safe_zone`-Entities; beim Betreten Log-Hinweis. Zufallsbegegnungen
  sollten dort nicht stattfinden (Hinweis an Kampf/Idle).

## Editor-Workflow (#4) – Entscheidung

**Kontext.** Optionen laut Issue: (1) Godot-TileMap + Export, (2) eigener
Editor/Plugin, (3) Tiled/LDtk + Import. Das Kartenformat (JSON mit Kanten-Layout)
ist bereits textbasiert und diff-freundlich, aber das Kanten-Raster
(`2·n+1` Zeichen) ist mühsam zu tippen.

**Entscheidung: Text-first mit Block-Skizzen + Validator + Vorschau.**

- Quelle: `tools/maps/src/<id>.json` mit `"blocks"` – **ein Zeichen pro Zelle**
  (Grimrock-Stil: `#` Fels, `.` Boden, `D`/`O`/`S`/`G`/`W` Durchgangszelle mit
  Tür/offener Tür/Geheimtür/Gitter/Wand, `<`/`>`/`^`), Legende für Objekte
  (Vorlagen dürfen `"cell"` und feste `"id"` setzen; Kanten-Objekte erhalten
  `facing` automatisch), optionale `"edges"` für dünne Wände/Türen.
  Konverter: `BlockMap` (`scripts/levels/block_map.gd`).
- Erzeugen: `godot --headless -s res://tools/maps/map_tool.gd -- build [ids]`
  schreibt `data/maps/<id>.json` (das Spiel liest nur diese Dateien).
- Prüfen: `... -- check [ids]` (MapLoader + `MapValidator`: Ziele, Schlüssel,
  Fortschritts-Simulation Start→Ausgang, fehlende Assets als Hinweis);
  `... -- stale` bzw. Test `test_shipped_maps_up_to_date` stellt sicher, dass
  `data/maps` zur Quelle passt.
- Vorschau: `... -- ascii <id>` (Terminal), `... -- png <id> --out=…` (Draufsicht),
  `tools/maps/level_screenshots.tscn` (Ego-Ansichten mit echtem Renderer).

**Begründung.** Kein Zusatz-Tool nötig (CI hat nur Godot), jede Änderung ist im
Diff lesbar, Validator und Tests fangen kaputte Verweise sofort. Block-Skizzen sind
ca. 4× kompakter als das Kanten-Layout; dünne Wände bleiben über `edges` möglich.
Handgeschriebene Karten im vollen Format (z. B. `test_16.json`) funktionieren
weiterhin. **Später möglich:** Tiled-CSV/JSON-Import als weiterer Konverter auf
dieselbe Quelle (Tile-ID → Block-Zeichen) oder ein In-Game-Editor auf Basis von
`MapLoader.to_dict()/save_map()`.

Ablauf für eine neue Ebene:
1. `tools/maps/src/<id>.json` anlegen (Kopie einer vorhandenen Quelle), `blocks` zeichnen.
2. `build <id>` → `check <id>` → `png <id>`; Treppen-Ziele in Nachbarkarten eintragen.
3. `tools/run_tests.sh -gdir=res://tests/levels` (Validator, Erreichbarkeit, Aktualität).
