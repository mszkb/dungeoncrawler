# Zaubersystem (Bereich Zauber, #40–#44)

Autoload `Spells` (`scripts/spells/spells.gd`), Hilfsklassen in `scripts/spells/`,
Daten in `data/spells/*.json`, Tests in `tests/spells/`.

## Entscheidung: Mana statt Zauberstufen-Charges (#40)

Wir nutzen **Mana-Punkte** (`Character.mp` / `mp_max`, Vertrag „Charakter“).
Begründung: Der Vertrag sieht MP bereits vor, Regeneration lässt sich nahtlos mit
Rasten und Idle-Fortschritt verbinden, und das UI braucht nur einen Balken.
Die Wizardry-Idee der **Zauberstufen** bleibt erhalten: Jeder Zauber hat eine
Stufe (`level`), die ein Charakter erst ab einem bestimmten Level wirken kann.

| Zauberstufe | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|
| ab Charakterlevel (Standard) | 1 | 3 | 5 | 7 | 9 | 11 | 13 |

Der Bereich Klassen & Party kann das pro Klasse überschreiben:
`data/classes/<class_id>.json` → `"spell_progression": [1, 3, 5, 7]`
(Charakterlevel je Zauberstufe). Klassen: Magier = Feuer/Eis/Blitz/Arkan,
Kleriker = Heilig (inkl. Schutzzauber, `category: "protection"`).

## Datenformat

Datei: einzelner Zauber, Array, oder `{"school": "<Standard>", "spells": [...]}`.

| Feld | Pflicht | Bedeutung |
|---|---|---|
| `id` | ja | eindeutig |
| `name`, `description` | | Spieltexte (Deutsch) |
| `school` | ja* | `fire`, `ice`, `lightning`, `arcane`, `holy`, `nature` (*oder Datei-Standard) |
| `category` | | `attack`, `healing`, `protection`, `support`, `utility` (UI-Gruppierung) |
| `level` | | Zauberstufe (≥ 1) |
| `mp_cost` | | Manakosten |
| `target` | | `enemy`, `enemy_group`, `enemy_row`, `all_enemies`, `ally`, `party`, `self`, `none` |
| `context` | | `combat`, `explore`, `both` |
| `classes` | | Klassen-IDs, die den Zauber lernen können |
| `learn` | | `level` (automatisch bei Stufe), `scroll`, `teacher` (über `learn_spell`) |
| `effect` | ja | Effekt-Objekt oder Array von Effekten (s. u.) |
| `icon` | | `res://assets/gfx/icons/spells/<id>.png` (docs/assets.md) |
| `vfx` | | prozeduraler Stil: `bolt`, `burst`, `beam`, `mist`, `flash`, `sparkle`, `shield`, `light` |
| `vfx_sprite` | | optional Sprite-Streifen (64×64-Frames), sonst Standard je Schule |
| `sfx` | | optional, sonst `res://assets/sfx/spell_<school>.ogg` bzw. `spell_heal`/`spell_buff` |

### Effekte

| `type` | Felder | Wirkung |
|---|---|---|
| `damage` | `power`, `variance`, `scale` (Bonus-Faktor), `element`, `ignore_armor`, `falloff`, `bonus: {tag: faktor}`, `apply: {status…}` | Schaden je Ziel |
| `heal` | `power`, `variance`, `scale` | Heilung (nur Lebende) |
| `status` | `status`, `turns`, `power`, `chance` (%) | setzt `status[id] = {"turns","power","source"}` |
| `cure` | `statuses` (`["all"]` = alle negativen) | entfernt Statuseffekte |
| `revive` | `hp_percent` | belebt Tote mit Anteil der max. HP |
| `light` | `tiles`, `steps` | `Game.set_light_bonus(tiles)` für `steps` Schritte |
| `detect` | `radius`, `secrets`, `traps` | Geheimtüren → Türen, versteckte Fallen markieren |
| `teleport` | `mode`: `entrance`, `home`, `mark`, `recall` | `Events.map_change_requested` |
| `levitate` | `steps` | `Spells.is_levitating()` für `steps` Schritte |

**Formeln.** Wurf = `power + rand(0..variance) + round(bonus * scale)`.
Bonus = `get_stat("magic")`, falls > 0, sonst `max(0, (Attribut − 10) / 2) + level / 2`
(Attribut: `int` für Feuer/Eis/Blitz/Arkan, `wis` für Heilig/Natur).
Schaden − `defense / 2` (außer `ignore_armor`), × `resist[element]`, × `bonus[tag]`,
mindestens 1 (0 bei Immunität). `falloff` mindert je weiterem Ziel (Kettenblitz).

## API (Autoload `Spells`)

```gdscript
Spells.get_spell(id) -> Dictionary            # {} wenn unbekannt
Spells.list_spells(school, class_id, context) -> Array[String]
Spells.known_spells(character) -> Array       # IDs
Spells.max_spell_level(character) -> int
Spells.can_learn(character, id) / learn_spell(character, id) -> bool
Spells.can_cast(character, id, context := "") -> bool
Spells.cast_check(character, id, context := "") -> String   # "" | no_mp | silence | ...
Spells.reason_text(reason) -> String
Spells.cast(caster, id, targets := [], context := "") -> Dictionary
Spells.regenerate(character, seconds, mult := 1.0) -> int
Spells.regenerate_party(seconds, mult := 1.0) -> int
Spells.rest(seconds := 60.0) -> int           # x12, Taste "rest" (UI ruft auf)
Spells.restore_mp(character, amount) -> int   # Tränke
Spells.regen_multiplier                        # Idle-Upgrades
Spells.is_levitating() / has_party_effect(id) / party_effect_steps(id)
```

`cast` zieht MP ab, löst Ziele auf (`self` → Zaubernder, `party` ohne Ziele → lebende
Party, `none` → keine), wendet die Effekte an, emittiert `Events.spell_cast`,
`Events.message_logged` und (für Charaktere) `Events.character_changed`, spielt
VFX/SFX und gibt zurück:

```gdscript
{"ok": true, "spell_id": "fireball", "spell_name": "Feuerball", "caster": c,
 "context": "combat", "mp_cost": 7, "reason": "", "log": "Anna wirkt Feuerball. ...",
 "lines": [...], "utility": {},
 "targets": [{"target": m, "name": "Ratte", "damage": 9, "heal": 0, "status_added": [],
              "status_removed": [], "resisted": [], "revived": false, "killed": true}]}
```

Bei Misserfolg: `ok = false`, `reason` gesetzt, keine MP-Kosten.

## Mana-Regeneration

- Passiv im Modus `EXPLORE`: volles Mana in 900 s, +5 % je Attributbonus-Punkt
  (höheres von Int/Wis). Abschaltbar mit `Spells.passive_regen = false`.
- Rasten: `Spells.rest()` (×12). Idle/Offline: `Spells.regenerate_party(sekunden)`.
- Bruchteile werden pro Charakter gesammelt, Tote regenerieren nicht.

## Savegame

Provider `spells`: gelernte Zauber (pro Charakter-ID), laufende
Erkundungseffekte (Licht, Schweben), Teleport-Anker.

## Erkundungszauber (#43)

Wirken außerhalb des Kampfes (`context = "explore"`), typischerweise mit `target: "none"`:

| Zauber | Klasse | Wirkung |
|---|---|---|
| Licht / Irrlicht | Kleriker / Magier | `Game.set_light_bonus(1.5 / 2.5)` für 120 / 250 Schritte, stärkeres gewinnt |
| Gefahr spüren | Kleriker | versteckte Fallen im Umkreis 4 |
| Geheimnisse aufspüren | Magier | Geheimtüren (`Edge.SECRET` → `Edge.DOOR` via `Game.set_edge`) und Fallen, Umkreis 3 |
| Schweben | Magier | 40 Schritte `Spells.is_levitating()` |
| Heimkehr | Kleriker | zum Startpunkt der aktuellen Karte |
| Markieren / Rückruf | Magier (Schriftrolle) | Anker setzen / dorthin teleportieren (auch kartenübergreifend) |

- Schritte zählen über `Events.cell_entered` (nur echte Bewegung, Drehen zählt nicht).
- Fallen: Entities vom Typ `trap` mit `props.hidden = true` (oder andere mit
  `props.hidden`) bekommen `hidden = false`, `detected = true`, danach
  `Events.entity_changed.emit(id)` – Levels entscheidet über Darstellung/Entschärfen.
- Teleport läuft über `Events.map_change_requested` (Game lädt verzögert).
- **Für Levels (Rätsel):** `Spells.is_levitating()` vor Gruben/Druckplatten abfragen;
  auf `Events.spell_cast(caster, spell_id, targets)` hören, um Zauber-Rätsel
  (z. B. „Licht im dunklen Raum“) auszulösen. Hinweis: Licht setzt
  `Game.light_bonus` direkt; wenn Fackeln ebenfalls den Bonus setzen, gewinnt der
  zuletzt gesetzte Wert (gemeinsame Verwaltung ggf. später in `Game`).
