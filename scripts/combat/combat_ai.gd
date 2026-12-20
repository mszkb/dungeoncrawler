class_name CombatAI
extends RefCounted
## Gegner-KI (#36) und Auto-Kampf-Regeln der Party (#39).
## Gegner: Muster aggressive / ranged / healer / caster / boss (Phasen wechseln
## die Daten im CombatEngine). Party: Prioritätslisten (docs/combat.md).

const HEAL_THRESHOLD := 0.5
const DEFAULT_RULES := [
	{"when": "self_hp_below", "value": 25, "do": "item", "item": "potion", "target": "self"},
	{"when": "always", "do": "attack", "target": "weakest_enemy"},
]

# --- Gegner ---------------------------------------------------------------------------


static func enemy_command(engine: CombatEngine, unit: CombatUnit) -> Dictionary:
	var rng := engine.rng
	var ai := str(unit.data.get("ai", "aggressive"))
	var abilities: Array = unit.data.get("abilities", [])
	var hurt := _weakest(engine.alive(engine.allies_of(unit)), HEAL_THRESHOLD)
	if hurt != null:
		var heal_idx := _find_heal(abilities)
		if heal_idx >= 0:
			var self_heal: bool = abilities[heal_idx].get("target", "ally") == "self"
			if self_heal:
				# Selbstheilung (Boss): nur wenn selbst angeschlagen, nicht jede Runde.
				if hurt == unit or unit.hp_ratio() < HEAL_THRESHOLD:
					if rng.randf() < 0.35:
						return {"action": "ability", "ability": heal_idx, "target": unit.id}
			elif ai == "healer" or rng.randf() < 0.5:
				return {"action": "ability", "ability": heal_idx, "target": hurt.id}
	var mult := 2.0 if ai in ["caster", "boss"] else 1.0
	for i in abilities.size():
		var ab: Dictionary = abilities[i]
		if _is_heal(ab):
			continue
		if rng.randf() >= float(ab.get("chance", 0.2)) * mult:
			continue
		var target := _ability_target(engine, unit, ab)
		if target == null and _needs_target(ab):
			continue
		return {"action": "ability", "ability": i, "target": target.id if target else ""}
	var targets := engine.melee_targets(unit)
	if targets.is_empty():
		return {"action": "defend"}
	return {"action": "attack", "target": pick_target(targets, ai, rng).id}


static func _is_heal(ab: Dictionary) -> bool:
	return ab.get("kind", "attack") == "effect" and ab.get("effect", {}).has("heal")


static func _find_heal(abilities: Array) -> int:
	for i in abilities.size():
		if _is_heal(abilities[i]):
			return i
	return -1


static func _needs_target(ab: Dictionary) -> bool:
	if ab.get("kind", "attack") == "attack":
		return true
	return str(ab.get("target", "enemy")) in ["enemy", "enemy_group", "ally"]


static func _ability_target(engine: CombatEngine, unit: CombatUnit, ab: Dictionary) -> CombatUnit:
	if ab.get("kind", "attack") == "attack":
		var pool := engine.melee_targets(unit, ab.get("range", "melee") == "ranged")
		return pick_target(pool, str(unit.data.get("ai", "aggressive")), engine.rng)
	match str(ab.get("target", "enemy")):
		"enemy", "enemy_group":
			return pick_target(engine.alive(engine.opponents_of(unit)), "aggressive", engine.rng)
		"ally":
			return _weakest(engine.alive(engine.allies_of(unit)), 1.0)
	return null


## Zielwahl: aggressive = 50 % das schwächste Ziel; ranged = bevorzugt hintere Reihe.
static func pick_target(
	pool: Array[CombatUnit], ai: String, rng: RandomNumberGenerator
) -> CombatUnit:
	if pool.is_empty():
		return null
	if ai == "ranged":
		var back: Array[CombatUnit] = []
		for p in pool:
			if p.row > 0:
				back.append(p)
		if not back.is_empty() and rng.randf() < 0.6:
			return back[rng.randi_range(0, back.size() - 1)]
	elif rng.randf() < 0.5:
		return _weakest(pool, 1.01)
	return pool[rng.randi_range(0, pool.size() - 1)]


## Einheit mit dem niedrigsten HP-Anteil unter `threshold` (oder null).
static func _weakest(pool: Array[CombatUnit], threshold: float) -> CombatUnit:
	var best: CombatUnit = null
	for p in pool:
		if p.hp_ratio() < threshold and (best == null or p.hp_ratio() < best.hp_ratio()):
			best = p
	return best


# --- Party (Auto-Kampf, #39) -----------------------------------------------------------


## Erste ausführbare Regel der Prioritätsliste; Rückfall: Angriff, sonst Verteidigen.
static func party_command(engine: CombatEngine, unit: CombatUnit, rules: Array) -> Dictionary:
	var list: Array = rules if not rules.is_empty() else DEFAULT_RULES
	for rule: Dictionary in list:
		if not condition_met(engine, unit, rule):
			continue
		var cmd := build_command(engine, unit, rule)
		if not cmd.is_empty() and engine.validate_command(unit, cmd):
			return cmd
	var targets := engine.melee_targets(unit)
	if not targets.is_empty():
		return {"action": "attack", "target": _weakest(targets, 1.01).id}
	return {"action": "defend"}


static func condition_met(engine: CombatEngine, unit: CombatUnit, rule: Dictionary) -> bool:
	var value := float(rule.get("value", 0))
	if rule.has("unless_status") and unit.status.has(str(rule["unless_status"])):
		return false
	match str(rule.get("when", "always")):
		"always":
			return true
		"self_hp_below":
			return unit.hp_ratio() * 100.0 < value
		"ally_hp_below":
			return _weakest(engine.alive(engine.allies_of(unit)), value / 100.0) != null
		"self_mp_above":
			return unit.mp_max > 0 and unit.mp * 100.0 / unit.mp_max > value
		"enemy_count_at_least":
			return engine.alive(engine.opponents_of(unit)).size() >= int(value)
		"ally_has_status":
			return _status_ally(engine, unit, str(rule.get("status", ""))) != null
		"round_at_least":
			return engine.round_number >= int(value)
	return false


static func build_command(engine: CombatEngine, unit: CombatUnit, rule: Dictionary) -> Dictionary:
	var action := str(rule.get("do", "attack"))
	var cmd := {"action": action}
	var target_type := "enemy"
	match action:
		"attack":
			target_type = "melee"
		"spell":
			var sid := str(rule.get("spell", ""))
			cmd["spell"] = sid
			target_type = str(engine.spell_info(sid).get("target", "enemy"))
		"item":
			var iid := str(rule.get("item", ""))
			cmd["item"] = iid
			target_type = str(CombatData.item(iid).get("use", {}).get("target", "ally"))
		"defend", "flee":
			return cmd
		_:
			return {}
	if target_type in ["melee", "enemy", "enemy_group", "ally"]:
		var t := choose_target(engine, unit, rule, target_type)
		if t == null:
			return {}
		cmd["target"] = t.id
	return cmd


static func choose_target(
	engine: CombatEngine, unit: CombatUnit, rule: Dictionary, target_type: String
) -> CombatUnit:
	var pool: Array[CombatUnit]
	if target_type == "melee":
		pool = engine.melee_targets(unit)
	elif target_type == "ally":
		pool = engine.alive(engine.allies_of(unit))
	else:
		pool = engine.alive(engine.opponents_of(unit))
	var mode := str(
		rule.get("target", "weakest_enemy" if target_type != "ally" else "weakest_ally")
	)
	match mode:
		"self":
			return unit if target_type == "ally" else null
		"status_ally":
			return _status_ally(engine, unit, str(rule.get("status", "")))
		"weakest_ally":
			if target_type != "ally":
				return null
			return _weakest(pool, 1.01)
	if pool.is_empty() or target_type == "ally":
		return null
	match mode:
		"strongest_enemy":
			var best := pool[0]
			for p in pool:
				if p.hp > best.hp:
					best = p
			return best
		"random_enemy":
			return pool[engine.rng.randi_range(0, pool.size() - 1)]
		"largest_group":
			var counts := {}
			for p in pool:
				counts[p.group] = int(counts.get(p.group, 0)) + 1
			var best_unit := pool[0]
			for p in pool:
				if counts[p.group] > counts[best_unit.group]:
					best_unit = p
			return best_unit
	return _weakest(pool, 1.01)


## Verbündeter (auch tot/bewusstlos) mit Status `status_id`.
static func _status_ally(engine: CombatEngine, unit: CombatUnit, status_id: String) -> CombatUnit:
	for a in engine.allies_of(unit):
		if a.status.has(status_id):
			return a
	return null
