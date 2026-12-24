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
| `inn_1` | Ein Zimmer (Spielstart) | inn | 7×8 | 1 | – | – | keine; Tür führt nur hinaus |
| `forest_1` | Der Düsterwald | forest | 24×24 | 1–3 | `forest_wolves`, `forest_bandits`, `forest_boars`, `forest_spiders` | `forest_ogre` (Oger) | Schlüssel/Tür, Hebel→Gatter, Geheimpfade (Suchen) |
| `crypt_1` | Die Gruft der Totenwache (optional) | vault | 16×17 | 2–4 | `vault_crypt_dead`, `vault_crypt_bones` | `vault_crypt_warden` (Gruftwächter) | Hebel, die mehrere Gitter wechseln; Knochennische als Schalter |
| `cellar_1` | Der alte Keller | cellar | 24×24 | 3–5 | `cellar_rats`, `cellar_slimes` | `cellar_rat_king` | Druckplatte, versteckte Fallen, Fallgrube, Wandknopf, Dietrich, Hebel-Reihenfolge |
| `cellar_2` | Die Kanäle | cellar (dunkel) | 20×20 | 4–6 | `cellar_skeletons`, `cellar_bats`, `cellar_cultists` | – | Dunkelheit (Licht nützlich), Platte→Geheimtür, Giftgas, Gewölbetor mit `vault_key` und Losungswort (Dialoge) |
| `vault_1` | Das Gewölbe der Siegel | vault | 32×32 | 6–9 | `vault_zombies`, `vault_ghosts`, `vault_golems` | Magister Velmor (Endboss, Begegnung `vault_boss`) | Runen-Reihenfolge, Teleporter-Rätsel, Illusionswand, Tor mit drei Siegeln |
| `tower_1` | Kölner Dom (erster Turm) | vault | 9×11 | 6–9 | – | – | Tor mit zwei Teilen, löst die erste Nacht aus |

Kurve: Jede Ebene führt höchstens zwei neue Mechaniken ein und kombiniert sie mit
bekannten. Fallen werden ab `cellar_1` schmerzhaft (6–8 Schaden), im Gewölbe
10–12. Die Gegnerstärke selbst legt der Bereich Kampf über die Gruppen-IDs fest;
die Spalte „Party-Level“ ist das Ziel (Karten-`meta.recommended_party_level`).

Idle-Integration (#56–#59): Farmen ist an den `encounter_zone`s sinnvoll
(wiederholbar, Rastplatz in der Nähe): Waldlichtung/Wiese (`forest_paths`),
Kellergang (`cellar_halls`), Kanäle (`cellar_sewers`), Gewölbe-Halle
(`vault_crypt`). Rastplätze (`safe_zone`) liegen am Start jeder Hauptebene, dazu
Lagerfeuerstellen in geschützten Nischen (Liste: [`survival.md`](survival.md#sichere-orte)).

## Die Ebenen

Draufsichten (gelb: Türen, lila: Geheimtüren, blau: Gitter, grün: Objekte,
rot: Gegner/Start, dunkelgrün: Rastplatz) erzeugt
`tools/maps/level_screenshots.tscn`, Ego-Ansichten ebenso (`docs/images/levels/`).

### Level 1 – Der Düsterwald (`forest_1`, #51)

![forest_1](images/levels/map_forest_1.png)

- **Start:** Lagerplatz im Südwesten (Rastplatz) mit dem sprechenden Wegweiser
  „Pfahl“ (`npc_forest_signpost`) an der Weggabelung. Lagerfeuer als Deko.
- **Einsiedler** Bruder Moos (`npc_forest_hermit`) am Rand der Lichtung.
- **Gefangener** Gerold (`npc_forest_prisoner`, verschwindet bei `prisoner_freed`)
  im Banditenlager; den `cage_key` lassen die `forest_bandits` fallen (Kampf/Dialog).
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
- **Ziel:** Brunnen in der Ruine (`stairs_well`, setzt `area_cleared_forest_1`) → `cellar_1`.
- Drei Nebelkräuter (`fog_herb`, Quest `forest_herbs` von Bruder Moos) als Bodengegenstände.

### Nebenverlies – Die Gruft der Totenwache (`crypt_1`)

![crypt_1](images/levels/map_crypt_1.png)

Optional, Entwurf und Annahmen: [`docs/gruft-entwurf.md`](gruft-entwurf.md).

- **Zugang:** Geheimgang (Dickicht) am Westpfad des Waldes bei (1, 9), angekündigt durch
  einen Trigger-Text. Dahinter der Friedhof mit dem Sarkophag (`stairs_crypt`). Er liegt
  im Karteninneren, ringsum bleibt mindestens eine Baumreihe.
- **Hebelraum (West):** drei Gitter hintereinander, drei Hebel wechseln sie. Lösung: der
  erste und der dritte. Dahinter Skelette und die Truhe mit `crypt_key`.
- **Beinhaus (Ost):** sieben Knochennischen (`deco/vault/niche.png`, 96×96, Wand-Sprite).
  Sechs sind `sign`-Entities, die siebte (`niche_watcher`) ist ein `secret` mit
  `reveal: "button"` und öffnet die leere Wand gegenüber (Truhe mit `crypt_ring`).
- **Grabkammer (Nord):** Tür mit `crypt_key`, Gruftwächter vor der Waffenkammer (`crypt_mace`).
- **Flags:** `forest_crypt_found` (Friedhof), `forest_crypt_cleared` (Waffenkammer).

| Dickicht | Friedhof | Beinhaus | Nische |
|---|---|---|---|
| ![](images/levels/level_forest_secret_thicket.png) | ![](images/levels/graveyard_n.png) | ![](images/levels/level_crypt_ossuary.png) | ![](images/levels/level_crypt_niche.png) |

### Level 2 – Der alte Keller (`cellar_1`, #52)

![cellar_1](images/levels/map_cellar_1.png)

- **Ankunft** im Nordwesten (Treppe hoch zurück in den Wald), dort Wirtin Berta
  (`npc_cellar_innkeeper`).
- **Lager** mit Kisten und Ratten; **Geheimtür** nach Osten zur Waffenkammer
  (Truhe verschlossen ohne Schlüssel → nur Dietrich/Dieb).
- **Händler** Gerold (`npc_cellar_merchant`, erst nach `prisoner_freed`) in einem Rastplatz;
  ein **Wandknopf** (`button_stash`) öffnet ein Versteck.
- **Fallenflur:** versteckte Dornen- und Pfeilfalle; eine **Druckplatte** hebt das
  Gitter einer Seitennische (Truhe mit Brecheisen `crowbar` für Rigo).
- **Zisterne** (altes Braugewölbe) mit dem Geist Ulf (`npc_cellar_ghost`, will
  seinen `ulf_ring` – liegt in der Truhe des Rattenkönigs): Truhe mit `cellar_key` (Giftgasfalle), versteckte **Fallgrube**
  stürzt die Party nach `cellar_2` (16,12).
- **Hebelrätsel:** Tür mit `cellar_key` → drei Hebel; Hinweis-Schild „Erst die
  Mitte, dann der Norden, zuletzt der Süden“ (`seq_lair`) öffnet das Gitter zum
  **Rattenkönig** (`boss_rat_king`). Dahinter Hauptmann Rigo (`npc_cellar_guard`,
  gibt per Dialog den `vault_key`), Truhe + Treppe nach `cellar_2` (setzt `area_cleared_cellar_1`).

### Level 2b – Die Kanäle (`cellar_2`, #52)

![cellar_2](images/levels/map_cellar_2.png)

- **Dunkel:** `meta.ambience` senkt Licht (`light_full` 0.3) – Licht-Zauber/Fackel
  lohnt sich; ein Trigger weist darauf hin.
- Halle mit Skeletten, Truhe mit `wine_key` → **Weinkeller** mit Kultisten,
  dort Heiltränke und Gold.
- **Druckplatte** im Westgang öffnet eine **Geheimtür** im Osten (nur per Schalter,
  `reveal: "switch"`) – Versteck mit Edelsteinen.
- Versteckte **Giftgasfalle** im Gang zum Gewölbetor; das Tor braucht den
  `vault_key` von Hauptmann Rigo (`meta.assume_items` für den Validator).
- **Ziel:** Treppe hinab nach `vault_1`.

### Level 3 – Das Gewölbe der Siegel (`vault_1`, #53)

![vault_1](images/levels/map_vault_1.png)

- **Eingang** mit Rastplatz; verborgene Schatzkammer (Suchen).
- **Archivarin Selene** (`npc_vault_chronicler`) steht in der Halle vor dem Siegeltor.
- **Halle** in der Mitte mit Statuen; nach Norden das **Siegeltor** (`door_seals`,
  braucht `seal_sun`, `seal_moon`, `seal_star`, verbraucht sie).
- **Westflügel – Sonne:** drei Runen-Schalter, Reihenfolge Mitte → Unten → Oben
  (`seq_sun`, Hinweis-Inschrift) öffnen das goldene Gitter; Sonnensiegel liegt am Boden.
- **Ostflügel – Mond:** drei Teleporter. Oben → Golemkammer (Schatz, Rückportal),
  Mitte → zurück zum Eingang, **unten** → Mondkammer (Truhe mit `seal_moon`,
  Rückportal). Hinweis: „folge ihm, wenn er tief steht“.
- **Südflügel – Stern:** Halle mit versteckten Feuer- und Dornenfallen, Golem;
  eine **Illusionswand** im Süden (man läuft hindurch) führt zur Sternkammer.
- **Finale:** hinter dem Siegeltor blockiert **Magister Velmor** (`npc_vault_boss`,
  Dialog `vault_boss` startet die Begegnung `vault_boss`, verschwindet bei
  `velmor_defeated`) den Gang. `velmor_defeated` setzt `area_cleared_vault_1`
  (`meta.clear_on_flag`). Dahinter der Altar (Text, Flag). Velmors Lineal öffnet
  danach den Turm im Wald, das Outro folgt bei Anselm in der Stadt.

### Hagenbrück, die Stadt (`town_1`)

![Markt](images/town_market.png) ![Waldtor](images/town_gate.png)

- 20×20, keine Kämpfe, überall sicher rasten. Das Zimmer (`inn_1`) führt auf den Markt; zurück
  geht es nicht, die Herbergstür ist von außen vernagelt.
- **Waldtor** (Osten): `requires` = Quest `main_names` begonnen. Dahinter `exit_forest` nach
  `forest_1` (2, 20). Zurück führt dort `exit_town` (1, 20).
- **Nord- und Moortor:** `requires` = Warnung von Hanne (`town_carter:trolls`) bzw. Matthes
  (`town_peat:choker`) gehört. Dahinter `pass_1` und `moor_1`.
- **Südtor:** `requires` = Falk nach seinen Arbeitern gefragt (`town_bridge:workers`). Dahinter `bridge_1`.
- **Westtor:** `mechanism` ohne Schalter, also zu ([`weltplan.md`](weltplan.md)).
- **Leute:** Falk (12, 17), Lambert mit Laden (11, 12), Agathe (11, 8); Nele (8, 8) erst ab `tower_open`.
- Zauber „nach Hause“: Projekteinstellung `game/home_map` (`town_1`).

### Nordpass (`pass_1`) und Moor (`moor_1`)

![Nordpass](images/pass_trolls.png) ![Moor](images/moor_choker.png)

- Kleine Sackgassen mit je einem festen Wächter (`move: static`) auf dem einzigen Weg: zwei Bergtrolle
  bei (4, 6), ein Moorwürger bei (5, 9). Keine Zufallskämpfe. Am Wächter vorbei führt auch über das
  Wasser kein Weg.
- **Stärke:** mit Stufe 7 (Velmor) nicht zu gewinnen, ab etwa Stufe 10 bis 12 machbar. `speed` 1, daher
  gelingt ein Fluchtversuch auf Stufe 1 zu rund 74 %, und jede Figur darf es je Runde versuchen
  (`tests/levels/test_wilds.gd`).
- Dahinter je eine Truhe und das Wegende: Bergrutsch bzw. abgebrochener Steg im offenen Moor.
- Der Steg besteht aus `deco` mit `floor_sprite` und `floor_size: 1.0`.

### Südbrücke (`bridge_1`)

![Lücke](images/bridge_gap.png) ![Bauplatz](images/bridge_deck.png)

- Drei Felder breite Brücke, Brüstung aus Gitter-Kanten (`G`), keine Kämpfe, eine Truhe.
- Die Felder der Lücke, die an die Brücke grenzen, sind durch Entities mit `blocks` gesperrt. Darum hilft auch
  das Faltboot nicht (`tests/levels/test_bridge.gd`). Das andere Ufer liegt in Sichtweite.

### Kölner Dom, der erste Turm (`tower_1`)

![tower_1](images/levels/map_tower_1.png)

Ein Raum ohne Gegner und Musik, erreichbar durch `tower_gate` (Wald, 9, 17). Man sieht den Turm
von der ganzen Lichtung östlich des Startlagers aus. Ablauf: [`story.md`](story.md), „Der erste Turm“.

## Gegner als Wegsperren (#83)

Sichtbare Gegner stehen an Engstellen: Wer dahinter will, muss kämpfen. Jede Sperre ist
schon im Gang davor zu sehen, nie hinter einer geschlossenen Tür. Flucht hilft nicht
vorbei, der Gegner bleibt stehen. Ein Test hält das fest
(`tests/levels/test_map_validator.gd`, `BLOCKERS`).

| Karte | Gegner (Feld) | versperrt |
|---|---|---|
| Wald | Banditen (1, 6) | Banditenlager mit Gefangenem und Waldschlüssel |
| Wald | Wölfe (12, 7) | Weg zur Ruine und zum Keller |
| Wald | Wildschweine (16, 11) | Wiese mit Gatter-Hebel |
| Wald | Spinnen (21, 18) | Furt (Kontakt beim Vorbeigehen) |
| Wald | Wölfe (11, 16) | einen von zwei Wegen nach Norden |
| Gruft | Leichname (10, 10) | Beinhaus |
| Gruft | Skelette (2, 5) | Schlüsseltruhe hinter den Gittern |
| Gruft | Gruftwächter (7, 3) | Waffenkammer |
| Keller | Ratten (8, 3) | Gang vom Eingang in den übrigen Keller |
| Keller | Schleime (7, 15) | Zisterne mit Ulf |
| Kanäle | Skelette (14, 8) | Gang aus der Eingangshalle |
| Kanäle | Kultisten (4, 10) | Tür zum Weinkeller |
| Gewölbe | Zombies (8, 10) | Gang vom Eingang zur Halle |
| Gewölbe | Geister (8, 18) | Sonnenflügel |
| Gewölbe | Golems (15, 21) | Sternenhalle |

![Gegner im Weg](images/levels/blockers.png)

Frei stehend und umgehbar bleiben die übrigen Gegner sowie Oger und Rattenkönig.

## Annahmen über IDs anderer Bereiche

Die Karten verwenden IDs, die parallel entstehen. Abweichungen bitte melden – die
Karten lassen sich in `tools/maps/src/` schnell anpassen.

| Bereich | IDs |
|---|---|
| Kampf (`monster_spawn.props.group`, Schema `<biom>_<name>`) | `forest_wolves`, `forest_bandits`, `forest_boars`, `forest_spiders`, `forest_ogre`*, `cellar_rats`, `cellar_slimes`, `cellar_rat_king`*, `cellar_skeletons`, `cellar_bats`, `cellar_cultists`, `vault_zombies`, `vault_ghosts`, `vault_golems` (*Mini-Boss, `props.boss: true`); Endboss: Begegnung `vault_boss` (vom Dialog gestartet) |
| Kampf (`encounter_zone.props.table`) | `forest_paths`, `cellar_halls`, `cellar_sewers`, `vault_crypt`; Zone = Rechteck `x`,`y`,`props.w`,`props.h`, `props.chance` je Schritt |
| Dialoge (NPC-Liste `docs/story.md`; Entity-ID = NPC-ID) | `npc_forest_signpost`, `npc_forest_hermit`, `npc_forest_prisoner` (`hidden_flag: prisoner_freed`), `npc_cellar_innkeeper`, `npc_cellar_merchant` (`requires_flag: prisoner_freed`), `npc_cellar_ghost`, `npc_cellar_guard`, `npc_vault_chronicler`, `npc_vault_boss` (`hidden_flag: velmor_defeated`); `props.dialog` = NPC-ID ohne `npc_` |
| Flags | Levels setzt `area_cleared_<map_id>` (Idle): Abstiegstreppen mit `props.clears_area`, `vault_1` über `meta.clear_on_flag` = `velmor_defeated` |
| Kampf | Erwartung: Kampf entfernt die `monster_spawn`-Entity nach dem Sieg (`Game.map.remove_entity` + `Events.entity_changed`) |
| Items (`data/items/`, Bereich Party) | Vorhanden: `potion_heal`, `potion_mana`, `antidote`, `torch`, `gem`, `scroll_revive`, `mace`, `iron_shield`, `ring_vigor`, `amulet_wisdom`; Story (story.md): `fog_herb` (3× im Wald, Quest Bruder Moos), `ulf_ring` (Truhe Rattenkönig), `crowbar` (Nische hinter der Druckplatte, für Rigo), `vault_key` (Dialog Rigo), `cage_key` (Beute `forest_bandits`, Kampf), `names_book` (Dialog nach Velmors Sieg); eigene Schlüssel: `forest_key`, `cellar_key`, `wine_key`, `seal_sun`, `seal_moon`, `seal_star` (Typ `key`); `gold:<n>` = Gold |
| Grafik (Pfade aus `docs/assets.md`) | Monster `monsters/<biom>/<id>.png` (Oger/Rattenkönig/Kultisten nutzen vorerst `boar`/`rat`/`skeleton`), NPC `npc/<id>.png` (Geister/Velmor vorerst `monsters/vault/ghost`/`dark_mage`, Pfahl `deco/forest/signpost`), Deko `deco/...`, Truhe/Hebel/Knopf/Schild aus `deco/common/`, Bodengegenstände als Item-Icon |
| Party (v1) | `Party.skill_check("disarm_traps" / "pick_locks" / "find_secret", Schwierigkeit × 10 %)`, `Party.pick_up` für Loot, `Party.inventory` für Schlüssel; ohne diese API greift `PartyAccess` auf Fallbacks zurück |
| Zauber | `Spells.is_levitating()`: Gruben, Dornen und Druckplatten werden überschwebt. Detektion setzt Geheimtüren auf `DOOR` und Fallen auf `hidden=false` – beides verarbeitet `DungeonObjects` ohne Sonderfall |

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
| `door` | Kante (`x`,`y`,`facing`) | `locked`, `key` (ID oder Liste), `consume_key`, `requires_flag`, `requires` (Dialog-Bedingung, z. B. Quest begonnen; einmal erfüllt, bleibt die Tür offen), `mechanism` (nur per Schalter), `difficulty` (Dietrich), `locked_text`, `unlock_text`, `text` |
| `gate` | Kante (Gitter `G`) | `text` (Hinweis beim Interagieren); öffnen nur über Schalter-Ziele |
| `secret` | Kante (`S`) oder Wandknopf mit `props.edge: [x,y,"E"]` | `reveal`: `"search"` (Interagieren an der Wand, Standard), `"button"` (Knopf an `x`,`y`,`facing`), `"switch"` (nur als Ziel); `text` |
| `illusion` | Kante (`S`) | `text`; man läuft beim Dagegenlaufen hindurch |
| `lever`, `switch` | Wand (`facing`) oder Boden | `targets`, `action` (`toggle`/`open`/`close`), `once`, `sequence` (ID), `wall_sprite`/`sprite`, `sprite_on`, `text`, `used_text` |
| `plate` | Boden | `targets`, `action`, `once`, `momentary` (beim Verlassen zurück), `sequence`, `text` |
| `sequence` | beliebig | `order` (Schalter-IDs), `targets`, `action` (Standard `open`), `text`, `fail_text` |
| `chest` | Boden, `blocks` | `loot`, `locked`, `key`, `difficulty`, `trap` ({`kind`,`damage`}), `sprite`, `sprite_open` |
| `item` | Boden | `item`, `count`, `name`, `auto_pickup` (Standard true), `sprite` |
| `trap` | Boden | `kind` (`spikes` vordere Reihe, `arrow` ein Opfer, `gas` alle + Gift, `fire` vordere Reihe, `pit` alle + optional Sturz `target_map`/`target_x`/`target_y`/`target_facing`, `alarm` → `group`), `damage`, `hidden`, `difficulty`, `once` (Standard true, Gruben bleiben scharf), `armed` |
| `stairs`, `teleporter` | Boden | `target_map` (Teleporter: Standard aktuelle Karte), `target_x`, `target_y`, `target_facing`, `active`, `text`; verschlossen (nur `stairs`): `locked`, `blocks`, `key` (ID oder Liste, alle nötig, werden nicht verbraucht), `locked_text`, `partial_text`, `unlock_text`, `sprite_open`, `open_sfx`, `open_effects` (Dialog-Effekte) |
| `trigger` | Boden | `text`, `category`, `set_flag`, `flag_value`, `dialog`, `speaker`, `encounter` (Gruppe), `targets`, `once` (Standard true), `requires_flag` |
| `safe_zone` | Rechteck `x`,`y`,`props.w`,`props.h` | – (`DungeonObjects.can_rest_here()`, `LevelRules.is_safe(map, cell)`) |
| `sign` | Wand (`facing`, `wall_sprite`) oder Boden (`sprite`) | `text` |

**Ziele** (`targets`): `"<entity_id>"` (Tür/Gitter/Geheimtür öffnen/schließen,
Falle scharf/entschärft, Teleporter/Treppe/sonstige `active` umschalten, Hebel
umlegen, Trigger auslösen), `"edge:<x>,<y>,<R>"` (beliebige Kante),
`"flag:<name>"` (Game-Flag). Ein geschlossener Kantenwert wird beim ersten Öffnen in
`props.closed_edge` gemerkt (Gitter wird wieder Gitter).

**Party-Zugriff:** `PartyAccess` prüft den `Party`-Autoload per `has_method`/`in`
(Vertrag `docs/interfaces.md`, „Klassen & Party – Erweiterungen v1“): Proben über
`skill_check`, Loot über `pick_up`, Schlüssel über `inventory.count/remove_item`,
Schaden über `members[].take_damage`. Fehlt diese API (Tests, ältere Stände), nutzt
Levels eigene Fallbacks inkl. Vorrat (Savegame-Key `levels`). Gegenstände lösen immer
`Events.item_picked_up` aus.

## Übergänge & Ambiente (#54)

- Treppen, Teleporter und Fallgruben senden `Events.map_change_requested` →
  `Game.load_map` (Engine). Besuchte Karten bleiben mit Zustand in `Game.map_states`.
- `LevelAmbience` (Kind von `DungeonObjects`) bei jedem Kartenwechsel:
  kurzer **Schwarz-Fade** (0,35 s, Eingabesperre `level_fade`; keine Kamera-Tweens),
  **Ortsname** im Log (kein Übergangstext, siehe `docs/story.md` „Wer spricht?“), **Musik/Ambient** aus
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
