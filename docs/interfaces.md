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

`Game.set_light_bonus(tiles: float, source := "default")` → `Events.light_bonus_changed(bonus)`.
Pro Quelle (`"torch"`, `"spell"` …) ein Wert, wirksam ist der stärkste (`Game.light_bonus`);
`0` entfernt die Quelle.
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
(Control, 640×360). Signale `party_created(members: Array[Character])` und
`cancelled`. Mit `commit_to_party = true` (Standard) ruft die Szene vorher
`Party.start_new_party(members)` auf; `start_preset` = Start-Preset (`"classic"`).
Der UI-Bereich instanziiert sie aus dem Hauptmenü und wechselt nach
`party_created` ins Spiel. Ohne eigenes Theme setzt die Szene eine 8-px-Fallback-Schrift.

## Zauber – Erweiterungen v1 (additiv, Bereich Zauber)

- Zusätzliches Ziel `"enemy_row"` (eine Gegnerreihe, z. B. Blitzschlag); die Zielwahl
  trifft weiterhin Kampf/UI, `Spells.cast` wirkt auf alle übergebenen Ziele.
- Zusätzliche Felder: `description`, `category` (`attack`|`healing`|`protection`|`support`|`utility`),
  `learn` (`level`|`scroll`|`teacher`), `vfx_sprite`. `effect` darf ein Objekt oder ein Array sein.
- `known_spells` liefert Zauber-**IDs**; `can_cast(character, id, context := "")`
  (leer = aus `Game.mode`). `cast_check(...) -> String` liefert den Ablehnungsgrund.
- Neuer Status `slow` (Eis). Zauber setzen `status[id] = {"turns", "power", "source": <spell_id>}`.
- Gegner dürfen Objekte **oder** Dictionaries sein (`hp`, `hp_max`, `defense`, `status`,
  optional `resist: {element: faktor}`, `immune: [status]`, `tags: ["undead"]`).
- Mana: `Spells.regenerate(character, seconds, mult := 1.0) -> int`,
  `regenerate_party(seconds, mult)`, `rest(seconds)`, `restore_mp(character, n)`,
  `regen_multiplier` (Idle-Upgrades). Lernen: `learn_spell(character, id) -> bool`.
- Erkundung: `Spells.is_levitating()` (Levels: Gruben/Platten ignorieren),
  `has_party_effect(id)`, `party_effect_steps(id)`. Details: `docs/spells.md`.

**Item-Aliase & Story-Items (Klassen & Party):** `data/items/*.json` darf Aliase
enthalten: `{"id": "healing_potion", "alias_of": "potion_heal"}`. `ItemDB.get_item`,
`has_item` und `Party.inventory` (`add_item`, `remove_item`, `count`) lösen Aliase auf;
gespeichert wird immer die kanonische ID (`ItemDB.canonical(id)`). Aliase:
`healing_potion`/`potion_health`→`potion_heal`, `mana_potion`→`potion_mana`,
`rations`→`ration`, `potion_antidote`→`antidote`, `shield`→`wooden_shield`,
`amulet`→`amulet_wisdom`. Levels-Items: `forest_key`, `cellar_key`, `wine_key`,
`seal_sun`, `seal_moon`, `seal_star` (quest), `herb` (Heilkraut, 10 HP),
`scroll` (Schriftrolle der Klarheit, 10 MP).
Story-Items (docs/story.md): `fog_herb`, `cage_key`, `ulf_ring`, `crowbar`,
`vault_key`, `names_book` (Questgegenstände tragen `"quest": true`), `torch` existiert.
Zauberstufen: `spell_progression` (Format Bereich Zauber) und `spell_levels` stehen
beide in `data/classes/<id>.json` und stimmen überein.

## Dialog & Quests – Ergänzungen (Besitz: Dialoge, additiv)

- `Dialog.current_node()` → `{"id", "dialog", "speaker", "speaker_id", "portrait", "text",
  "choices": [{"text", "enabled", "auto"}], "can_ask", "shop"}`. Ohne eigene
  Antworten enthält `choices` genau eine `auto`-Antwort („Weiter“/„Ende“), die UI
  ruft also immer `choose(index)` auf.
- `Dialog.node_changed(node)` (Signal am Autoload) meldet jeden neuen Knoten.
  `Dialog.ask(keyword)` stellt eine Stichwort-Frage, `Dialog.end()` bricht ab,
  `Dialog.is_active()` fragt den Zustand ab.
- `Dialog.show_text(text, speaker_name = "", portrait = "")` zeigt einen Mini-Dialog
  (z. B. für Schilder, Inschriften und Schriftrollen des Levels-Bereichs).
- Kampf aus einem Dialog: `Events.encounter_triggered` mit `{"group", "source": "dialog",
  "entity_id": <NPC-ID>}`. Dialog wertet `Events.combat_ended` mit derselben
  `entity_id` aus (z. B. Boss besiegt → Outro).
- NPC-Entities: `props.dialog` oder `props.text`, optional `props.requires_flag` /
  `props.hidden_flag` (Dialog fügt NPCs hinzu oder entfernt sie selbst).
- `Quests`: `start(id)`, `set_stage(id, n)`, `advance(id)`, `complete(id)`, `fail(id)`,
  `get_state(id)` (`inactive`/`active`/`done`/`failed`), `get_stage(id)`,
  `journal_entries()`, Signal `journal_changed`, global `Events.quest_updated(id)`.
- UI-Szenen: `scenes/dialog/dialog_box.tscn` (blendet sich selbst ein und aus),
  `scenes/dialog/journal.tscn` (Taste `open_journal` = J, oder `open()`/`close()`).
- Formate: `data/dialogs/README.md`, `data/quests/README.md`.
- **Forscherbuch** (Autoload `Research`, additiv): `has_find(id)`, `add_find(id)`,
  `found_ids()`, `question_ids()`, `laid(frage)`, `toggle_laid(frage, fund)`,
  `can_interpret(frage)`, `choose_reading(frage, deutung)`, `reading(frage)`,
  `struck(frage)`, `open_traces(map)`, Signal `changed`. Speicherabschnitt `research`;
  fehlt er (Stände vor dem Buch), entstehen die Funde aus den geführten Gesprächen.
- `Quests.todo(id)` (additiv): ein Satz, was gerade offen ist, "" wenn nichts; auch als `todo` in
  `journal_entries()`. `DialogKeywords.mark(text, eintrag, benutzt)` liefert BBCode mit
  unterstrichenen Stichwörtern, `words(text, eintrag)` nur die Wörter.
- **Neuigkeiten** (`Research`, additiv): `news_count()`, `latest_news()`, `see_news()`, Signal
  `news_changed(added)`; `is_unread(key)`/`mark_read(key)` mit Fund-ID, `question:<id>` oder
  `quest:<id>`. Speicherfeld `news`; fehlt es, gibt es kein Siegel.
- `Events.entity_examined(entity_id)`: Schild gelesen oder Trigger ausgelöst (Levels).
- Dialog-Bedingungen `{"reading": frage, "is": deutung}` und `{"find": id}`, Effekt
  `{"find": id}`; `Dialog.has_seen("dialog:knoten")`.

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
- Genutzt am Charakter (per `has_method` erkannt): `attack_range()`,
  `get_damage_range()`, `get_damage_type()`, `get_stat("hit"|"evasion"|"crit"|…)`,
  `can_use_skill(id)`, `get_skill_rank(id)`; ohne diese (Mock) `get_stat("range")` > 0
  = Fernkampf. Aktive Fähigkeiten (`skills.json`, `effect.kind`) wertet `CombatSkills` aus.
- Belohnung: XP/Gold/Beute schreibt **Party** bei `combat_ended` gut; Kampf nur ohne
  echte Party (Mock). `loot`-Einträge enthalten `id` und `item` (gleiche ID).
  Optional `Idle.add_resource(id: String, amount: float)` (Materialien aus Loot),
  `Idle.get_bonus("attack"|"defense"|"magic")` fließt in die Kampfwerte ein.
- Gruppen/Tabellen dürfen Aliase sein (`alias_of`). Story-Flag `velmor_weakened`
  schwächt `vault_boss` (`weaken_flag`/`weaken_scale` in der Gruppe).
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

## UI-Erwartungen (optional, Besitz: UI) – Nachtrag v0.1

Die UI (`scripts/ui/`) greift per Duck-Typing auf die Autoloads zu (seit dem Merge
von `claude/integration` auf die echten Party/Character/ItemDB/Idle/Spells/Dialog-APIs)
und nutzt Mocks (`scripts/ui/mocks/`) nur noch, wenn ein Vertrag nicht erfüllt ist
(`UiData.has_real_party()`: `Party.get_alive()` + `members`; `UiData.has_real_idle()`:
`Idle.tick()` + `resources`). Alles hier ist **optional**; fehlt es, greift ein Fallback.

| Wer | Methode / Feld | Zweck in der UI |
|---|---|---|
| `Party.inventory` | `get_items() -> Array[{"id", "count"}]` **oder** `items` (Dictionary ID → Anzahl) | Inventar-Raster (#18) |
| `Party` | `create_default_party()` | Neues Spiel ohne Charakter-Generator; sonst `Character.from_dict()` mit Standardwerten |
| `Party` | `rest()` | Aktionsleiste „Rasten“ / Taste R |
| `Party` | `use_item(item_id, character) -> bool`, `sell_item(item_id) -> bool` | sonst wendet die UI `use.effect` (`heal`, `mana`, `light`) selbst an bzw. verkauft zum halben `value` |
| `Character` | `equip(item_id, slot)`, `unequip(slot)` | sonst setzt die UI `equipment[slot]` und bucht das Inventar um |
| `Character` | `attribute_points`, `skill_points: int` | Level-Up-Dialog (#19), „+“ in der Party-Leiste |
| `Character` | `apply_level_up({"attributes": {…}, "skills": {…}})` | sonst addiert die UI direkt |
| `Character` | `xp_to_next_level() -> int` oder `xp_next` | EP-Balken (Fallback: `level * 100`) |
| `Character` | `resistances: Dictionary` oder `get_stat("res_<schule>")` | Resistenzen im Charakterbogen |
| Item-JSON | `rarity` (`common`…`legendary`), `requires` (`{"str": 12, "class": [...]}`), `description` | Tooltip-Farbe, Anforderungen |
| Ausrüstungs-Slots | `head`, `amulet`, `body`, `hand_r`, `hand_l`, `legs`, `feet`, `ring_1`, `ring_2` (Item-`slot` auch `hand`/`ring`) | Paperdoll |
| `Idle` | `get_upgrades() -> [{id, name, level, max_level, cost: {res: n}, description}]`, `buy_upgrade(id) -> bool`, `can_buy(id)`, `display_name(res_id)` | Basis-Screen (#22) |
| `Idle` | Bericht für `Events.idle_report_ready`: `{"seconds", "gains": {res: n}, "events": [String]}` | „Willkommen zurück“ |
| Kampf-UI (#38) | `scenes/combat/combat_ui.tscn`, `view_rect`/`party_rect`/`log_rect` | liegt im `GameLayout/FullOverlay`, Rechtecke auf das UI-Layout gesetzt, blendet sich selbst ein; die HUD-Kampfleiste erscheint nur ohne Kampf-UI (Angriff/Abwehr/Auto/Fliehen über `Combat.submit_command`, `engine.auto_fill_commands()`, `resolve_round()`, `auto_mode`); Game-Over auch bei `combat_ended` `"defeat"` |
| Auto-Kampf (#39) | `Combat.list_presets()`, `set_auto_rules(id, preset_id)`, `get_auto_rules(c)` | Auswahl „Auto-Kampf“ im Charakterbogen |
| Grafik & Audio | `assets/fonts/Alegreya-SemiBold.ttf` (12 px, Zeilenhöhe per FontVariation auf 12 px), `Alegreya-ExtraBold.ttf` (Überschriften), `icons/ui/*`, Portraits über `Character.get_portrait()`, `Audio.ui(id)` (`ui_click`, `ui_open`, `ui_close`, `ui_confirm`, `ui_cancel`, `ui_error`, `level_up`) | Theme `ui/theme.tres`, Buttons, Fenster, Level-Up |
| Charakter-Generator (#31) | Signal `finished`/`party_created`/`completed`/`confirmed`/`done` bzw. `cancelled`/`back` | Ablauf Titel → Spiel; Party muss danach in `Party` stehen |
| Zauberbuch | `scenes/spells/spell_menu.tscn` (`SpellMenu.open()`, Signal `closed`) | Taste B / Aktionsleiste, gerahmt von `scenes/ui/spellbook_screen.tscn` |
| Rasten | `Party.rest()` (→ `{ok, text}`), danach `Spells.rest()` | Taste R / Aktionsleiste |
| Level-Up | `Party.character_leveled_up(c, level)` | öffnet `level_up_dialog` (nach dem Kampf, nacheinander); nutzt `spend_attribute_point`/`learn_skill` |
| Game-Over | `Events.party_wiped` | `scenes/ui/game_over_screen.tscn` (letzten Stand laden / Hauptmenü) |
| Dialog | `scenes/dialog/dialog_box.tscn`, `scenes/dialog/journal.tscn` | Dialog-Box im Text-Modus des unteren Rands (`GameLayout/%TextHost`, 632×98), Journal in der Mitte (`%OverlayHost`), selbstverwaltet; Journal auch im Pausemenü; nach der Party-Erstellung `Events.dialog_requested("intro", "")` |
| Idle (echt) | `Idle.engine.upgrade_order/upgrade_defs/upgrade_level`, `upgrade_cost`, `can_buy_upgrade`, `buy_upgrade`, `start_auto_explore`/`can_auto_explore`, Bericht `lines` | Basis-Screen, „Willkommen zurück“ |

Wiederverwendbar für andere Bereiche: `UiConfirm.ask(parent, text)` (await `answered`),
`UiTextbox` (`UiScreenHost.open("textbox").show_message(text, speaker)`),
`UiTypewriter`, `UiTooltip.build(bbcode)`, `UiInputHints.hint(action, text)`,
`UiScreen` (modale Fenster mit Input-Sperre). Details: [`docs/ui.md`](ui.md).

## Rahmen & Text-Modus (Besitz: UI) – Nachtrag #72

Bildschirm 640×360, Aufteilung in [`docs/ui-layout.md`](ui-layout.md). Additiv:

- **`Events.flavor_text(text, speaker)`**: Text für den Text-Modus des unteren Rands.
  `DungeonObjects` sendet beim Benutzen alles Gesagte gesammelt (Schild, Truhe,
  verschlossene Tür, Hebel-/Platten-Text); Routine (`_say(…, "info", false)`) und
  Anlaufen bleiben nur im Log. Die UI zeigt den Text über `Dialog.show_text`, aber
  nur im Modus `EXPLORE` und wenn kein Dialog läuft.
- **`UiBottomBar`** (`GameLayout.bottom`): `push_text(owner)` / `pop_text(owner)` /
  `reset_text()`, `set_combat(on)`, `show_flavor(text, speaker)`, Signal
  `mode_changed(mode)` mit `Mode.CONTROLS | TEXT | COMBAT`. Dialoge schalten über
  `Events.dialog_started`/`dialog_ended` selbst um.
- **Kampf-UI**: zusätzlich `menu_rect` (Befehlsmenü) und `party_rect_for`
  (Callable(CombatUnit) -> Rect2); ohne sie bleibt das alte Verhalten.
- **Fenster**: `UiScreenHost.content_rect` (im Spiel die Mitte 400×250),
  `UiScreen.fit_to(rect)` / `layout_for(rect)`.

## Welt: Zeit & Wetter (Besitz: Grafik/Welt) – Nachtrag #76

Autoload `World` (siehe [`docs/world.md`](world.md)): `minutes`, `phase()`, `tags()`,
`has_tag(tag)`, `atmosphere()`, `advance(m)`, `set_time_of_day(h)`, `clock_text()`.
Signal `Events.world_time_changed(minutes, phase)`. Andere Bereiche lesen nur und
fragen Bedingungen ausschließlich über `World.tags()` ab.


## Überleben: Fackeln, Proviant, Rasten – Nachtrag Paket D

Regeln: [`docs/survival.md`](survival.md). Autoload `Survival` (`scripts/survival/`).
- `Survival.rest()` ist der Einstieg fürs Rasten (Risiko, Überfall); `rest_info()` liefert die
  Vorschau. `Party.rest(options)` bleibt als Baustein ohne Risiko (`cost`, `cap`, `hours`);
  der Bericht hat zusätzlich `minutes`.
- `toggle_torch()`, `torch_lit`, `torch_left`, `torch_count()`, `food_count()`,
  `hunger_state()`, Signal `changed`. Lichtquelle in `Game.light_sources`: `party_torch`.
- `Game.sight_limit` / `Game.set_sight_limit(tiles)` → `Events.sight_limit_changed(tiles)`:
  Sicht im Dunkeln, höchstens 5. Gilt für Renderer und Automap.
- Überfall: `encounter_triggered` mit `"source": "rest"`.
- Sichere Orte: `LevelRules.safe_zone_at/safe_text/is_safe`, `Survival.safety_text()`;
  `Events.rest_requested` öffnet das Rast-Fenster (Lagerfeuer benutzt). Neue Karten brauchen
  mindestens zwei sichere Orte (`tests/survival/test_survival.gd` in die Liste aufnehmen).
- **Neue Karten/Biome:** dunkel, sobald das Biom eine Decke hat (`meta.dark` übersteuert).
  Überfalltabelle je Biom oder Karte in `data/survival/survival.json` eintragen
  (`rest.biomes` / `rest.maps`), Rastplätze wie bisher als `safe_zone`.

## Wasser (Besitz: Engine/Grafik) – Nachtrag #81

Siehe ADR 0003 (Wasser). Zellen `DungeonMap.Cell.WATER_DEEP` (`~`) und `WATER_SHALLOW` (`;`).
- `DungeonMap.is_walkable(p)` ist für tiefes Wasser **falsch** (Wegsuche, Validator,
  Gegner, Idle meiden es); neu `is_deep_water(p)`, `is_water(p)`.
- `GridMover.block_reason` liefert `"water"`, außer `can_traverse("water")`;
  Hook `GridMover.traverse_check: Callable(kind) -> bool` (leer = `Party.can_traverse`).
- `Party.can_traverse(kind)`: Flag `traverse_<kind>`, Mitglied mit Fähigkeit aus
  `Party.TRAVERSE_SKILLS` (`water` → `swim`) oder Item mit `"traverse": ["water"]` (Boot).
- `World.local_tags()`: `terrain:shallow` (im Flachwasser), `terrain:water` (Wasser in den
  8 Nachbarfeldern). Der Kampf übernimmt sie zusätzlich zu `World.tags()`.
- Validator: Entities mit Prop `"requires_traverse": "water"` dürfen hinter Wasser liegen
  (Prüfung: mit Boot/Schwimmen erreichbar).
- Renderer: `BiomeTheme.water_tex`, `water_tex_2`, `water_shallow_tex`, `shallow_ground_mix`,
  `water_reflect`; leer = Platzhalter `assets/gfx/placeholder/water*.png`. Ufer:
  `shore_edge` (Streifen auf dem Landfeld, Wasserseite oben), `shore_corner` (Wasser oben
  links); `water_clutter`/`water_clutter_per_cell` (Schilf, Steine an Landkanten).
- Audio: `BiomeTheme.water_loop` spielt in bis zu 3 Feldern Abstand zum Wasser
  (`Audio.water_level_at(map, pos)` → 1,0/0,6/0,3); Schritte im Wasser `splash_1..2`.
- Item-Feld `"traverse": ["water"]` (z. B. `boat`, „Faltboot“; im Wald in der Spinnentruhe).

## Dauertag und erste Nacht (Besitz: Welt/Story) – Nachtrag

- `World.night_free: bool`, `World.release_night()`. Solange `false`, liefern `phase()`, `tags()`
  und `atmosphere()` immer Tag. Auslöser ist das Flag `night_flag` aus `data/world/time.json`.
- `Events.first_night_began()`: einmal, nur wenn vorher Dauertag war. Flag `first_night`.
- `stairs` mit `props.locked`: siehe `docs/level-design.md`.
- Funde können `items` als Auslöser haben (`data/finds/README.md`), Fragen `open: true`.
- `keepsakes` in `data/classes/progression.json`: Gegenstände, die jede Gruppe besitzt, auch in
  alten Spielständen.

## Spielstart (Besitz: Story/UI) – Nachtrag

- `game/opening_map` (`inn_1`): Karte nach der Gruppenerstellung. `game/start_map` bleibt der
  Heimatort (Zauber, Werkzeuge) und der Start ohne Menü.
- `{gruppe}` in Schild- und Fundtexten wird durch die Namen der Gruppe ersetzt (`Party.fill_names`).
- Ein Fund darf mehrere `entities` haben, wenn sie denselben Text tragen (Betten).

## Beobachtungen (Besitz: Story/Levels) – Nachtrag

- `SceneFlavor` (Kind von `DungeonObjects`) zeigt Gegner, Orte und Weg-Texte über das vorhandene
  `Events.flavor_text`, also im Text-Modus des unteren Rands. Texte eines Schritts kommen zusammen
  im nächsten Frame; Dialoge und offene Fenster gehen vor. Im Kampf und bei der Auto-Erkundung
  bleibt es beim Log.
- `show_place(entity_id, text)` zeigt einen Ort einmal je Spielstand (Flag
  `scene_seen/<karte>/<id>`). Rastplätze und Trigger nutzen das; steht die ID unter `places` in
  `data/flavor/<biom>.json`, ersetzt dieser Szenentext in der Anzeige den Text der Karte.
- `arrive` je Karten-ID: Absätze (je eine Liste von Sätzen) beim ersten Betreten, Flag
  `scene_seen/<karte>/arrive`. Sie kommen vor allem anderen, jeder Absatz ist eine Seite.
- Alle anderen Szenentexte sind Listen von Zeilen, die zusammen auf einer Seite stehen. Allgemein: `Events.flavor_text`
  trennt Seiten durch Leerzeilen, `Dialog.show_text` nimmt dafür ein Array.
- `data/flavor/<biom>.json`: `sight` je Gruppen-ID aus `data/encounters`, `walk` für unterwegs.
  Listen heißen `any` oder wie ein Tag aus `World.tags()` (`time:night`, `weather:rain` …).
  Regler: `sight_depth`, `sight_depth_night` (Felder), `sight_again`, `walk_min_steps` (Schritte),
  `walk_chance` (0..1 je Schritt).
