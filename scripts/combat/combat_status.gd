class_name CombatStatus
extends RefCounted
## Statuseffekte (#35): Anwenden mit Stapelregeln, Modifikatoren, Rundenticks.
## Definitionen: data/combat/status_effects.json. Arbeitet auf
## `status: Dictionary` im Vertragsformat {"turns", "power", "source"}
## (Character.status bzw. CombatUnit.status). Reine Logik ohne Nodes.

const DEFS_PATH := "res://data/combat/status_effects.json"
## Effekte, die nach dem Kampf bestehen bleiben (zusätzlich zu "persist" in den Daten).
const SPECIAL := ["unconscious", "dead"]

static var _defs: Dictionary = {}


static func defs() -> Dictionary:
	if _defs.is_empty():
		var f := FileAccess.open(DEFS_PATH, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				_defs = parsed
	return _defs


static func def(effect_id: String) -> Dictionary:
	return defs().get(effect_id, {})


static func display_name(effect_id: String) -> String:
	return str(def(effect_id).get("name", effect_id))


## Kurzzeichen fürs Party-UI, bis Icons existieren.
static func icon_char(effect_id: String) -> String:
	return str(def(effect_id).get("icon", "?"))


static func is_buff(effect_id: String) -> bool:
	return def(effect_id).get("kind", "") == "buff"


## Wendet einen Effekt an (Immunität, Stapelregeln, Gegenspieler).
## turns/power < 0 → Standardwerte aus den Daten. Gibt true zurück, wenn sich
## etwas geändert hat.
static func apply(
	unit: Object, effect_id: String, turns: int = -2, power: int = -1, source: String = ""
) -> bool:
	var d := def(effect_id)
	if unit.has_method("is_immune") and unit.is_immune(effect_id):
		return false
	var status: Dictionary = unit.status
	if status.has("dead") and effect_id != "dead":
		return false
	if turns == -2:
		turns = int(d.get("default_turns", 3))
	if power < 0:
		power = int(d.get("default_power", 0))
	for other in d.get("cancels", []):
		if status.has(other):
			status.erase(other)
			return true
	if not status.has(effect_id):
		status[effect_id] = {"turns": turns, "power": power, "source": source}
		return true
	var cur: Dictionary = status[effect_id]
	match str(d.get("stack", "refresh")):
		"none":
			return false
		"intensity":
			var cap := int(d.get("max_power", 99))
			cur["power"] = mini(int(cur.get("power", 0)) + power, cap)
			cur["turns"] = _max_turns(int(cur.get("turns", 0)), turns)
		_:
			cur["power"] = maxi(int(cur.get("power", 0)), power)
			cur["turns"] = _max_turns(int(cur.get("turns", 0)), turns)
	cur["source"] = source
	return true


static func _max_turns(a: int, b: int) -> int:
	if a < 0 or b < 0:
		return -1
	return maxi(a, b)


static func remove(unit: Object, effect_id: String) -> bool:
	var status: Dictionary = unit.status
	return status.erase(effect_id)


static func has(unit: Object, effect_id: String) -> bool:
	return unit.status.has(effect_id)


## Grund, warum die Einheit diese Runde aussetzt ("" = handelt).
static func skip_reason(unit: Object, rng: RandomNumberGenerator) -> String:
	for effect_id in unit.status:
		var d := def(effect_id)
		if d.get("skip_turn", false):
			return effect_id
	for effect_id in unit.status:
		var chance := float(def(effect_id).get("skip_chance", 0.0))
		if chance > 0.0 and rng.randf() < chance:
			return effect_id
	return ""


## Dauerhaft handlungsunfähig in dieser Runde (ohne Zufall): braucht keinen Befehl.
static func is_incapacitated(unit: Object) -> bool:
	for effect_id in unit.status:
		if def(effect_id).get("skip_turn", false):
			return true
	return false


static func is_helpless(unit: Object) -> bool:
	for effect_id in unit.status:
		if def(effect_id).get("helpless", false):
			return true
	return false


static func hit_bonus(unit: Object) -> int:
	var total := 0
	for effect_id in unit.status:
		total += int(def(effect_id).get("hit_bonus", 0))
	return total


static func speed_mult(unit: Object) -> float:
	var m := 1.0
	for effect_id in unit.status:
		m *= float(def(effect_id).get("speed_mult", 1.0))
	return m


static func damage_mult(unit: Object) -> float:
	var m := 1.0
	for effect_id in unit.status:
		m *= float(def(effect_id).get("damage_mult", 1.0))
	return m


static func defense_bonus(unit: Object) -> int:
	var total := 0
	for effect_id in unit.status:
		if def(effect_id).get("defense_from_power", false):
			total += int(unit.status[effect_id].get("power", 0))
	return total


static func can_cast(unit: Object) -> bool:
	for effect_id in unit.status:
		if def(effect_id).get("no_spells", false):
			return false
	return true


## Rundenende: Schaden/Heilung über Zeit, Dauer −1, abgelaufene entfernen.
## Ergebnis: Array von {"effect", "kind" ("damage"|"heal"|"expired"), "amount"}.
static func tick(unit: Object) -> Array:
	var out: Array = []
	var status: Dictionary = unit.status
	for effect_id in status.keys():
		if not status.has(effect_id):
			continue
		var d := def(effect_id)
		var e: Dictionary = status[effect_id]
		var power := int(e.get("power", 0))
		if d.has("dot") and unit.is_alive():
			var dealt: int = unit.take_damage(maxi(power, 1), str(d["dot"]))
			out.append({"effect": effect_id, "kind": "damage", "amount": dealt})
		elif d.get("hot", false) and unit.is_alive():
			var healed: int = unit.heal(maxi(power, 1))
			out.append({"effect": effect_id, "kind": "heal", "amount": healed})
		if not status.has(effect_id):
			continue
		var turns := int(e.get("turns", -1))
		if turns < 0:
			continue
		turns -= 1
		if turns <= 0:
			status.erase(effect_id)
			out.append({"effect": effect_id, "kind": "expired", "amount": 0})
		else:
			e["turns"] = turns
	return out


## Nach dem Kampf: alles außer persistenten Effekten entfernen. Bewusstlose
## wachen bei Sieg separat auf (CombatEngine).
static func clear_after_combat(status: Dictionary) -> void:
	for effect_id in status.keys():
		if effect_id in SPECIAL:
			continue
		if not def(effect_id).get("persist", false):
			status.erase(effect_id)
