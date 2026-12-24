# Kampfsystem (Bereich Kampf, #32–#39)

Status: **entschieden** (ADR-artig, Issue #32). Besitz: Bereich Kampf
(`scripts/combat/`, `scenes/combat/`, `data/monsters/`, `data/encounters/`,
`data/combat/`, `tests/combat/`).

## Entscheidung (#32)

**Rundenbasiert nach Wizardry 7**: Zu Beginn jeder Runde gibt der Spieler für
**jeden** handlungsfähigen Charakter einen Befehl ein (Angriff, Verteidigen,
Zauber, Item, Fliehen). Danach wird die Runde **komplett** aufgelöst – alle
Teilnehmer (Party und Gegner) handeln in der Reihenfolge ihrer **Initiative**.

Verworfen:

| Option | Warum nicht |
|---|---|
| Echtzeit mit Cooldowns (Dungeon Master/Grimrock) | verträgt sich schlecht mit Idle/Auto-Kampf und Offline-Simulation; schwer deterministisch testbar; erfordert Echtzeit-Gegnerbewegung im Kampf |
| Echtzeit mit Pause | doppelte Komplexität (Timing + Pausenlogik), kein Mehrwert für den Wizardry-Stil |
| Ein Zug pro Charakter (FF-ATB) | weicht vom Vorbild ab; Befehlseingabe „für alle, dann auflösen“ ist schneller und lässt sich 1:1 automatisieren |

Konsequenzen:

- Die Kampflogik ist **reine Logik ohne Nodes** (`RefCounted`-Klassen) und
  deterministisch, sobald ein `RandomNumberGenerator` mit Seed übergeben wird.
- Der **Idle-Modus** (#39) nutzt dieselbe Engine: statt der UI liefert eine
  Prioritätsliste pro Charakter die Befehle (`Combat.simulate(...)`).
- Die UI (#38) ist nur Abspieler: `resolve_round()` liefert eine Liste von
  Ereignissen, die UI zeigt sie nacheinander an (Log, Schadenszahlen, Flash).
- Sichtbare Gegner bewegen sich **außerhalb** des Kampfes Tile für Tile auf dem
  Grid (Dungeon-Master-Gefühl), der Kampf selbst ist rundenbasiert.

## Zustandsautomat (#33)

```
            Events.encounter_triggered
EXPLORE ───────────────────────────────► START (Gegner aufbauen, Game.mode = COMBAT,
   ▲                                       │    combat_started)
   │                                       ▼
   │                          ┌──────► COMMAND  (Befehle für alle Party-Mitglieder;
   │                          │           │      UI oder Auto-Regeln)
   │                          │           ▼ resolve_round()
   │                          │        RESOLVE  (Gegner-KI wählt, Initiative sortieren,
   │                          │           │      Aktionen ausführen, Status-Ticks)
   │                          └─ weiter ──┤
   │                                      ├──► VICTORY ─► Loot/XP ─┐
   │                                      ├──► DEFEAT  ────────────┤
   │                                      └──► FLED    ────────────┤
   │                                                               ▼
   └──────────────── combat_ended(result) ◄──────────────────── ENDED
```

`CombatEngine.State`: `IDLE, START, COMMAND, RESOLVE, VICTORY, DEFEAT, FLED, ENDED`.
Signale der Engine (lokal, UI-entkoppelt): `state_changed(old, new)`,
`round_started(round)`, `event_emitted(event)`, `finished(result)`.

### Rundenablauf

1. `COMMAND`: `engine.units_needing_commands()` → UI/Regeln setzen per
   `engine.set_command(unit_id, cmd)`; schlafende/gelähmte/betäubte/bewusstlose
   Charaktere brauchen keinen Befehl.
2. `resolve_round()`: Gegner-KI wählt Befehle, Initiative wird gewürfelt, jede
   Aktion wird ausgeführt (tote/unfähige Akteure verfallen, tote Ziele werden auf
   ein lebendes Ziel derselben Gruppe umgelenkt).
3. Rundenende: Statuseffekte ticken (Gift/Brennen/Regeneration), Dauer −1,
   Verteidigung endet.
4. Prüfung: alle Gegner tot → `VICTORY`; keine Party-Figur mehr bei Bewusstsein →
   `DEFEAT`; erfolgreiche Flucht → `FLED`; sonst nächste Runde.

### Befehle

```gdscript
{"action": "attack", "target": "<unit_id>"}
{"action": "defend"}
{"action": "spell", "spell": "<spell_id>", "target": "<unit_id>"}   # target je nach Zauberziel
{"action": "item", "item": "<item_id>", "target": "<unit_id>"}
{"action": "flee"}
{"action": "wait"}
```

### Reihen & Gruppen

- Party: `row` 0 = vorne, 1 = hinten (Vertrag Character). Reichweite aus
  `character.attack_range()`: `melee` nur aus Reihe 0, `reach` (Speer) auch aus
  Reihe 1 auf die vordere Gegnerreihe, `ranged` (Bogen, Schleuder) auf alle
  Reihen. Gegner im Nahkampf treffen nur die vordere Reihe, solange dort jemand steht.
- Gegner: pro Monster-Typ eine **Gruppe** (Wizardry). `row` aus den Monsterdaten
  (0 vorne, 1 hinten = Fernkämpfer/Zauberer). Hintere Gegner sind erst im
  Nahkampf erreichbar, wenn die vordere Reihe gefallen ist.
- Zielauswahl: einzelne Einheit; Gruppenzauber (`enemy_group`) treffen alle
  lebenden Mitglieder der Gruppe des gewählten Ziels, `enemy_row` alle Gegner in
  dessen Reihe.

## Formeln (#33, #34)

Alle Zufallswerte über den RNG der Engine (`rng.randi_range`, `rng.randf`).

| Größe | Formel |
|---|---|
| Initiative | `speed + randi(1..10)`; Verteidigen +100 (handelt zuerst); Gleichstand: Party vor Gegnern |
| Tempo | `speed × 1.5` (Eile), `× 0.5` (Verlangsamung) |
| Trefferchance (physisch) | Charakter: `hit − Ausweichen des Ziels`; Monster: `75 + 2 × (speed_A − speed_V)` + Segen 10 − Blind 30 − Furcht 15 − (evasion des Charakters − 5); begrenzt 5–95 %; wehrlose Ziele (Schlaf/Lähmung/Betäubung) werden immer getroffen |
| Grundschaden | Charakter: `randi(Waffe min..max) + attack` (`get_damage_range()`); Monster: `randi(ceil(attack × 0.8) .. ceil(attack × 1.2))` |
| Schaden | `Grundschaden − defense / 2`, mindestens 1; Segen +10 % |
| Kritisch | Chance: Charakter `crit` %, Monster 5 % (+20 % gegen wehrlose Ziele): `Grundschaden × 1.5`, ignoriert Verteidigung |
| Verteidigen | Schaden × 0.5, zusätzlich 20 % Chance auf vollständigen Block |
| Resistenz | `Schaden × resist[typ]` (0 = immun, 0.5 = resistent, 2 = verwundbar), gerundet |
| Zauberschaden | `randi(min..max) + magic / 2`, × Resistenz, keine Verteidigung |
| Heilung | `randi(min..max) + magic / 2` |
| Flucht | `50 + 3 × (Ø speed Party − Ø speed Gegner)`, begrenzt 10–90 %; Bosse (`no_flee`) 0 % |
| Level-Skalierung | `scale = max(0.5, 1 + 0.15 × (Begegnungslevel − Monsterlevel))` auf HP, Angriff, Verteidigung, XP |

Abgeleitete Werte holt der Kampf über `character.get_stat("attack" | "defense" |
"speed" | "magic" | "hit" | "evasion" | "crit")`, Waffe über `get_damage_range()`,
`get_damage_type()`, `attack_range()`. Echte Charaktere rechnen Status-Boni
(`status_stats`) und Resistenzen (`take_damage`) selbst – der Kampf rechnet sie
dann nicht noch einmal. Fehlen die Methoden (Mock), gilt:
`attack = str + level`, `defense = con / 2`, `speed = dex`, `magic = max(int, wis)`.
Idle-Upgrades: `Idle.get_bonus("attack" | "defense" | "magic")` wird addiert.

### Klassenfähigkeiten (data/classes/skills.json)

Befehl `{"action": "skill", "skill": "<id>", "target": "<unit_id>"}` (Menüpunkt
„Fähigkeit“). Ausgewertet in `CombatSkills` nach `effect.kind`:

| kind | Wirkung |
|---|---|
| `attack` | Angriff mit `damage_mult` (+`damage_mult_per_rank`), `hit_mod`, `crit_bonus`; `range: any` = jedes Ziel; `first_turn_only`; `requires_target_status` (z. B. Meucheln) |
| `buff_self` | Status `status` bzw. `shield` mit `power_per_rank × Rang` für `turns` |
| `taunt` | Status `taunt`: Gegner greifen bevorzugt diesen Charakter an |
| `heal` | flache Heilung `amount` (+`amount_per_rank`) auf Verbündeten |
| `turn_undead` | pro Untotem in der Gruppe: `chance + chance_per_rank × (Rang−1) + (Attribut − 10)` % Vernichtung (Bosse immun) |

Kosten `cost.mp`, `cooldown` (Runden) und `uses_per_combat` zählt die Engine;
Voraussetzungen (Rang, Ausrüstung) prüft `character.can_use_skill(id)`.

### Schadensarten & Resistenzen (#34)

`physical`, `fire`, `ice`, `lightning`, `poison`, `holy`, `dark`.
Monster: `"resist": {"fire": 0.5, "holy": 2.0}`; Party: optional
`get_stat("resist_<typ>")` in Prozent (50 = halber Schaden).
Tag **`undead`** (`"tags": ["undead"]`): Heilig ×2, immun gegen Gift, Schlaf und
Furcht. Tag `boss`: immun gegen Schlaf, Lähmung, Betäubung.

## Statuseffekte (#35)

Vertrag (`docs/interfaces.md`): `character.status[effect_id] = {"turns", "power", "source"}`.
Definitionen datengetrieben in `data/combat/status_effects.json`.

| ID | Name | Wirkung | Stapeln |
|---|---|---|---|
| `poison` | Gift | Schaden `power` (Typ poison) am Rundenende; **bleibt nach dem Kampf** | Intensität (power addiert, max. 10) |
| `burn` | Brennen | Feuerschaden `power` am Rundenende | auffrischen |
| `sleep` | Schlaf | setzt aus, wehrlos; wacht bei Schaden auf | auffrischen |
| `paralyze` | Lähmung | setzt aus, wehrlos | auffrischen |
| `stun` | Betäubung | setzt aus, wehrlos (meist 1 Runde) | keins |
| `slow` | Verlangsamung | Tempo × 0.5; hebt `haste` auf | auffrischen |
| `haste` | Eile | Tempo × 1.5; hebt `slow` auf | auffrischen |
| `fear` | Furcht | Treffer −15, 30 % Chance auszusetzen | auffrischen |
| `blind` | Blind | Treffer −30 | auffrischen |
| `silence` | Stille | keine Zauber | auffrischen |
| `bless` | Segen | Treffer +10, Schaden +10 % | auffrischen |
| `shield` | Schutz | Verteidigung + `power` | auffrischen (max power) |
| `regen` | Regeneration | Heilung `power` am Rundenende | auffrischen |
| `unconscious` | Bewusstlos | HP 0, handlungsunfähig | – |
| `dead` | Tot | handlungsunfähig, nicht heilbar (nur Wiederbelebung) | – |

„Auffrischen“: `turns = max(alt, neu)`, `power = max(alt, neu)`. `turns = -1`
bedeutet dauerhaft. Heilung/Entfernung: `CombatStatus.remove(unit, id)` bzw.
Effekt `cure` (Gegenmittel, Zauber). Nach dem Kampf werden alle Effekte außer
`poison` und `dead` entfernt. Icons/Namen für das Party-UI:
`CombatStatus.display_name(id)`, `CombatStatus.icon_char(id)` (Kurzzeichen bis
Icons im Asset-Bereich existieren).

## Tod & Wiederbelebung (#37)

- HP fallen auf 0 → **Bewusstlos**. Ist der Überschussschaden ≥ halbe Max-HP
  oder ist die Figur bereits bewusstlos → **Tot**.
- Gegner gelten bei 0 HP immer als tot.
- Nach einem Sieg wachen Bewusstlose mit 1 HP auf; Tote bleiben tot.
- Wiederbelebung: `Combat.revive(character, hp)` (Kleriker-Zauber, Tempel;
  Effekt `{"revive": 1}` in Zaubern/Items).
- **Niederlage / Game Over**: Ist niemand mehr bei Bewusstsein, endet der Kampf
  mit `result = "defeat"`. Combat setzt `Game.mode = MENU`; die UI zeigt den
  Game-Over-Bildschirm (Bereich UI).

Der Kampf **würfelt** die Belohnung und meldet sie in `combat_ended`. **Gut
geschrieben werden XP, Gold und Beute vom Bereich Klassen & Party** (`Party`
hört auf `combat_ended` mit `"victory"`, `Party.auto_award_combat`). Nur ohne
echte Party (Mock, Tests) schreibt `Combat.apply_rewards()` selbst gut.

- XP: Summe der (skalierten) Monster-XP, gleichmäßig auf alle **lebenden**
  Party-Mitglieder (Level-Up beim Bereich Klassen & Party).
- Gold: pro Monster `randi(gold[0]..gold[1])`.
- Loot-Tabelle pro Monster, jeder Eintrag einzeln gewürfelt:
  `{"item": "<id>", "chance": 0.3, "count": [1, 2], "rarity": "common"|"uncommon"|"rare"|"epic"}`;
  IDs aus `ItemDB` (z. B. `cage_key` vom Anführer der Wegelagerer).
- Materialien (Idle-Ressourcen): `{"material": "bone", "chance": 0.5, "count": [1, 3]}`
  → `Idle.add_resource(id, n)` falls vorhanden.
- Ergebnis (`Events.combat_ended`):
  `{"result", "xp", "loot": [{"item", "id", "count", "rarity"}], "gold", "materials": {id: n},
  "entity_id", "group", "source", "rounds"}`.

## Gegner & Begegnungen (#36)

### Monster (`data/monsters/<id>.json`)

```json
{
  "id": "wolf", "name": "Wolf", "biome": "forest", "level": 1,
  "sprite": "res://assets/gfx/placeholder/monster.png", "tint": "#8a8a8a",
  "hp": 14, "attack": 6, "defense": 2, "speed": 9, "magic": 0,
  "xp": 8, "gold": [0, 2], "row": 0, "ai": "aggressive",
  "attack_type": "physical", "resist": {"fire": 1.5}, "immune": [], "tags": ["beast"],
  "loot": [{"material": "pelt", "chance": 0.6, "count": [1, 1]}],
  "abilities": [{"id": "howl", "name": "Heulen", "chance": 0.15, "kind": "effect",
                 "target": "all_enemies", "effect": {"status": {"id": "fear", "turns": 2, "chance": 0.4}}}],
  "phases": []
}
```

- `ai`: `aggressive` (Standard; greift bevorzugt angeschlagene Ziele an),
  `ranged` (Fernkampf, trifft jede Reihe), `healer` (heilt Verbündete < 50 %),
  `caster` (nutzt bevorzugt Fähigkeiten), `boss` (Phasen).
- `abilities`: `kind` = `attack` (physischer Angriff mit `damage_mult`,
  `damage_type`, `range`, optional `status`) oder `effect` (Wirkung `effect` auf
  `target` aus Sicht des Monsters: `enemy`, `enemy_group`, `all_enemies`, `ally`,
  `party` (= eigene Seite), `self`). `chance` = Wahrscheinlichkeit pro Zug.
- `phases` (Boss): `[{"hp_below": 0.5, "text": "…", "ai": "caster", "abilities": [...], "attack": 14}]`
  – ab dem Schwellwert überschreiben die Felder die Grundwerte.
- `sprite`: Pfad aus `assets/manifest.json` (`res://assets/gfx/monsters/<biom>/<id>.png`,
  Bereich Grafik). Alle Monster haben ein eigenes Sprite (Velmor: `lich.png`); mit
  `tint` lässt sich ein geliehenes einfärben. Fehlt eine Datei, nimmt der Kampf den Platzhalter (ebenfalls mit `tint`).

Wirkungen (`effect`) – genutzt von Monster-Fähigkeiten, Fallback-Zaubern und Items:
`{"damage": [min, max], "element": "fire", "heal": [min, max], "flat": true, "restore_mp": n,
"status": {"id", "turns", "power", "chance"}, "cure": ["poison"], "revive": 1,
"revive_fraction": 0.25, "drain": 0.5}`. Items im Format von Klassen & Party
(`use.effect = "heal" | "restore_mp" | "cure" | "revive"` mit `amount`/`status`/`fraction`)
werden automatisch umgesetzt (`CombatData.item_use`).

### Gruppen & Zufallstabellen (`data/encounters/<id>.json`)

Gruppe: `{"id": "cellar_rats", "name": "Rattenrudel", "biome": "cellar", "level": 1,
"monsters": [{"id": "rat", "count": 3}], "no_flee": false, "sprite": "…"}` –
`count` darf `[min, max]` sein.
Tabelle: `{"id": "cellar_random", "table": [{"group": "cellar_rats", "weight": 3}, …]}`.
Alias: `{"id": "vault_lich", "alias_of": "vault_boss"}` (für Gruppen und Tabellen).
Story-Schwächung: `"weaken_flag": "velmor_weakened", "weaken_scale": 0.7` – ist das
Flag gesetzt, werden HP/Angriff/Verteidigung/XP skaliert (`encounter.weakened`).

| Biom | Gruppen-IDs | Zufallstabellen |
|---|---|---|
| Wald | `forest_wolves`, `forest_spiders`, `forest_boars`, `forest_highwaymen`, `forest_bandits` (Käfig, Loot `cage_key`), `forest_treant`, `forest_druids`, `forest_ogre` (Mini-Boss) | `forest_paths`, `forest_random` |
| Keller | `cellar_rats`, `cellar_bats`, `cellar_slimes`, `cellar_skeletons`, `cellar_ghouls`, `cellar_cultists`, `cellar_rat_king` (Mini-Boss) | `cellar_halls`, `cellar_sewers`, `cellar_random` |
| Gewölbe | `vault_skeletons`, `vault_zombies`, `vault_ghosts`, `vault_golem`, `vault_golems`, `vault_guard`, `vault_guardians`, **`vault_boss`** (Endboss Magister Velmor + 2 Tintenschemen, keine Flucht, Flag `velmor_weakened`) | `vault_crypt`, `vault_random` |
| Nordpass, Moor | `pass_trolls` (2 Bergtrolle), `moor_choker`: viel zu starke Wächter mit `speed` 1, Flucht erlaubt | keine |
| Aliase | `vault_lich`, `vault_boss_lich` → `vault_boss`; `skeletons_weak` → `cellar_skeletons` | |

### Sichtbare Gegner (`monster_spawn`)

```json
{"id": "rats_1", "type": "monster_spawn", "x": 5, "y": 3,
 "props": {"group": "cellar_rats", "sprite": "res://…png", "move": "chase", "aggro": 4, "respawn": false}}
```

- `move`: `static` (Standard, Wächter), `wander` (zufällig), `chase` (verfolgt die
  Party in Reichweite `aggro`, Standard 4 Tiles). Bewegung **ohne Tween**: nach
  jedem Schritt der Party springt der Gegner ein Tile weiter.
- Darstellung über `DungeonView.set_actor(...)`. `props.sprite` wird zur
  Laufzeit nach `props.actor_sprite` verschoben, damit der Renderer ihn nicht
  doppelt als statisches Billboard zeichnet. Blockieren: die Entity bekommt
  `props.blocks = true`; da sich ihre `x`/`y` beim Bewegen ändern, blockiert
  `GridMover` automatisch das aktuelle Feld (kein eigener `blocker_check`
  nötig, der Callable bleibt für andere Bereiche frei). Positionen werden so
  auch im Savegame von `Game` (Entities pro Karte) mitgespeichert.
- Kampf beginnt, wenn Gegner und Party benachbart sind (ohne Wand dazwischen),
  die Party gegen den Gegner läuft oder mit ihm interagiert.
- Sieg: Entity wird aus der Karte entfernt (`Events.entity_changed`), außer
  `respawn: true`. Flucht: Gegner pausiert 3 Schritte.

### Zufallsbegegnungen (#83)

Fixe Kämpfe stehen sichtbar auf der Karte (`monster_spawn`), Zufallskämpfe kommen
unsichtbar dazu. Früh im Spiel (Wald) gibt es nur sichtbare Gegner, im Keller wenige
Zufallskämpfe, danach beides. Regeln in `data/combat/random_encounters.json`:

| Feld | Bedeutung |
|---|---|
| `min_steps` | Schritte ohne Zufallskampf nach jedem Kampf und nach dem Betreten einer Karte |
| `ramp_steps`, `ramp_max` | danach steigt die Chance je Schritt: Faktor `Schritte / ramp_steps`, höchstens `ramp_max` |
| `npc_safe_radius` | Felder um NPCs (Manhattan) ohne Zufallskampf |
| `areas.<karte>.table`, `.chance` | Regel für die ganze Karte außerhalb der Zonen, `chance` 0..1 je Schritt (bei Faktor 1) |
| `areas.<karte>.zone_scale` | Faktor für die Zonen der Karte, `0` = aus |
| `areas.<karte>.modifiers` | Faktoren je Tag, z. B. `{"time:night": 1.5, "weather:rain": 0.7}` |

Zonen auf der Karte haben Vorrang vor der Kartenregel; `chance: 0` ergibt einen
sicheren Bereich:

```json
{"id": "zone_1", "type": "encounter_zone", "x": 2, "y": 2,
 "props": {"table": "cellar_random", "chance": 0.08, "w": 6, "h": 4, "level": 2}}
```

Rechteck `x..x+w-1`, `y..y+h-1` (Standard 1×1), `chance` als Anteil 0..1 je betretenem
Feld. `table` darf auch eine Gruppen-ID sein. Optional `level` für Skalierung (sonst
`map.meta.level`, sonst 1). Bis v0.8.4 las der Code `chance` als Prozent, die Karten
gaben aber Anteile an; Zufallskämpfe kamen deshalb praktisch nie vor.

## Auto-Kampf / Idle (#39)

Prioritätsliste pro Charakter, erste passende Regel gewinnt:

```json
{"id": "cleric", "name": "Heiler", "rules": [
  {"when": "ally_hp_below", "value": 40, "do": "spell", "spell": "heal", "target": "weakest_ally"},
  {"when": "self_hp_below", "value": 30, "do": "item", "item": "potion", "target": "self"},
  {"when": "always", "do": "attack", "target": "weakest_enemy"}
]}
```

- Bedingungen: `always`, `self_hp_below`, `ally_hp_below`, `self_mp_above`,
  `enemy_count_at_least`, `ally_has_status` (`status`), `round_at_least`,
  `enemy_has_tag` (`tag`); zusätzlich `unless_status` (Regel überspringen, wenn
  der Charakter den Status schon hat).
- Aktionen: `attack`, `defend`, `spell`, `item`, `skill`, `flee`. `spell`/`item`
  dürfen Listen sein – der erste wirkbare Zauber bzw. das erste vorhandene Item zählt.
- Ziele: `weakest_enemy`, `strongest_enemy`, `random_enemy`, `largest_group`,
  `status_enemy` (`status`: Liste), `weakest_ally`, `self`, `status_ally`.
- Nicht ausführbare Regeln (kein MP, Stille, Item fehlt, kein Ziel) werden
  übersprungen; Rückfall: Angriff bzw. Verteidigen.
- Presets: `data/combat/auto_presets.json` (`balanced`, `warrior`, `mage`,
  `cleric`, `rogue`, `defensive`). API für den Editor im UI:
  `Combat.list_presets()`, `Combat.get_auto_rules(character)`,
  `Combat.set_auto_rules(character_id, rules_or_preset_id)` (gespeichert).
- `Combat.simulate_batch(source, count, party, options) -> Dictionary`: mehrere
  Kämpfe hintereinander (Gruppe oder Zufallstabelle), Abbruch bei Niederlage;
  Bericht mit Siegen, XP, Gold, Loot und Materialien summiert (Offline-Idle).
  Richtwert: ~2 ms pro Kampf.
- `Combat.simulate(encounter, party, options := {}) -> Dictionary`: schnelle
  Simulation ohne UI/Rendering, gleiches Ergebnisformat wie `combat_ended`.
  `party` = Array von Charakteren oder `null` (→ `Party.members`).
  Optionen: `seed`, `max_rounds` (100), `apply_rewards` (false). HP/Status der
  Charaktere werden verändert (Abnutzung im Idle-Modus). Zauber wirken still
  (ohne Log/SFX über `Spells._apply_effect`); mit `seed` wird auch `Spells.rng`
  vorübergehend gesetzt (reproduzierbar).

## Öffentliche API (Autoload `Combat`)

| Methode / Feld | Zweck |
|---|---|
| `start_encounter(encounter) -> bool` | Kampf starten (auch über `Events.encounter_triggered`) |
| `engine: CombatEngine` | laufender Kampf (für die UI), sonst `null` |
| `in_combat() -> bool` | |
| `submit_command(unit_id, cmd) -> bool` | Befehl setzen |
| `resolve_round() -> Array` | Runde auflösen; Ereignisse für die UI |
| `auto_mode: bool` | Auto-Kampf-Toggle (Party-Befehle aus Regeln) |
| `finish()` | nach Ende: Belohnung anwenden, `combat_ended`, Modus zurück |
| `simulate(encounter, party, options) -> Dictionary` | Idle (#39) |
| `simulate_batch(source, count, party, options) -> Dictionary` | Offline-Idle (#39) |
| `revive(character, hp) -> bool` | Wiederbelebung |
| `list_presets()`, `get_auto_rules(c)`, `set_auto_rules(id, r)` | Auto-Regeln |
| `presenter: Object` | gesetzt von der Kampf-UI; dann loggt die UI beim Abspielen |

Signale (lokal am Autoload): `round_ready(round)` (Befehlseingabe erwartet),
`round_resolved(events)`, `combat_finished(result)`.

## Kampf-UI (#38)

![Sichtbarer Gegner (verfolgt die Party, Billboard über set_actor)](images/combat_roamer.png)

Aufstellung (`CombatStage`, #80): Die Gegner stehen als geschlossene Gruppe mitten vor der Party.
Gerechnet wird mit dem sichtbaren Körper im Bild, nicht mit dem leeren Rand. Nachbarn überlappen
sich um gut ein Fünftel, jeder zweite steht einen halben Schritt zurück und ist etwas dunkler, der
größte steht in der Mitte. Bis Menschengröße gilt der Maßstab 1:1 (Bildgröße = Körpergröße). Große
wirken zusätzlich größer (`GIANTS`: ab 128 px 1,25-fach, ab 160 px 1,5-fach) und dürfen unten und
seitlich aus dem Bild ragen; Kopf und HP-Balken bleiben sichtbar. Die hintere Reihe ist auf 85 %
verkleinert und schaut durch die Lücken, ihr HP-Balken liegt über dem Kopf. Bei Platzmangel rücken
alle enger, erst dann schrumpft die ganze Gruppe.

`CombatEnemy` zeichnet Schatten und Sprite. Ein Klick trifft den Gegner, dessen Körper an der Stelle
zu sehen ist. Die HP-Balken liegen in einer eigenen Ebene über allen Gegnern. Bilder aller Gruppen:
`tools/combat_groups_shots.tscn`.

![Gegnergruppen: links vorher, rechts nachher](images/combat_lineup.png)

Zielwahl (`CombatTargetView`): Das gewählte Ziel hat einen goldenen Umriss, Name und Pfeil stehen am
Kopf. Bei Gruppen- und Reihenzaubern haben alle Getroffenen einen Umriss. Gegner, die der Befehl nicht
erreicht (Nahkampf gegen die hintere Reihe), sind abgedunkelt. Darüberfahren mit der Maus wählt aus,
ein Klick bestätigt; ein Klick auf einen unerreichbaren Gegner nennt den Grund im Log. Das Menü zeigt
währenddessen die Ziele von links nach rechts, ebenfalls anklickbar.

![Zielwahl: gewähltes Ziel mit Umriss, hintere Reihe abgedunkelt](images/combat_target.png)

`scenes/combat/combat_ui.tscn` (bildschirmfüllend, transparent) – wird vom UI-Bereich bei
`Events.combat_started` eingeblendet, kann aber auch eigenständig gestartet
werden (startet dann eine Demo-Begegnung mit Mock-Party). Bestandteile:
Gegner-Sprites über dem Dungeon-Viewport (`view_rect`, Standard 8,8 320×200)
mit Namen/HP-Balken, Treffer-Flash und aufsteigenden Schadenszahlen (ohne
Tweens, ganzzahlige Pixelschritte), Befehlsmenü pro Charakter, Zielauswahl per
Pfeiltasten/Enter oder Klick, Rundenanzeige, Kampf-Log und Auto-Kampf-Toggle
(Taste `T` / Klick auf „Auto“).

Einbindung (Bereich UI): Szene einmal als Kind über das Spiel-Layout legen
(`scenes/ui/game_layout.tscn`, 640×360). Sie ist unsichtbar, blendet sich bei
`Events.combat_started` selbst ein, meldet sich als `Combat.presenter` an und
bei `combat_ended` wieder ab. Die Rechtecke `view_rect`, `party_rect`,
`log_rect` und `menu_rect` sind exportiert und an das Layout anpassbar; mit
`party_rect_for` (Callable(CombatUnit) -> Rect2) legt das Layout die Party-Felder
einzeln in die Party-Slots (#72: Gegner in der Mitte, Befehle und Log im unteren Rand). Ohne eingebundene UI
kämpft `Combat` automatisch (Rückfall, Log über `Events.log_message`), damit
das Spiel nie hängen bleibt.

Schrift: Die Kampf-UI setzt keine eigenen Fonts oder Schriftgrößen, sondern erbt
das Projekt-Theme (`ui/theme.tres`, Alegreya). Zeilenabstände, Menühöhe und
Log-Zeilen richten sich nach der gemessenen Zeilenhöhe der Theme-Schrift.
Party-Felder und Log sind deckend, weil sie Party-Leiste und Log des Layouts
überdecken.

![Kampf-UI im Spiel-Layout](images/ui_combat.png)

Sound: Die Kampf-UI spielt beim Abspielen `Audio.sfx(...)` aus docs/assets.md
(`hit`, `hit_crit`, `miss`, `block`, `monster_die`, `party_die`, `monster_hurt`,
`party_hurt`, `potion`, `spell_heal`); Zauber über `Spells.cast` bringen ihren
eigenen Sound mit, Kampfmusik und `victory`/`defeat` spielt `Audio` selbst über
`combat_started`/`combat_ended`.

Bedienung: ↑/↓/←/→ Menü, Enter bestätigen, Esc zurück (Untermenü → Ziel →
vorheriger Charakter), Enter während des Abspielens = schneller, `T` = Auto.
Eigenständig starten: `godot res://scenes/combat/combat_ui.tscn` (Demo mit
Mock-Party, nach Kampfende zufällige neue Gruppe). Screenshots:
`xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 res://scenes/combat/combat_screenshot.tscn -- --out=docs/images`.

| Befehlsmenü | Zielauswahl |
|---|---|
| ![Befehlsmenü](images/combat_menu.png) | ![Zielauswahl](images/combat_target.png) |
| **Abspielen (Log, Schadenszahlen)** | **Ergebnis (Auto-Kampf)** |
| ![Abspielen](images/combat_playback.png) | ![Ergebnis](images/combat_result.png) |
