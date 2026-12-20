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

## UI-Erwartungen (optional, Besitz: UI) – Nachtrag v0.1

Die UI (`scripts/ui/`) greift per Duck-Typing auf die Autoloads zu und nutzt
Mocks (`scripts/ui/mocks/`), solange ein Vertrag noch nicht erfüllt ist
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
| `Combat` | `request_action(action_id)` mit `attack`/`spell`/`item`/`flee` | Kampfleiste im HUD (Kampf-UI #38 darf eigene Buttons haben) |
| Kampf-UI / Dialog-Box | Wurzel-Node; optional `open(encounter)` | wird beim Start in `GameLayout/OverlayHost` (320×200 über der Ego-Ansicht) instanziert, sichtbar bei `combat_started`/`dialog_started` |
| Charakter-Generator (#31) | Signal `finished`/`party_created`/`completed`/`confirmed`/`done` bzw. `cancelled`/`back` | Ablauf Titel → Spiel; Party muss danach in `Party` stehen |
| Zauberbuch | `scenes/spells/spellbook.tscn` mit `open()` | Taste B / Aktionsleiste |

Wiederverwendbar für andere Bereiche: `UiConfirm.ask(parent, text)` (await `answered`),
`UiTextbox` (`UiScreenHost.open("textbox").show_message(text, speaker)`),
`UiTypewriter`, `UiTooltip.build(bbcode)`, `UiInputHints.hint(action, text)`,
`UiScreen` (modale Fenster mit Input-Sperre). Details: [`docs/ui.md`](ui.md).
