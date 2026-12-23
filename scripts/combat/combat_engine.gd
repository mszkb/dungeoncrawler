class_name CombatEngine
extends RefCounted
## Kampf-Zustandsautomat (#33) mit Aktionen (#34), Statuseffekten (#35),
## Gegner-KI (#36) und Belohnung (#37). Reine Logik ohne Nodes/UI:
## Die UI (oder Combat.simulate) setzt Befehle und ruft resolve_round();
## Ergebnis ist eine Ereignisliste zum Abspielen. Ablauf: docs/combat.md.

signal state_changed(old_state: int, new_state: int)
signal round_started(round_number: int)
signal event_emitted(event: Dictionary)
signal finished(result: Dictionary)

enum State { IDLE, START, COMMAND, RESOLVE, VICTORY, DEFEAT, FLED, ENDED }

const ACTIONS := ["attack", "defend", "spell", "item", "skill", "flee", "wait"]
const SINGLE_TARGET := ["enemy", "enemy_group", "enemy_row", "ally"]

var state: int = State.IDLE
var round_number: int = 0
var party: Array[CombatUnit] = []
var enemies: Array[CombatUnit] = []
var encounter: Dictionary = {}
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Zauber-Dienst (Autoload `Spells`, per has_method erkannt) oder null → Fallback.
var spells: Object = null
## Inventar (`count(id)`, `remove_item(id, n)`) oder null → keine Items.
var inventory: Object = null
## Auto-Kampf-Regeln pro Einheit-ID (Prioritätslisten, #39).
var auto_rules: Dictionary = {}
var max_rounds: int = 100
## Ergebnis nach Kampfende (siehe result()).
var rewards: Dictionary = {}
## Simulation (Idle): Zauber über Spells ohne Log/Feedback wirken.
var quiet: bool = false

## "<unit>:<skill>" -> Runde, ab der die Fähigkeit wieder bereit ist.
var skill_ready: Dictionary = {}
## "<unit>:<skill>" -> Einsätze in diesem Kampf.
var skill_uses: Dictionary = {}

var _commands: Dictionary = {}
var _fled := false


func setup(
	p_encounter: Dictionary,
	party_units: Array,
	enemy_units: Array,
	p_rng: RandomNumberGenerator = null
) -> void:
	encounter = p_encounter
	party.clear()
	enemies.clear()
	for u: CombatUnit in party_units:
		party.append(u)
	for u: CombatUnit in enemy_units:
		enemies.append(u)
	if p_rng != null:
		rng = p_rng
	round_number = 0
	rewards = {}
	_fled = false
	_commands.clear()


func begin() -> void:
	_set_state(State.START)
	_next_round()


func is_over() -> bool:
	return state in [State.VICTORY, State.DEFEAT, State.FLED, State.ENDED]


## Nach Auswertung des Ergebnisses (Belohnung angewendet) → ENDED.
func end() -> void:
	if state != State.ENDED:
		_set_state(State.ENDED)


func _set_state(new_state: int) -> void:
	if new_state == state:
		return
	var old := state
	state = new_state
	state_changed.emit(old, new_state)


func _next_round() -> void:
	round_number += 1
	_commands.clear()
	for u in all_units():
		u.defending = false
	_set_state(State.COMMAND)
	round_started.emit(round_number)


# --- Abfragen ---------------------------------------------------------------------------


func all_units() -> Array[CombatUnit]:
	var out: Array[CombatUnit] = []
	out.append_array(party)
	out.append_array(enemies)
	return out


func get_unit(unit_id: String) -> CombatUnit:
	for u in all_units():
		if u.id == unit_id:
			return u
	return null


func allies_of(unit: CombatUnit) -> Array[CombatUnit]:
	return party if unit.is_party() else enemies


func opponents_of(unit: CombatUnit) -> Array[CombatUnit]:
	return enemies if unit.is_party() else party


func alive(units: Array[CombatUnit]) -> Array[CombatUnit]:
	var out: Array[CombatUnit] = []
	for u in units:
		if u.is_alive():
			out.append(u)
	return out


## Party-Mitglieder, die diese Runde einen Befehl brauchen.
func units_needing_commands() -> Array[CombatUnit]:
	var out: Array[CombatUnit] = []
	if state != State.COMMAND:
		return out
	for u in party:
		if u.can_act():
			out.append(u)
	return out


func pending_units() -> Array[CombatUnit]:
	var out: Array[CombatUnit] = []
	for u in units_needing_commands():
		if not _commands.has(u.id):
			out.append(u)
	return out


func is_ready() -> bool:
	return state == State.COMMAND and pending_units().is_empty()


func get_command(unit_id: String) -> Dictionary:
	return _commands.get(unit_id, {})


func clear_command(unit_id: String) -> void:
	_commands.erase(unit_id)


func has_range(unit: CombatUnit) -> bool:
	return unit.reach() == "ranged"


## Nahkampf-Ziele: vordere gegnerische Reihe (hintere erst, wenn vorne leer).
## Einheiten der hinteren Reihe mit reiner Nahkampfwaffe können nicht
## angreifen, solange die eigene vordere Reihe steht ("reach" = Stangenwaffe
## darf aus Reihe 2, "ranged" trifft alle Reihen).
func melee_targets(attacker: CombatUnit, ranged := false) -> Array[CombatUnit]:
	var opp := alive(opponents_of(attacker))
	if ranged or has_range(attacker):
		return opp
	if attacker.row > 0 and attacker.reach() != "reach":
		for a in alive(allies_of(attacker)):
			if a.row == 0:
				return _none()
	var front: Array[CombatUnit] = []
	for o in opp:
		if o.row == 0:
			front.append(o)
	return front if not front.is_empty() else opp


func available_actions(unit: CombatUnit) -> Array[String]:
	var out: Array[String] = []
	if not melee_targets(unit).is_empty():
		out.append("attack")
	out.append("defend")
	for s in spell_list(unit):
		if s.get("castable", false):
			out.append("spell")
			break
	for sk in CombatSkills.skill_list(self, unit):
		if sk.get("usable", false):
			out.append("skill")
			break
	if not usable_items().is_empty():
		out.append("item")
	out.append("flee")
	return out


# --- Zauber & Items ---------------------------------------------------------------------


func _spells_has(method: String) -> bool:
	return spells != null and spells.has_method(method)


## Zauberdaten: Spells.get_spell(id), sonst Fallback aus data/combat.
func spell_info(spell_id: String) -> Dictionary:
	if _spells_has("get_spell"):
		var d: Variant = spells.get_spell(spell_id)
		if d is Dictionary and not d.is_empty():
			return d
	return CombatData.fallback_spell(spell_id)


func _uses_spell_service(spell_id: String) -> bool:
	if not _spells_has("cast") or not _spells_has("get_spell"):
		return false
	var d: Variant = spells.get_spell(spell_id)
	return d is Dictionary and not d.is_empty()


func spell_ids(unit: CombatUnit) -> Array:
	if unit.source == null:
		return []
	if _spells_has("known_spells"):
		var known: Variant = spells.known_spells(unit.source)
		if known is Array and not known.is_empty():
			var ids: Array = []
			for k in known:
				ids.append(str(k.get("id", "")) if k is Dictionary else str(k))
			return ids
	if "spells" in unit.source and unit.source.spells is Array:
		return unit.source.spells
	return []


func can_cast_spell(unit: CombatUnit, spell_id: String) -> bool:
	if not CombatStatus.can_cast(unit):
		return false
	var info := spell_info(spell_id)
	if info.is_empty() or str(info.get("context", "combat")) == "explore":
		return false
	if _uses_spell_service(spell_id) and _spells_has("can_cast"):
		return bool(spells.can_cast(unit.source if unit.source else unit, spell_id, "combat"))
	return unit.mp >= int(info.get("mp_cost", 0))


## Zauberliste für das Befehlsmenü: [{id, name, mp_cost, target, castable}].
func spell_list(unit: CombatUnit) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for sid in spell_ids(unit):
		var info := spell_info(str(sid))
		if info.is_empty():
			continue
		(
			out
			. append(
				{
					"id": str(sid),
					"name": str(info.get("name", sid)),
					"mp_cost": int(info.get("mp_cost", 0)),
					"target": str(info.get("target", "enemy")),
					"castable": can_cast_spell(unit, str(sid)),
				}
			)
		)
	return out


## Verbrauchsgüter mit Kampfwirkung, die im Inventar sind: [{id, name, count, target}].
func usable_items() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if inventory == null or not inventory.has_method("count"):
		return out
	for iid in CombatData.consumable_ids():
		var n := int(inventory.count(iid))
		if n <= 0:
			continue
		var info := CombatData.item(iid)
		var use := CombatData.item_use(info)
		if use["effect"].is_empty() or use["context"] == "explore":
			continue
		(
			out
			. append(
				{
					"id": iid,
					"name": str(info.get("name", iid)),
					"count": n,
					"target": str(use["target"]),
				}
			)
		)
	return out


func skill_info(skill_id: String) -> Dictionary:
	return CombatData.skill(skill_id)


func skill_target_type(info: Dictionary) -> String:
	return CombatSkills.target_type(info)


## Wählbare Ziele für einen Zieltyp aus Sicht von `unit` (leer = keine Auswahl nötig).
func selectable_targets(unit: CombatUnit, target_type: String) -> Array[CombatUnit]:
	match target_type:
		"enemy", "enemy_group", "enemy_row":
			return alive(opponents_of(unit))
		"melee":
			return melee_targets(unit)
		"ally":
			return allies_of(unit).duplicate()
	return _none()


## Tatsächliche Ziele bei der Ausführung (tote Ziele werden umgelenkt).
func resolve_targets(unit: CombatUnit, target_type: String, target_id: String) -> Array[CombatUnit]:
	var target := get_unit(target_id)
	var opp := alive(opponents_of(unit))
	var out := _none()
	match target_type:
		"enemy":
			out = _single_or_retarget(target, opp)
		"enemy_group", "enemy_row":
			var first := _single_or_retarget(target, opp)
			for o in opp:
				if first.is_empty():
					break
				var same := o.group == first[0].group
				if target_type == "enemy_row":
					same = o.row == first[0].row
				if same:
					out.append(o)
		"melee":
			out = _single_or_retarget(target, melee_targets(unit))
		"all_enemies":
			out = opp
		"ally":
			out = _one(target if target != null and target.side == unit.side else unit)
		"party":
			out = alive(allies_of(unit))
		"self":
			out = _one(unit)
	return out


func _none() -> Array[CombatUnit]:
	var out: Array[CombatUnit] = []
	return out


func _one(u: CombatUnit) -> Array[CombatUnit]:
	var out: Array[CombatUnit] = [u]
	return out


func _single_or_retarget(target: CombatUnit, pool: Array[CombatUnit]) -> Array[CombatUnit]:
	if pool.is_empty():
		return _none()
	if target != null and target.is_alive() and target in pool:
		return _one(target)
	if target != null:
		for p in pool:
			if p.group == target.group:
				return _one(p)
	return _one(pool[rng.randi_range(0, pool.size() - 1)])


# --- Befehle ------------------------------------------------------------------------------


## Prüft einen Befehl ohne ihn zu setzen.
func validate_command(unit: CombatUnit, cmd: Dictionary) -> bool:
	var action := str(cmd.get("action", ""))
	if action not in ACTIONS:
		return false
	match action:
		"attack":
			var targets := melee_targets(unit)
			if targets.is_empty():
				return false
			var t := get_unit(str(cmd.get("target", "")))
			return t == null or t in targets
		"spell":
			var sid := str(cmd.get("spell", ""))
			if sid not in spell_ids(unit) or not can_cast_spell(unit, sid):
				return false
			return _target_ok(unit, str(spell_info(sid).get("target", "enemy")), cmd)
		"item":
			var iid := str(cmd.get("item", ""))
			if inventory == null or int(inventory.count(iid)) <= 0:
				return false
			var use := CombatData.item_use(CombatData.item(iid))
			if use["effect"].is_empty() or use["context"] == "explore":
				return false
			return _target_ok(unit, str(use["target"]), cmd)
		"skill":
			return CombatSkills.validate(self, unit, cmd)
	return true


func _target_ok(unit: CombatUnit, target_type: String, cmd: Dictionary) -> bool:
	if target_type not in SINGLE_TARGET and target_type != "melee":
		return true
	var tid := str(cmd.get("target", ""))
	if tid.is_empty():
		return true
	return get_unit(tid) in selectable_targets(unit, target_type)


func set_command(unit_id: String, cmd: Dictionary) -> bool:
	var unit := get_unit(unit_id)
	if unit == null or unit not in units_needing_commands():
		return false
	if not validate_command(unit, cmd):
		return false
	_commands[unit_id] = cmd.duplicate()
	return true


## Fehlende Party-Befehle aus den Auto-Regeln (bzw. Standard-KI) füllen.
func auto_fill_commands() -> void:
	for u in pending_units():
		var cmd := CombatAI.party_command(self, u, auto_rules.get(u.id, []))
		if not set_command(u.id, cmd):
			_commands[u.id] = {"action": "defend"}


# --- Auflösung ----------------------------------------------------------------------------


## Löst eine Runde auf und gibt die Ereignisse in Ausführungsreihenfolge zurück.
## Ereignis: {"type", "actor", "action", "text", "hits": [CombatRules.make_hit …]}.
func resolve_round() -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if state != State.COMMAND:
		return events
	auto_fill_commands()
	_set_state(State.RESOLVE)
	for e in enemies:
		if e.can_act():
			_commands[e.id] = CombatAI.enemy_command(self, e)
	var order: Array = []
	for u in all_units():
		if not _commands.has(u.id) or not u.is_alive():
			continue
		var cmd: Dictionary = _commands[u.id]
		var defend: bool = cmd.get("action", "") == "defend"
		if defend:
			u.defending = true
		order.append({"unit": u, "ini": CombatRules.initiative(u, rng, defend)})
	order.sort_custom(_by_initiative)
	for entry in order:
		var u: CombatUnit = entry["unit"]
		if not u.is_alive():
			continue
		_emit(events, _execute(u, _commands[u.id]))
		_check_phases(events)
		if _fled or _side_down(enemies) or _side_down(party):
			break
	if not _fled:
		_end_of_round(events)
	_check_end(events)
	return events


func _by_initiative(a: Dictionary, b: Dictionary) -> bool:
	if a["ini"] != b["ini"]:
		return a["ini"] > b["ini"]
	var ua: CombatUnit = a["unit"]
	var ub: CombatUnit = b["unit"]
	if ua.side != ub.side:
		return ua.is_party()
	return all_units().find(ua) < all_units().find(ub)


func _emit(events: Array[Dictionary], event: Dictionary) -> void:
	if event.is_empty():
		return
	events.append(event)
	event_emitted.emit(event)


func _side_down(units: Array[CombatUnit]) -> bool:
	return alive(units).is_empty()


func _execute(unit: CombatUnit, cmd: Dictionary) -> Dictionary:
	var action := str(cmd.get("action", "wait"))
	var ev := {"type": "action", "actor": unit.id, "action": action, "text": "", "hits": []}
	var skip := CombatStatus.skip_reason(unit, rng)
	if not skip.is_empty():
		ev["type"] = "skip"
		ev["text"] = "%s %s." % [unit.display_name, _skip_text(skip)]
		return ev
	match action:
		"attack":
			_do_attack(unit, cmd, ev)
		"ability":
			_do_ability(unit, cmd, ev)
		"defend":
			ev["text"] = "%s verteidigt sich." % unit.display_name
		"spell":
			_do_spell(unit, cmd, ev)
		"item":
			_do_item(unit, cmd, ev)
		"skill":
			_do_skill(unit, cmd, ev)
		"flee":
			_do_flee(unit, ev)
		_:
			ev["text"] = "%s wartet ab." % unit.display_name
	return ev


func _skip_text(effect_id: String) -> String:
	match effect_id:
		"sleep":
			return "schläft"
		"paralyze":
			return "ist gelähmt"
		"stun":
			return "ist betäubt"
		"fear":
			return "zittert vor Furcht"
		"unconscious":
			return "ist bewusstlos"
	return "setzt aus"


func _do_attack(unit: CombatUnit, cmd: Dictionary, ev: Dictionary) -> void:
	var targets := _single_or_retarget(
		get_unit(str(cmd.get("target", ""))), melee_targets(unit, bool(cmd.get("ranged", false)))
	)
	if targets.is_empty():
		ev["text"] = "%s findet kein Ziel." % unit.display_name
		return
	var t := targets[0]
	var hit := CombatRules.physical_attack(unit, t, rng)
	ev["hits"] = [hit]
	ev["text"] = "%s greift %s an: %s" % [unit.display_name, t.display_name, describe_hit(hit, t)]


## Monster-Fähigkeit (data/monsters abilities[i]).
func _do_ability(unit: CombatUnit, cmd: Dictionary, ev: Dictionary) -> void:
	var abilities: Array = unit.data.get("abilities", [])
	var idx := int(cmd.get("ability", -1))
	if idx < 0 or idx >= abilities.size():
		_do_attack(unit, cmd, ev)
		return
	var ab: Dictionary = abilities[idx]
	var ab_name := str(ab.get("name", ab.get("id", "?")))
	ev["action"] = "ability"
	ev["ability"] = str(ab.get("id", ""))
	if str(ab.get("kind", "attack")) == "attack":
		var ranged: bool = ab.get("range", "melee") == "ranged"
		var targets := _single_or_retarget(
			get_unit(str(cmd.get("target", ""))), melee_targets(unit, ranged)
		)
		if targets.is_empty():
			ev["text"] = "%s findet kein Ziel." % unit.display_name
			return
		var t := targets[0]
		var dtype := str(ab.get("damage_type", unit.data.get("attack_type", "physical")))
		var hit := CombatRules.physical_attack(
			unit, t, rng, {"damage_mult": float(ab.get("damage_mult", 1.0)), "damage_type": dtype}
		)
		var hits: Array = [hit]
		if hit["kind"] == "damage" and ab.has("status") and t.is_alive():
			hits.append_array(CombatRules.apply_effect({"status": ab["status"]}, unit, [t], rng))
		ev["hits"] = hits
		var text := (
			"%s: %s gegen %s – %s"
			% [unit.display_name, ab_name, t.display_name, describe_hit(hit, t)]
		)
		if hits.size() > 1:
			text += " " + describe_hits(hits.slice(1))
		ev["text"] = text
		return
	var targets := resolve_targets(unit, str(ab.get("target", "enemy")), str(cmd.get("target", "")))
	var hits := CombatRules.apply_effect(ab.get("effect", {}), unit, targets, rng)
	ev["hits"] = hits
	ev["text"] = "%s wirkt %s: %s" % [unit.display_name, ab_name, describe_hits(hits)]


func _do_spell(unit: CombatUnit, cmd: Dictionary, ev: Dictionary) -> void:
	var sid := str(cmd.get("spell", ""))
	var info := spell_info(sid)
	var sname := str(info.get("name", sid))
	ev["spell"] = sid
	if not CombatStatus.can_cast(unit):
		ev["text"] = "%s kann nicht zaubern (Stille)." % unit.display_name
		return
	if not can_cast_spell(unit, sid):
		ev["text"] = "%s fehlt die Kraft für %s." % [unit.display_name, sname]
		return
	var targets := resolve_targets(
		unit, str(info.get("target", "enemy")), str(cmd.get("target", ""))
	)
	var hits: Array = []
	var extra := ""
	if _uses_spell_service(sid):
		var caster: Object = unit.source if unit.source else unit
		var watch := targets.duplicate()
		if not unit in watch:
			watch.append(unit)
		var before := _snapshot(watch)
		if quiet and _spells_has("_apply_effect") and _spells_has("resolve_targets"):
			_quiet_cast(caster, sid, targets)
		else:
			var res: Variant = spells.cast(caster, sid, targets, "combat")
			ev["logged"] = true  # Spells hat bereits über Events.log_message geloggt
			if res is Dictionary:
				extra = str(res.get("log", res.get("text", "")))
		hits = _diff_hits(watch, before)
	else:
		unit.spend_mp(int(info.get("mp_cost", 0)))
		hits = CombatRules.apply_effect(info.get("effect", {}), unit, targets, rng)
	ev["hits"] = hits
	var text := "%s wirkt %s" % [unit.display_name, sname]
	if not extra.is_empty():
		text = extra  # nennt Zauberer und Zauber schon selbst
	elif not hits.is_empty():
		text += ": " + describe_hits(hits)
	ev["text"] = text if text.ends_with(".") else text + "."


## Zauberwirkung über Spells ohne Log, Signale und Effekte (Simulation/Idle).
## Nutzt Spells.resolve_targets/_apply_effect (gleiche Regeln wie Spells.cast).
func _quiet_cast(caster: Object, sid: String, targets: Array[CombatUnit]) -> void:
	var s := spell_info(sid)
	caster.set("mp", int(caster.get("mp")) - int(s.get("mp_cost", 0)))
	var final_targets: Array = spells.resolve_targets(s, caster, targets)
	var effects: Variant = s.get("effect", [])
	if effects is Dictionary:
		effects = [effects]
	for e: Dictionary in effects:
		var etype := str(e.get("type", ""))
		if etype in ["light", "detect", "teleport", "levitate"]:
			continue
		for i in final_targets.size():
			spells._apply_effect(etype, e, s, caster, final_targets[i], i)


func _snapshot(targets: Array[CombatUnit]) -> Dictionary:
	var snap := {}
	for t in targets:
		snap[t.id] = {"hp": t.hp, "status": t.status.keys()}
	return snap


## Hits aus HP-/Status-Differenz (für Spells.cast, das eigene Ergebnisse liefert).
func _diff_hits(targets: Array[CombatUnit], before: Dictionary) -> Array:
	var hits: Array = []
	for t in targets:
		if t.hp <= 0 and not t.status.has("dead") and not t.status.has("unconscious"):
			t._on_zero_hp(0)
		var b: Dictionary = before.get(t.id, {"hp": t.hp, "status": []})
		var delta := t.hp - int(b["hp"])
		if delta < 0:
			hits.append(CombatRules.make_hit(t, "damage", -delta))
		elif delta > 0:
			hits.append(CombatRules.make_hit(t, "heal", delta))
		for sid in t.status:
			if sid not in b["status"] and sid not in ["dead", "unconscious"]:
				var h := CombatRules.make_hit(t, "status", 0)
				h["status"] = sid
				hits.append(h)
	return hits


func _do_item(unit: CombatUnit, cmd: Dictionary, ev: Dictionary) -> void:
	var iid := str(cmd.get("item", ""))
	var info := CombatData.item(iid)
	var iname := str(info.get("name", iid))
	ev["item"] = iid
	if inventory == null or not bool(inventory.remove_item(iid, 1)):
		ev["text"] = "%s hat kein(e) %s mehr." % [unit.display_name, iname]
		return
	var use := CombatData.item_use(info)
	var targets := resolve_targets(unit, str(use["target"]), str(cmd.get("target", "")))
	var hits := CombatRules.apply_effect(use["effect"], unit, targets, rng)
	ev["hits"] = hits
	ev["text"] = "%s benutzt %s: %s" % [unit.display_name, iname, describe_hits(hits)]


func _do_skill(unit: CombatUnit, cmd: Dictionary, ev: Dictionary) -> void:
	CombatSkills.execute(self, unit, cmd, ev)


func _do_flee(unit: CombatUnit, ev: Dictionary) -> void:
	var chance := CombatRules.flee_chance(party, enemies, CombatData.is_no_flee(encounter))
	ev["type"] = "flee"
	if rng.randi_range(1, 100) <= chance:
		_fled = true
		ev["success"] = true
		ev["text"] = "%s führt die Gruppe zur Flucht – entkommen!" % unit.display_name
	else:
		ev["success"] = false
		ev["text"] = "%s versucht zu fliehen – vergeblich!" % unit.display_name


## Boss-Phasen prüfen (Schwellwert hp_below, höchste erreichte Phase gilt).
func _check_phases(events: Array[Dictionary]) -> void:
	for e in enemies:
		if not e.is_alive():
			continue
		var phases: Array = e.data.get("phases", [])
		for i in range(phases.size() - 1, e.phase, -1):
			var p: Dictionary = phases[i]
			if e.hp_ratio() < float(p.get("hp_below", 0.0)):
				e.apply_phase(i, p)
				var text := str(p.get("text", "%s verändert sich!" % e.display_name))
				_emit(events, {"type": "phase", "actor": e.id, "text": text, "hits": []})
				break


func _end_of_round(events: Array[Dictionary]) -> void:
	for u in all_units():
		if u.status.is_empty():
			continue
		var ticks := CombatStatus.tick(u)
		for t in ticks:
			var kind := str(t["kind"])
			var sname := CombatStatus.display_name(str(t["effect"]))
			var hit := CombatRules.make_hit(u, kind, int(t["amount"]))
			hit["status"] = t["effect"]
			var text := ""
			match kind:
				"damage":
					text = "%s erleidet %d Schaden (%s)." % [u.display_name, t["amount"], sname]
					if hit["dead"] or hit["down"]:
						text += " " + _fall_text(u)
				"heal":
					if int(t["amount"]) <= 0:
						continue
					text = "%s regeneriert %d HP." % [u.display_name, t["amount"]]
				"expired":
					hit["kind"] = "expired"
					text = "%s: %s endet." % [u.display_name, sname]
			_emit(events, {"type": "tick", "actor": u.id, "text": text, "hits": [hit]})


func _check_end(events: Array[Dictionary]) -> void:
	if _side_down(enemies):
		_finish_victory(events)
	elif _side_down(party):
		_finish(State.DEFEAT, "defeat")
		_emit(events, {"type": "end", "actor": "", "text": "Die Gruppe ist gefallen…", "hits": []})
	elif _fled:
		_finish(State.FLED, "fled")
	elif round_number >= max_rounds:
		_fled = true
		_finish(State.FLED, "fled")
		_emit(
			events, {"type": "end", "actor": "", "text": "Der Kampf verläuft im Sande.", "hits": []}
		)
	else:
		_next_round()


## Debug: alle Gegner fallen, danach läuft der normale Sieg (EP, Gold, Beute).
func win_now() -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if state != State.COMMAND:
		return events
	for e in alive(enemies):
		var lost := e.hp
		e.defeat()
		var hit := CombatRules.make_hit(e, "damage", lost)
		_emit(events, {"type": "tick", "actor": e.id, "text": _fall_text(e), "hits": [hit]})
	_check_end(events)
	return events


func _finish_victory(events: Array[Dictionary]) -> void:
	rewards = CombatLoot.roll(enemies, party, rng)
	for u in party:
		if u.status.has("unconscious"):
			u.status.erase("unconscious")
			u.hp = maxi(1, u.hp)
	var text := "Sieg! %d Erfahrung" % int(rewards.get("xp", 0))
	if int(rewards.get("gold", 0)) > 0:
		text += ", %d Gold" % int(rewards["gold"])
	_emit(events, {"type": "end", "actor": "", "text": text + ".", "hits": []})
	_finish(State.VICTORY, "victory")


func _finish(final_state: int, result_name: String) -> void:
	for u in party:
		CombatStatus.clear_after_combat(u.status)
		u.defending = false
	rewards["result"] = result_name
	_set_state(final_state)
	finished.emit(result())


## Ergebnis im Format von Events.combat_ended (docs/interfaces.md, docs/combat.md).
func result() -> Dictionary:
	var res_name := "fled"
	match state:
		State.VICTORY:
			res_name = "victory"
		State.DEFEAT:
			res_name = "defeat"
		State.ENDED:
			res_name = str(rewards.get("result", "fled"))
	var is_win := res_name == "victory"
	return {
		"result": res_name,
		"xp": int(rewards.get("xp", 0)) if is_win else 0,
		"xp_share": int(rewards.get("xp_share", 0)) if is_win else 0,
		"gold": int(rewards.get("gold", 0)) if is_win else 0,
		"loot": rewards.get("loot", []) if is_win else [],
		"materials": rewards.get("materials", {}) if is_win else {},
		"entity_id": str(encounter.get("entity_id", "")),
		"group": str(encounter.get("group", "")),
		"source": str(encounter.get("source", "")),
		"rounds": round_number,
	}


# --- Texte ----------------------------------------------------------------------------------


func describe_hits(hits: Array) -> String:
	if hits.is_empty():
		return "ohne Wirkung."
	var parts: PackedStringArray = []
	for h: Dictionary in hits:
		var t := get_unit(str(h["target"]))
		var tname := t.display_name if t else "?"
		parts.append("%s %s" % [tname, describe_hit(h, t, false)])
	return ", ".join(parts) + "."


## Kurztext für einen Hit, z. B. "7 Schaden.", "verfehlt.", "schläft ein."
func describe_hit(hit: Dictionary, target: CombatUnit, end_dot := true) -> String:
	var s := ""
	match str(hit["kind"]):
		"miss":
			s = "verfehlt"
		"block":
			s = "blockt"
		"immune":
			s = "ist immun"
		"damage":
			s = "%d Schaden" % int(hit["amount"])
			if hit.get("crit", false):
				s = "kritisch! " + s
		"heal":
			s = "+%d HP" % int(hit["amount"])
		"mana":
			s = "+%d MP" % int(hit["amount"])
		"status":
			s = "%s" % CombatStatus.display_name(str(hit.get("status", "")))
		"resist":
			s = "widersteht"
		"cure":
			s = "%s geheilt" % CombatStatus.display_name(str(hit.get("status", "")))
		"revive":
			s = "kehrt ins Leben zurück"
	if target != null and (hit.get("dead", false) or hit.get("down", false)):
		if str(hit["kind"]) == "damage":
			s += " – " + _fall_text(target).trim_suffix(".")
	return s + ("." if end_dot else "")


func _fall_text(unit: CombatUnit) -> String:
	if unit.status.has("dead"):
		return (
			"%s stirbt." % unit.display_name if unit.is_party() else "%s fällt." % unit.display_name
		)
	return "%s bricht bewusstlos zusammen." % unit.display_name
