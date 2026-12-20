class_name CombatAI
extends RefCounted
## Gegner-KI (#36) und Auto-Kampf-Regeln der Party (#39).
## Gegner: Muster aggressive / ranged / healer / caster / boss (Phasen wechseln
## die Daten im CombatEngine). Party: Prioritätslisten (docs/combat.md).

const HEAL_THRESHOLD := 0.5
const DEFAULT_RULES := [
	{
		"when": "self_hp_below",
		"value": 25,
		"do": "item",
		"item": ["potion_minor_heal", "potion_heal", "potion"],
		"target": "self"
	},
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
	# Provozieren (Krieger): erreichbare Provokateure ziehen alle Angriffe auf sich.
	var taunters: Array[CombatUnit] = []
	for p in pool:
		if p.status.has("taunt"):
			taunters.append(p)
	if not taunters.is_empty():
		return taunters[rng.randi_range(0, taunters.size() - 1)]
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
	var ok := false
	match str(rule.get("when", "always")):
		"always":
			ok = true
		"self_hp_below":
			ok = unit.hp_ratio() * 100.0 < value
		"ally_hp_below":
			ok = _weakest(engine.alive(engine.allies_of(unit)), value / 100.0) != null
		"self_mp_above":
			ok = unit.mp_max > 0 and unit.mp * 100.0 / unit.mp_max > value
		"enemy_count_at_least":
			ok = engine.alive(engine.opponents_of(unit)).size() >= int(value)
		"ally_has_status":
			ok = _status_ally(engine, unit, str(rule.get("status", ""))) != null
		"round_at_least":
			ok = engine.round_number >= int(value)
		"enemy_has_tag":
			for o in engine.alive(engine.opponents_of(unit)):
				ok = ok or o.has_tag(str(rule.get("tag", "")))
	return ok


static func build_command(engine: CombatEngine, unit: CombatUnit, rule: Dictionary) -> Dictionary:
	var action := str(rule.get("do", "attack"))
	var cmd := {"action": action}
	var target_type := "enemy"
	match action:
		"attack":
			target_type = "melee"
		"spell":
			var sid := _first_spell(engine, unit, rule.get("spell", ""))
			if sid.is_empty():
				return {}
			cmd["spell"] = sid
			target_type = str(engine.spell_info(sid).get("target", "enemy"))
		"item":
			var iid := _first_item(engine, rule.get("item", ""))
			if iid.is_empty():
				return {}
			cmd["item"] = iid
			target_type = str(CombatData.item_use(CombatData.item(iid))["target"])
		"skill":
			var kid := str(rule.get("skill", ""))
			cmd["skill"] = kid
			target_type = engine.skill_target_type(engine.skill_info(kid))
		"defend", "flee":
			return cmd
		_:
			return {}
	if target_type in ["melee", "enemy", "enemy_group", "enemy_row", "ally"]:
		var t := choose_target(engine, unit, rule, target_type)
		if t == null:
			return {}
		cmd["target"] = t.id
	return cmd


## Erster wirkbarer Zauber aus einer ID oder Liste von IDs ("" = keiner).
static func _first_spell(engine: CombatEngine, unit: CombatUnit, spec: Variant) -> String:
	var ids: Array = spec if spec is Array else [spec]
	var known := engine.spell_ids(unit)
	for sid in ids:
		if str(sid) in known and engine.can_cast_spell(unit, str(sid)):
			return str(sid)
	return ""


## Erstes vorhandenes Item aus einer ID oder Liste von IDs ("" = keins).
static func _first_item(engine: CombatEngine, spec: Variant) -> String:
	var ids: Array = spec if spec is Array else [spec]
	if engine.inventory == null:
		return ""
	for iid in ids:
		if int(engine.inventory.count(str(iid))) > 0:
			return str(iid)
	return ""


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
	var default_mode := "weakest_ally" if target_type == "ally" else "weakest_enemy"
	var mode := str(rule.get("target", default_mode))
	if target_type == "ally":
		match mode:
			"self":
				return unit
			"status_ally":
				return _status_ally(engine, unit, str(rule.get("status", "")))
			"weakest_ally":
				return _weakest(pool, 1.01)
		return null
	if pool.is_empty() or mode in ["self", "status_ally", "weakest_ally"]:
		return null
	return _pick_enemy(engine, pool, mode, rule)


static func _pick_enemy(
	engine: CombatEngine, pool: Array[CombatUnit], mode: String, rule: Dictionary
) -> CombatUnit:
	var best: CombatUnit = _weakest(pool, 1.01)
	match mode:
		"strongest_enemy":
			best = pool[0]
			for p in pool:
				if p.hp > best.hp:
					best = p
		"random_enemy":
			best = pool[engine.rng.randi_range(0, pool.size() - 1)]
		"largest_group":
			var counts := {}
			for p in pool:
				counts[p.group] = int(counts.get(p.group, 0)) + 1
			best = pool[0]
			for p in pool:
				if counts[p.group] > counts[best.group]:
					best = p
		"status_enemy":
			best = null
			for p in pool:
				for sid in rule.get("status", []):
					if best == null and p.status.has(str(sid)):
						best = p
	return best


## Verbündeter (auch tot/bewusstlos) mit Status `status_id`.
static func _status_ally(engine: CombatEngine, unit: CombatUnit, status_id: String) -> CombatUnit:
	for a in engine.allies_of(unit):
		if a.status.has(status_id):
			return a
	return null
