class_name CombatModifiers
extends RefCounted
## Kampfmodifikatoren durch Wetter und Tageszeit (#78), datengetrieben
## (data/combat/conditions.json). Gelten für Party und Gegner gleich.
##
## Regel: {"when": [tags], "effect": {element?, attack?, damage_mult?, hit_add?,
## initiative_add?}, "label"}. Eine Regel wirkt, wenn alle `when`-Tags aktiv sind.
## Aktive Tags setzt der Kampf beim Start aus World.tags() (`begin(tags)`); damit bleiben
## die Werte während eines Kampfes stabil. Ohne Tags (Tests, Keller bei Tag …) ist alles
## neutral. Später (#79) können Skills/Items eigene Tags oder Regeln mitbringen
## (`extra_rules`).

const DATA_PATH := "res://data/combat/conditions.json"

static var active_tags: PackedStringArray = PackedStringArray()
## Zusätzliche Regeln (z. B. von Ausrüstung/Skills, #79) im selben Format.
static var extra_rules: Array = []
static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(DATA_PATH, FileAccess.READ)
		var d: Variant = JSON.parse_string(f.get_as_text()) if f else null
		_data = d if d is Dictionary else {"rules": []}
	return _data


## Kampfbeginn: aktive Bedingungen festhalten.
static func begin(tags: PackedStringArray) -> void:
	active_tags = tags


static func clear() -> void:
	active_tags = PackedStringArray()


## Regeln, die unter den aktiven Tags gelten.
static func active_rules(tags: PackedStringArray = active_tags) -> Array:
	var out: Array = []
	for r: Dictionary in data().get("rules", []) + extra_rules:
		var ok := true
		for t: String in r.get("when", []):
			if not tags.has(t):
				ok = false
				break
		if ok:
			out.append(r)
	return out


static func _applies(eff: Dictionary, element: String, attack: String) -> bool:
	if eff.has("element") and str(eff["element"]) != element:
		return false
	if eff.has("attack") and str(eff["attack"]) != attack:
		return false
	return true


## Schadensfaktor für eine Schadensart und Angriffsart (melee|reach|ranged|spell).
static func damage_mult(element: String, attack: String = "") -> float:
	var m := 1.0
	for r: Dictionary in active_rules():
		var eff: Dictionary = r.get("effect", {})
		if eff.has("damage_mult") and _applies(eff, element, attack):
			m *= float(eff["damage_mult"])
	return m


## Trefferchance-Änderung in Prozentpunkten für eine Angriffsart.
static func hit_add(attack: String) -> int:
	var add := 0
	for r: Dictionary in active_rules():
		var eff: Dictionary = r.get("effect", {})
		if eff.has("hit_add") and not eff.has("element") and _applies(eff, "", attack):
			add += int(eff["hit_add"])
	return add


static func initiative_add() -> int:
	var add := 0
	for r: Dictionary in active_rules():
		var eff: Dictionary = r.get("effect", {})
		if eff.has("initiative_add"):
			add += int(eff["initiative_add"])
	return add


## Kurzname der aktiven Bedingungen, z. B. "Regen, Nacht" ("" = keine).
static func conditions_text() -> String:
	var names: Dictionary = data().get("tag_names", {})
	var parts := PackedStringArray()
	for t: String in active_tags:
		if names.has(t) and t != "time:day":
			parts.append(str(names[t]))
	return ", ".join(parts)


## Log-Zeilen für den Kampfbeginn, eine je Bedingung, z. B.
## ["Regen: Feuer −25 %, Blitz +25 %", "Nacht: Treffer −5 %"] (leer = neutral).
static func summary_lines() -> PackedStringArray:
	var names: Dictionary = data().get("tag_names", {})
	var groups := {}
	var order := PackedStringArray()
	for r: Dictionary in active_rules():
		var l := str(r.get("label", ""))
		var when: Array = r.get("when", [])
		if l.is_empty():
			continue
		var key := str(names.get(when[0], when[0])) if not when.is_empty() else ""
		if not groups.has(key):
			groups[key] = []
			order.append(key)
		(groups[key] as Array).append(l)
	var out := PackedStringArray()
	for k in order:
		var labels := PackedStringArray(groups[k])
		out.append("%s%s" % [(k + ": ") if not k.is_empty() else "", ", ".join(labels)])
	return out


## Eine Log-Zeile für den Kampfbeginn, z. B. "Regen: Feuer −25 %, Blitz +25 %" ("" = neutral).
static func summary_text() -> String:
	var labels := PackedStringArray()
	for r: Dictionary in active_rules():
		var l := str(r.get("label", ""))
		if not l.is_empty():
			labels.append(l)
	if labels.is_empty():
		return ""
	var cond := conditions_text()
	return "%s%s" % [(cond + ": ") if not cond.is_empty() else "", ", ".join(labels)]
