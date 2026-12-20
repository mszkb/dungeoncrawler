class_name CombatSkills
extends RefCounted
## Aktive Klassenfähigkeiten im Kampf (Daten: data/classes/skills.json, Bereich
## Klassen & Party). Ausgewertet werden effect.kind: attack (damage_mult, hit_mod,
## crit_bonus, range melee|any, first_turn_only, requires_target_status),
## buff_self (status/stat, power_per_rank, turns), taunt, heal (amount,
## amount_per_rank), turn_undead (chance, chance_per_rank, attribute).
## Kosten (cost.mp), cooldown (Runden) und uses_per_combat zählt die Engine.

const KINDS := ["attack", "buff_self", "taunt", "heal", "turn_undead"]


static func rank(unit: CombatUnit, skill_id: String) -> int:
	if unit.source == null:
		return 0
	if unit.source.has_method("get_skill_rank"):
		return int(unit.source.get_skill_rank(skill_id))
	if "skills" in unit.source and unit.source.skills is Dictionary:
		return int(unit.source.skills.get(skill_id, 0))
	return 0


## Aktive Fähigkeiten, die die Einheit gelernt hat und die der Kampf auswertet.
static func ids(unit: CombatUnit) -> Array:
	var out: Array = []
	if unit.source == null or not ("skills" in unit.source):
		return out
	var learned: Variant = unit.source.skills
	if not learned is Dictionary:
		return out
	for kid in learned:
		var info := CombatData.skill(str(kid))
		if info.get("type", "") != "active":
			continue
		if str(info.get("effect", {}).get("kind", "")) in KINDS:
			out.append(str(kid))
	return out


## Zieltyp einer Fähigkeit: "melee" (Nahkampfziel), "enemy", "enemy_group",
## "ally" oder "self".
static func target_type(info: Dictionary) -> String:
	var e: Dictionary = info.get("effect", {})
	if e.has("target"):
		return str(e["target"])
	match str(e.get("kind", "")):
		"attack":
			return "enemy" if str(e.get("range", "melee")) == "any" else "melee"
		"heal":
			return "ally"
		"turn_undead":
			return "enemy_group"
	return "self"


static func _key(unit: CombatUnit, skill_id: String) -> String:
	return "%s:%s" % [unit.id, skill_id]


static func can_use(engine: CombatEngine, unit: CombatUnit, skill_id: String) -> bool:
	if skill_id not in ids(unit) or rank(unit, skill_id) <= 0:
		return false
	var info := CombatData.skill(skill_id)
	var e: Dictionary = info.get("effect", {})
	var key := _key(unit, skill_id)
	if int(engine.skill_ready.get(key, 0)) > engine.round_number:
		return false
	if info.has("uses_per_combat"):
		if int(engine.skill_uses.get(key, 0)) >= int(info["uses_per_combat"]):
			return false
	if e.get("first_turn_only", false) and engine.round_number != 1:
		return false
	if unit.source.has_method("can_use_skill"):
		if not bool(unit.source.can_use_skill(skill_id)):
			return false
	elif unit.mp < int(info.get("cost", {}).get("mp", 0)):
		return false
	if not unit.can_act():
		return false
	var ttype := target_type(info)
	if ttype == "melee" and engine.melee_targets(unit).is_empty():
		return false
	if e.has("requires_target_status"):
		var found := false
		for o in engine.selectable_targets(unit, ttype):
			if target_status_ok(info, o):
				found = true
		return found
	return true


static func target_status_ok(info: Dictionary, target: CombatUnit) -> bool:
	var req: Array = info.get("effect", {}).get("requires_target_status", [])
	if req.is_empty() or target == null:
		return true
	for sid in req:
		if target.status.has(str(sid)):
			return true
	return false


## Fähigkeitenliste für das Befehlsmenü: [{id, name, target, usable}].
static func skill_list(engine: CombatEngine, unit: CombatUnit) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for kid in ids(unit):
		var info := CombatData.skill(kid)
		var entry := {
			"id": kid,
			"name": str(info.get("name", kid)),
			"target": target_type(info),
			"usable": can_use(engine, unit, kid),
		}
		out.append(entry)
	return out


## Befehl {"action": "skill", "skill", "target"} prüfen.
static func validate(engine: CombatEngine, unit: CombatUnit, cmd: Dictionary) -> bool:
	var kid := str(cmd.get("skill", ""))
	if not can_use(engine, unit, kid):
		return false
	var info := CombatData.skill(kid)
	var ttype := target_type(info)
	var tid := str(cmd.get("target", ""))
	if ttype in ["melee", "enemy", "enemy_group", "ally"] and not tid.is_empty():
		if not engine.get_unit(tid) in engine.selectable_targets(unit, ttype):
			return false
	return target_status_ok(info, engine.get_unit(tid))


static func execute(
	engine: CombatEngine, unit: CombatUnit, cmd: Dictionary, ev: Dictionary
) -> void:
	var kid := str(cmd.get("skill", ""))
	var info := CombatData.skill(kid)
	var kname := str(info.get("name", kid))
	ev["skill"] = kid
	if not can_use(engine, unit, kid):
		ev["text"] = "%s kann %s gerade nicht einsetzen." % [unit.display_name, kname]
		return
	var e: Dictionary = info.get("effect", {})
	var rank := maxi(1, rank(unit, kid))
	var key := _key(unit, kid)
	unit.spend_mp(int(info.get("cost", {}).get("mp", 0)))
	engine.skill_uses[key] = int(engine.skill_uses.get(key, 0)) + 1
	if info.has("cooldown"):
		engine.skill_ready[key] = engine.round_number + int(info["cooldown"]) + 1
	var ttype := target_type(info)
	var targets := engine.resolve_targets(unit, ttype, str(cmd.get("target", "")))
	var hits: Array = []
	match str(e.get("kind", "")):
		"attack":
			if targets.is_empty():
				ev["text"] = "%s findet kein Ziel." % unit.display_name
				return
			var t := targets[0]
			var mult := float(e.get("damage_mult", 1.0))
			mult += float(e.get("damage_mult_per_rank", 0.0)) * (rank - 1)
			if not target_status_ok(info, t):
				mult = 1.0
			var crit := (
				int(e.get("crit_bonus", 0)) + int(e.get("crit_bonus_per_rank", 0)) * (rank - 1)
			)
			var opts := {
				"damage_mult": mult, "hit_mod": int(e.get("hit_mod", 0)), "crit_bonus": crit
			}
			hits.append(CombatRules.physical_attack(unit, t, engine.rng, opts))
		"buff_self":
			var sid := str(e.get("status", "shield"))
			var power := int(e.get("power_per_rank", 1)) * rank
			var applied := CombatStatus.apply(unit, sid, int(e.get("turns", 1)), power, kid)
			var h := CombatRules.make_hit(unit, "status" if applied else "resist", 0)
			h["status"] = sid
			hits.append(h)
		"taunt":
			var turns := int(e.get("base_turns", 1)) + int(e.get("turns_per_rank", 0)) * rank
			CombatStatus.apply(unit, "taunt", turns, rank, kid)
			var ht := CombatRules.make_hit(unit, "status", 0)
			ht["status"] = "taunt"
			hits.append(ht)
		"heal":
			var amount := int(e.get("amount", 0)) + int(e.get("amount_per_rank", 0)) * (rank - 1)
			for t in targets:
				hits.append(CombatRules.make_hit(t, "heal", t.heal(amount)))
		"turn_undead":
			var chance := int(e.get("chance", 30)) + int(e.get("chance_per_rank", 0)) * (rank - 1)
			chance += unit.get_stat(str(e.get("attribute", "wis"))) - 10
			for t in targets:
				if not t.has_tag("undead"):
					hits.append(CombatRules.make_hit(t, "immune", 0))
				elif engine.rng.randi_range(1, 100) <= chance and not t.has_tag("boss"):
					t.take_damage(t.hp * 10 + 999, "holy")
					hits.append(CombatRules.make_hit(t, "damage", t.last_damage))
				else:
					hits.append(CombatRules.make_hit(t, "resist", 0))
	ev["hits"] = hits
	ev["text"] = "%s setzt %s ein: %s" % [unit.display_name, kname, engine.describe_hits(hits)]
