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

## Kampf – Ergänzungen (additiv, Bereich Kampf)

Details: [`docs/combat.md`](combat.md).

- `encounter_triggered`: zusätzlich optional `"level": int` (Skalierung) und
  `"monsters": [{"id", "count"}]` statt `"group"`. `count` darf `[min, max]` sein.
- `combat_started(encounter)`: enthält zusätzlich `"enemies": [{id, name, side, group, row, hp, hp_max, sprite, tint}]`.
- `combat_ended(result)`: zusätzlich `"gold": int`, `"materials": {id: n}`,
  `"group"`, `"source"`, `"rounds"`, `"xp_share"`; `loot` = `[{"item", "count", "rarity"}]`.
  Bei `"defeat"` setzt Combat `Game.mode = MENU` (UI zeigt Game Over).
- Statuseffekte zusätzlich: `burn`, `slow`, `fear`, `stun`, `unconscious`, `dead`
  (`turns = -1` = dauerhaft). Definitionen: `data/combat/status_effects.json`.
- `Spells.cast(caster, id, targets, "combat")`: `targets` sind `CombatUnit`s
  (duck-typing wie Character: `hp`, `hp_max`, `mp`, `status`, `take_damage(amount, type)`,
  `heal(amount)`, `get_stat(name)`, `is_alive()`, `display_name`, `source` = Charakter
  oder `null` bei Monstern). `caster` ist der Charakter (Party) bzw. die `CombatUnit`
  (Monster). Rückgabe darf `"log"` (Text) enthalten; Schaden/Heilung liest der Kampf
  aus der HP-Differenz. Kennt `Spells.get_spell(id)` eine ID nicht, nutzt der Kampf
  `data/combat/fallback_spells.json`.
- Optional am Charakter (per `has_method` erkannt): `add_xp(n)`,
  `get_stat("range")` (> 0 = Fernkampf aus hinterer Reihe),
  `get_stat("resist_<typ>")` (Prozent), `get_stat("immune_<status>")` (> 0).
- Optional: `Party.gold` (Gold-Belohnung), `Party.inventory.add_item/remove_item/count`,
  `Idle.add_resource(id: String, amount: float)` (Materialien aus Loot).
- Items im Kampf: `use.effect` im Wirkungsformat aus `docs/combat.md`
  (`heal`, `damage`/`element`, `status`, `cure`, `revive`), `use.target` wie Zauberziele.
- Autoload `Combat`: `start_encounter(enc)`, `in_combat()`, `engine`,
  `submit_command(unit_id, cmd)`, `resolve_round()`, `finish()`, `auto_mode`,
  `presenter`, `simulate(enc, party, options)`, `simulate_batch(source, count, party, options)`,
  `revive(character, hp)`, `list_presets()`, `get_auto_rules(c)`, `set_auto_rules(id, rules_or_preset)`;
  Signale `round_ready(round)`, `round_resolved(events)`, `combat_finished(result)`.
- Karten-Entities: `monster_spawn.props` zusätzlich `move` (`static`|`wander`|`chase`),
  `aggro`, `level`, `sprite_size`; `encounter_zone.props` zusätzlich `w`, `h`, `level`.
  `table` darf eine Tabellen- oder Gruppen-ID sein.
