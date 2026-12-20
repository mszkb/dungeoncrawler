class_name SpellEffects
extends RefCounted
## Kampf-Wirkungen von Zaubern (Schaden, Heilung, Status, Entgiften, Wiederbeleben).
##
## Ziele werden per Duck-Typing behandelt, damit Charaktere (Vertrag "Charakter",
## Objekt mit Feldern/Methoden) und Gegner (Kampf: Objekt ODER Dictionary mit
## "hp", "defense", "status" ...) gleichermaßen funktionieren.
##
## Optionale Felder an Zielen, die ausgewertet werden:
##   "resist": {element: Faktor}   (0.5 = halber Schaden, 0 = immun, 2 = doppelt)
##   "immune": [status_id, ...]
##   "tags":   ["undead", ...]      (für Effekt-Feld "bonus": {"undead": 2.0})

## Statuseffekte, die das Zaubern verhindern.
const BLOCKING_STATUS := ["silence", "sleep", "paralyze"]
## Negative Statuseffekte (für "cure" mit "statuses": ["all"]).
const NEGATIVE_STATUS := ["poison", "sleep", "paralyze", "silence", "blind", "slow"]

# --- Duck-Typing-Helfer ----------------------------------------------------------------


static func prop(obj: Variant, key: String, default: Variant = null) -> Variant:
	if obj is Dictionary:
		return (obj as Dictionary).get(key, default)
	if obj is Object and is_instance_valid(obj):
		var v: Variant = (obj as Object).get(key)
		return default if v == null else v
	return default


static func set_prop(obj: Variant, key: String, value: Variant) -> void:
	if obj is Dictionary:
		(obj as Dictionary)[key] = value
	elif obj is Object and is_instance_valid(obj):
		(obj as Object).set(key, value)


static func display_name(obj: Variant) -> String:
	for key in ["display_name", "name", "id"]:
		var v: Variant = prop(obj, key)
		if v != null and not str(v).is_empty():
			return str(v)
	return "?"


static func is_alive(obj: Variant) -> bool:
	if obj is Object and is_instance_valid(obj) and (obj as Object).has_method("is_alive"):
		return bool((obj as Object).call("is_alive"))
	return int(prop(obj, "hp", 0)) > 0


## Status-Dictionary des Ziels (legt es bei Bedarf an).
static func status_of(obj: Variant) -> Dictionary:
	var s: Variant = prop(obj, "status")
	if s is Dictionary:
		return s
	var fresh := {}
	set_prop(obj, "status", fresh)
	return fresh


static func has_status(obj: Variant, status_id: String) -> bool:
	return status_of(obj).has(status_id)


static func get_stat(obj: Variant, stat: String) -> int:
	if obj is Object and is_instance_valid(obj) and (obj as Object).has_method("get_stat"):
		return int((obj as Object).call("get_stat", stat))
	return int(prop(obj, stat, 0))


static func attribute(obj: Variant, attr: String) -> int:
	var a: Variant = prop(obj, "attributes", {})
	if a is Dictionary:
		return int((a as Dictionary).get(attr, 10))
	return 10


## Schul-Attribut: Intelligenz für arkane Schulen, Weisheit für Heilig/Natur.
static func school_attribute(school: String) -> String:
	return "wis" if school in ["holy", "nature"] else "int"


## Zauberkraft-Bonus des Zaubernden: get_stat("magic") wenn vorhanden, sonst
## Attributbonus ((Attr - 10) / 2) + Level / 2.
static func power_bonus(caster: Variant, school: String) -> int:
	var magic := get_stat(caster, "magic")
	if magic > 0:
		return magic
	var attr := attribute(caster, school_attribute(school))
	return maxi(0, (attr - 10) / 2) + int(prop(caster, "level", 1)) / 2


static func roll(e: Dictionary, caster: Variant, school: String, rng: RandomNumberGenerator) -> int:
	var base := int(e.get("power", 0))
	var variance := int(e.get("variance", 0))
	var bonus := roundi(power_bonus(caster, school) * float(e.get("scale", 1.0)))
	return base + (rng.randi_range(0, variance) if variance > 0 else 0) + bonus


# --- Wirkungen --------------------------------------------------------------------------


## Schaden. Rüstung (defense) halbiert wirksam, außer `ignore_armor`.
## `index` = Position des Ziels in der Zielliste (für "falloff" bei Kettenblitz).
static func apply_damage(
	e: Dictionary,
	spell: Dictionary,
	caster: Variant,
	target: Variant,
	index: int,
	rng: RandomNumberGenerator
) -> Dictionary:
	var out := {}
	if not is_alive(target):
		return out
	var school := str(spell.get("school", "arcane"))
	var element := str(e.get("element", school))
	var amount := float(roll(e, caster, school, rng))
	if index > 0 and e.has("falloff"):
		amount *= pow(float(e["falloff"]), index)
	if not e.get("ignore_armor", false):
		amount -= get_stat(target, "defense") / 2.0
	var resist: Variant = prop(target, "resist", {})
	if resist is Dictionary and (resist as Dictionary).has(element):
		amount *= float(resist[element])
	var bonus: Dictionary = e.get("bonus", {})
	var tags: Variant = prop(target, "tags", [])
	if tags is Array:
		for tag in bonus:
			if tag in tags:
				amount *= float(bonus[tag])
	var dmg := maxi(1, roundi(amount))
	if resist is Dictionary and float((resist as Dictionary).get(element, 1.0)) <= 0.0:
		dmg = 0
	var dealt := dmg
	if target is Object and (target as Object).has_method("take_damage"):
		dealt = int((target as Object).call("take_damage", dmg, element))
	else:
		var hp := int(prop(target, "hp", 0))
		dealt = mini(hp, dmg)
		set_prop(target, "hp", hp - dealt)
	out["damage"] = dealt
	out["element"] = element
	if not is_alive(target):
		out["killed"] = true
	return out


static func apply_heal(
	e: Dictionary, spell: Dictionary, caster: Variant, target: Variant, rng: RandomNumberGenerator
) -> Dictionary:
	if not is_alive(target):
		return {}
	var amount := maxi(0, roll(e, caster, str(spell.get("school", "holy")), rng))
	var healed := 0
	if target is Object and (target as Object).has_method("heal"):
		healed = int((target as Object).call("heal", amount))
	else:
		var hp := int(prop(target, "hp", 0))
		var hp_max := int(prop(target, "hp_max", hp + amount))
		healed = clampi(hp_max - hp, 0, amount)
		set_prop(target, "hp", hp + healed)
	return {"heal": healed}


## Setzt einen Statuseffekt nach Schema des Kampfes:
## status[id] = {"turns", "power", "source"}. `chance` in Prozent (Standard 100).
static func apply_status(
	e: Dictionary, spell: Dictionary, target: Variant, rng: RandomNumberGenerator
) -> Dictionary:
	var sid := str(e.get("status", ""))
	if sid.is_empty() or not is_alive(target):
		return {}
	var immune: Variant = prop(target, "immune", [])
	if immune is Array and sid in immune:
		return {"resisted": [sid]}
	var chance := int(e.get("chance", 100))
	if chance < 100 and rng.randi_range(1, 100) > chance:
		return {"resisted": [sid]}
	var st := status_of(target)
	var turns := int(e.get("turns", 3))
	var power := int(e.get("power", 0))
	if st.has(sid):  # Auffrischen statt Stapeln: jeweils das Maximum
		turns = maxi(turns, int(st[sid].get("turns", 0)))
		power = maxi(power, int(st[sid].get("power", 0)))
	st[sid] = {"turns": turns, "power": power, "source": str(spell.get("id", ""))}
	return {"status_added": [sid]}


static func apply_cure(e: Dictionary, target: Variant) -> Dictionary:
	var wanted: Array = e.get("statuses", ["poison"])
	if "all" in wanted:
		wanted = NEGATIVE_STATUS
	var st := status_of(target)
	var removed: Array = []
	for sid in wanted:
		if st.has(sid):
			st.erase(sid)
			removed.append(sid)
	return {"status_removed": removed} if not removed.is_empty() else {}


## Wiederbeleben mit `hp_percent` (Standard 25) der maximalen HP.
static func apply_revive(e: Dictionary, target: Variant) -> Dictionary:
	if is_alive(target):
		return {}
	var hp_max := maxi(1, int(prop(target, "hp_max", 1)))
	var hp := maxi(1, roundi(hp_max * float(e.get("hp_percent", 25)) / 100.0))
	if target is Object and (target as Object).has_method("revive"):
		(target as Object).call("revive", hp)
	else:
		set_prop(target, "hp", hp)
	status_of(target).erase("dead")
	return {"revived": true, "heal": hp}
