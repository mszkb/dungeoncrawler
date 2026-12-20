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

**Erweiterung (Idle, additiv):** Design in `docs/idle-design.md`.

| Methode / Feld | Bedeutung |
|---|---|
| `Idle.compute_offline(seconds, apply := true, emit_report := true)` | `apply=false` = Vorschau |
| `Idle.last_report` | letzter Bericht (für später geöffnete UI) |
| `Idle.engine` | `IdleEngine` (Definitionen: `resource_defs/order`, `source_defs/order`, `upgrade_defs/order`, `upgrade_level(id)`, `is_source_unlocked(id)`, `mastery`) |
| `Idle.upgrade_cost(id) -> Dictionary`, `can_buy_upgrade(id)`, `buy_upgrade(id) -> bool` | Lager-Upgrades |
| `Idle.get_bonus(key) -> float` | Dungeon-Boni aus dem Lager: `attack`, `defense`, `magic`, `hp_max`, `light` – Party/Kampf/Engine addieren sie selbst |
| `Idle.unlock_source(id)`, `Idle.check_unlocks()` | Quellen; automatisch per Flag `area_cleared_<map_id>` oder Erkundungsgrad |
| `Idle.format_number(v) -> String` | `1.23K`, `4.50M`, `7.89B`, `1.00T`, `1.00aa` … |
| `Idle.start_auto_explore(source := "") -> bool`, `stop_auto_explore(reason)`, `is_auto_exploring()`, `can_auto_explore() -> String` | Auto-Erkundung (#59), setzt `Game.mode = IDLE` |
| Signale `Idle.resources_changed(res)`, `rates_changed(rates)`, `source_unlocked(id)`, `upgrade_bought(id, level)` | für die Idle-UI |
| Signale `Idle.auto_run.run_started(source)`, `run_step(pos, facing)`, `run_finished(summary)` | Auto-Erkundung |

Bericht (`idle_report_ready`, Beispiel `data/idle/example_report.json`):
`{"seconds_raw", "seconds_counted", "cap_seconds", "capped", "efficiency",
"gains": {res: float}, "runs": {source: int}, "clock_warning": ""|"negative"|"too_large",
"applied", "resources_after", "lines": [deutsche Textzeilen]}`.
`IdleReportPanel` (`scripts/idle/idle_report_panel.gd`) ist ein einbindbares Referenz-Panel.
Auto-Kampf ruft `Combat.simulate(encounter, party)` mit
`encounter = {"group", "source": "idle", "entity_id"?}`; solange es fehlt: `IdleCombatMock`.

## UI-Einstiegspunkte (Besitz: UI)

Hauptlayout `scenes/ui/game_layout.tscn` enthält die `DungeonView`-Instanz.
Andere Bereiche liefern eigene Panels als Szenen (z. B.
`scenes/ui/…` gehört UI; Kampf-UI #38 liefert `scenes/combat/combat_ui.tscn`,
Dialog-UI #46 liefert `scenes/dialog/dialog_box.tscn`), UI bindet sie ein.
Nachrichten-Log: `Events.log_message(text, category)`.

## Licht (Besitz: Engine)

`Game.set_light_bonus(tiles: float)` → `Events.light_bonus_changed(bonus)`;
`DungeonView` verlängert den hellen Bereich. Die Sichtgrenze bleibt 5 Tiles.
