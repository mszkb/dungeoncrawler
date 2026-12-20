# Schnittstellen zwischen Bereichen (Vertrag v0)

Damit Bereiche parallel arbeiten können, legt dieses Dokument **Minimalverträge**
fest. Der besitzende Bereich implementiert sie (und darf erweitern), alle anderen
dürfen sich darauf verlassen. Änderungen am Vertrag: nur additiv, hier
dokumentieren, im Commit erwähnen.

Wo ein Typ noch nicht existiert, legen Konsumenten einen **Mock im eigenen
Verzeichnis** an (z. B. `tests/combat/mocks/mock_character.gd`), der dieselben
Felder hat.

## Charakter (Besitz: Klassen & Party)

`class_name Character extends Resource` in `scripts/party/character.gd`.

| Feld / Methode | Typ | Bedeutung |
|---|---|---|
| `id` | `String` | eindeutig in der Party |
| `display_name` | `String` | |
| `class_id` | `String` | `warrior`, `mage`, `cleric`, `rogue` (siehe `data/classes/`) |
| `level`, `xp` | `int` | |
| `hp`, `hp_max`, `mp`, `mp_max` | `int` | |
| `attributes` | `Dictionary` | `str`, `dex`, `con`, `int`, `wis`, `cha` → `int` |
| `skills` | `Dictionary` | Skill-ID → Wert |
| `row` | `int` | `0` = vorne, `1` = hinten |
| `status` | `Dictionary` | Statuseffekte (Besitz der Werte: Kampf, Schema: s. u.) |
| `portrait` | `Texture2D` | optional |
| `equipment` | `Dictionary` | Slot → Item-ID |
| `is_alive() -> bool` | | |
| `take_damage(amount: int, type: String) -> int` | | tatsächlicher Schaden |
| `heal(amount: int) -> int` | | tatsächliche Heilung |
| `get_stat(name: String) -> int` | | abgeleitete Werte (`attack`, `defense`, `speed`, `magic` …) |
| `to_dict()` / `static from_dict(d)` | | Savegame |

`Party` (Autoload): `members: Array[Character]`, `get_front_row()`,
`get_back_row()`, `get_alive()`, `add_member(c)`, `remove_member(id)`,
`inventory` (s. Items), `gold: int`. Signal-Weg: `Events.party_changed`,
`Events.character_changed(character)`.

## Item (Besitz: Klassen & Party)

Daten in `data/items/*.json`, Laufzeit als `Dictionary`:
`{"id", "name", "type" ("weapon"|"armor"|"consumable"|"key"|"misc"), "slot",
"icon" (res-Pfad), "value", "stats": {…}, "use": {"effect": …}}`.
`Party.inventory`: `add_item(id, n)`, `remove_item(id, n) -> bool`, `count(id)`.

## Monster (Besitz: Kampf)

Daten in `data/monsters/*.json`:
`{"id", "name", "sprite" (res-Pfad, 64×64), "hp", "attack", "defense", "speed",
"xp", "loot": [...], "abilities": [...], "biome"}`.
Begegnungsgruppen in `data/encounters/*.json`: `{"id", "monsters": [{"id", "count"}]}`.
Karten verweisen per `monster_spawn.props.group` auf eine Gruppen-ID.

## Kampf-Ablauf (Besitz: Kampf)

- Start: `Events.encounter_triggered.emit({"group": "<id>", "source": "map"|"random"|"idle", "entity_id": "…"})`
- Kampf setzt `Game.mode = COMBAT`, emittiert `Events.combat_started(encounter)`.
- Ende: `Events.combat_ended({"result": "victory"|"defeat"|"fled", "xp": int, "loot": [...], "entity_id": "…"})`.
- Auto-Kampf (Idle, #39): `Combat.simulate(encounter, party) -> Dictionary` (gleiches Ergebnisformat, ohne UI).

## Statuseffekte (Besitz: Kampf, genutzt von Zauber)

`character.status[effect_id] = {"turns": int, "power": int, "source": String}`.
IDs: `poison`, `sleep`, `paralyze`, `silence`, `blind`, `shield`, `haste`,
`bless`, `regen` (erweiterbar).

## Zauber (Besitz: Zauber)

Daten in `data/spells/*.json`:
`{"id", "name", "school" ("fire"|"ice"|"lightning"|"arcane"|"holy"|"nature"),
"level", "mp_cost", "target" ("enemy"|"enemy_group"|"all_enemies"|"ally"|"party"|"self"|"none"),
"context" ("combat"|"explore"|"both"), "effect": {…}, "classes": [...], "icon", "vfx", "sfx"}`.
`Spells.get_spell(id) -> Dictionary`, `Spells.known_spells(character) -> Array`,
`Spells.can_cast(character, id) -> bool`,
`Spells.cast(caster, id, targets: Array, context: String) -> Dictionary` (Ergebnis: Log-Text, Schaden/Heilung pro Ziel).

## Dialog (Besitz: Dialoge)

Start: `Events.dialog_requested.emit(dialog_id, speaker_id)`; Dialog setzt
`Game.mode = DIALOG` und emittiert `dialog_started`/`dialog_ended`.
Bedingungen/Effekte arbeiten auf `Game.flags` (`Game.get_flag`, `Game.set_flag`),
`Quests` und `Party` (z. B. Gold, Items). UI holt Knoten über
`Dialog.current_node() -> Dictionary` (`speaker`, `portrait`, `text`, `choices`)
und ruft `Dialog.choose(index)`.

## Idle (Besitz: Idle)

`Idle.resources: Dictionary` (ID → float), `Idle.rates`, `Idle.tick(seconds)`,
`Idle.compute_offline(seconds) -> Dictionary` (Bericht),
Bericht an UI via `Events.idle_report_ready(report)`.

## UI-Einstiegspunkte (Besitz: UI)

Hauptlayout `scenes/ui/game_layout.tscn` enthält die `DungeonView`-Instanz.
Andere Bereiche liefern eigene Panels als Szenen (z. B.
`scenes/ui/…` gehört UI; Kampf-UI #38 liefert `scenes/combat/combat_ui.tscn`,
Dialog-UI #46 liefert `scenes/dialog/dialog_box.tscn`), UI bindet sie ein.
Nachrichten-Log: `Events.log_message(text, category)`.

## Licht (Besitz: Engine)

`Game.set_light_bonus(tiles: float)` → `Events.light_bonus_changed(bonus)`;
`DungeonView` verlängert den hellen Bereich. Die Sichtgrenze bleibt 5 Tiles.

## Klassen & Party – Erweiterungen v1 (Besitz: Klassen & Party)

Additiv zu den Abschnitten *Charakter* und *Item*. Implementierung:
`scripts/party/` (`character.gd`, `party.gd`, `inventory.gd`, `item_db.gd`,
`class_registry.gd`, `character_generator.gd`), Daten `data/classes/`, `data/items/`,
Balancing-Doku `docs/classes.md`.

**Attribute:** Schlüssel bleiben `str dex con int wis cha` (Anzeige: Stärke,
Agilität, Vitalität, Intelligenz, Frömmigkeit, **Glück**). `c.attributes` = Basis,
`c.get_attribute(a)` = effektiv (inkl. Ausrüstung/Modifikatoren).

**Character (zusätzlich):** `race_id`, `portrait_id`, `attribute_points`,
`skill_points`, `modifiers` (Quelle → `{stat: wert}`), Signale `died`,
`leveled_up(level)`, eingebautes `changed`.
- Stats: `get_stat()` kennt `attack defense speed magic hit evasion crit carry
  resist_<typ> hp_max mp_max level` + Attribute. `hit/evasion/crit/resist_*` in %.
- `add_modifier(source, stats)`, `remove_modifier(source)`, `recalculate()`.
- `restore_mp(n)`, `spend_mp(n) -> bool`, `revive(hp) -> bool`, `full_restore()`,
  `has_status(id)`, `clear_status(id)`. `take_damage` wendet `resist_<type>` an (max. 90 %, min. 1).
- Level: `add_xp(n) -> int` (Level-Ups automatisch), `xp_to_next()`,
  `spend_attribute_point(a)`, `learn_skill(id)`, `can_learn_skill(id)`,
  `skill_learn_block_reason(id)`, `learnable_skills()`, `get_skill_rank(id)`.
- Kampf: `get_weapon() -> Dictionary`, `get_damage_range() -> Vector2i`,
  `get_damage_type()`, `attack_range()` (`melee`/`reach`/`ranged`),
  `can_attack_from_row()` (Nahkampf nur aus Reihe 0), `can_use_skill(id)`.
  Aktive Fähigkeiten stehen in `data/classes/skills.json` (`type: active`,
  `effect: {kind: …}`) – **Kampf wertet `effect` aus**, Party liefert nur Daten.
- Zauber: `get_spell_schools() -> Array`, `max_spell_level() -> int`,
  `can_cast_school(school)`; statisch `ClassRegistry.spell_schools(class_id)`,
  `ClassRegistry.max_spell_level(class_id, level)`. Tabelle `spell_levels` in
  `data/classes/<klasse>.json`. Zauber filtert damit (Schule ∈ Schulen, Stufe ≤ max).
- Utility-Proben: `skill_chance(id) -> int` (%), für `disarm_traps`, `pick_locks`, `find_secret`.
- Biom-Boni: `Character.current_biome` (setzt Party bei `map_loaded`).

**Party (zusätzlich):** `reset()`, `start_new_party(members)` (Startitems, 100 Gold,
Proviant), `get_member(id)`, `get_dead()`, `is_wiped()`, `size()`, `is_full()`,
`set_row(id, row) -> bool` (vorne max. 3), `swap_members(a, b)`, `move_member(id, i)`,
`auto_formation()`, `award_xp(total) -> {id: level_ups}`, `set_gold/add_gold/spend_gold`,
`pick_up(item_id, n)` (Inventar + `Events.item_picked_up` + Log; `"gold"` = Gold),
`equip(c, item_id)`, `unequip(c, slot)`, `use_item(item_id, target) -> {ok, text}`,
`rest() -> {ok, text, hours, healed, cost}`, `rest_block_reason()`, `revive(c, pay_gold)`,
`revive_cost(c)`, `best_at(skill_id)`, `skill_check(skill_id, difficulty, rng) ->
{success, character, chance}` (für Levels: Fallen, Schlösser, Geheimtüren).
Signale am Autoload: `member_added`, `member_removed`, `formation_changed`,
`gold_changed(gold)`, `character_leveled_up(c, level)` (Level-Up-UI #19), `rested(report)`.
- Neues globales Signal **`Events.party_wiped`** (alle tot → Game-Over).
- **Kampfbelohnung:** Party hört auf `Events.combat_ended`; bei `"victory"` werden
  `xp` gleichmäßig auf Lebende verteilt und `loot` (`"item_id"` oder
  `{"id", "count"}`, `"gold"` erlaubt) sowie optional `gold` gutgeschrieben.
  **Kampf schreibt XP/Beute also nicht selbst gut** (abschaltbar: `Party.auto_award_combat = false`).

**Items (zusätzlich):** Felder `category` (`sword axe mace dagger spear staff bow sling`,
Rüstung `robe light medium heavy shield jewelry`), `weight`, `description`; Waffen
`damage: {min, max, type}`, `range`, `two_handed`. Slots: `weapon offhand head body
hands feet accessory`. `stats` darf auch Attribute (`wis`, `con` …) und `hp_max`/`mp_max`
enthalten. `use.effect`: `heal`, `restore_mp`, `cure` (`status: [...]`), `revive`
(`fraction`), `light` (→ `Game.set_light_bonus`), `rest_supply`.
`ItemDB.get_item(id)`, `ItemDB.has_item(id)`, `ItemDB.get_icon(id) -> Texture2D|null`
(Icon fehlt → UI zeigt Platzhalter), `ItemDB.register(item)` (Laufzeit/Tests).
`Inventory`: zusätzlich `has(id, n)`, `list_ids(type)`, `total_weight()`, Signal `changed(id, count)`.

**Charakter-Generator (#31):** Szene `scenes/party/character_creation.tscn`
(Control, 480×270). Signale `party_created(members: Array[Character])` und
`cancelled`. Mit `commit_to_party = true` (Standard) ruft die Szene vorher
`Party.start_new_party(members)` auf; `start_preset` = Start-Preset (`"classic"`).
Der UI-Bereich instanziiert sie aus dem Hauptmenü und wechselt nach
`party_created` ins Spiel. Ohne eigenes Theme setzt die Szene eine 8-px-Fallback-Schrift.
