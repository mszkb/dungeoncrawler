class_name SpellData
extends RefCounted
## Zauber-Datenmodell (Issue #40): Konstanten, Normalisierung, Validierung, Laden.
##
## Laufzeitform eines Zaubers ist ein Dictionary (Vertrag "Zauber" in
## docs/interfaces.md). Dateien: data/spells/*.json, entweder ein einzelner
## Zauber, ein Array oder {"school": "<Standard-Schule>", "spells": [...]}.
## Feldbeschreibung: docs/spells.md.

const DATA_DIR := "res://data/spells"

const SCHOOLS := ["fire", "ice", "lightning", "arcane", "holy", "nature"]
## Anzeigenamen der Schulen (Zauberbuch, Charakterblatt).
const SCHOOL_NAMES := {
	"fire": "Feuer",
	"ice": "Eis",
	"lightning": "Blitz",
	"arcane": "Arkan",
	"holy": "Heilig",
	"nature": "Natur",
}
const TARGETS := [
	"enemy", "enemy_group", "enemy_row", "all_enemies", "ally", "party", "self", "none"
]
const CONTEXTS := ["combat", "explore", "both"]
const CATEGORIES := ["attack", "healing", "protection", "support", "utility"]
const LEARN_MODES := ["level", "scroll", "teacher"]
const EFFECT_TYPES := [
	"damage", "heal", "status", "cure", "revive", "light", "detect", "teleport", "levitate"
]
## Ziele, die Gegner treffen (für UI/Kampf-Zielwahl).
const ENEMY_TARGETS := ["enemy", "enemy_group", "enemy_row", "all_enemies"]

## Standardwerte für optionale Felder.
const DEFAULTS := {
	"name": "",
	"description": "",
	"school": "arcane",
	"category": "attack",
	"level": 1,
	"mp_cost": 1,
	"target": "enemy",
	"context": "combat",
	"effect": [],
	"classes": [],
	"learn": "level",
	"icon": "",
	"vfx": "",
	"vfx_sprite": "",
	"sfx": "",
}


## Ergänzt Standardwerte und bringt `effect` in Array-Form (Array[Dictionary]).
static func normalize(raw: Dictionary, default_school := "") -> Dictionary:
	var d := raw.duplicate(true)
	if not default_school.is_empty() and not d.has("school"):
		d["school"] = default_school
	for key in DEFAULTS:
		if not d.has(key):
			d[key] = DEFAULTS[key] if not DEFAULTS[key] is Array else []
	d["level"] = int(d["level"])
	d["mp_cost"] = int(d["mp_cost"])
	if str(d["name"]).is_empty():
		d["name"] = str(d.get("id", "?"))
	d["effect"] = effects_of(d)
	return d


## Effektliste eines Zaubers – `effect` darf Dictionary oder Array sein.
static func effects_of(spell: Dictionary) -> Array:
	var e: Variant = spell.get("effect", [])
	if e is Dictionary:
		return [e] if not (e as Dictionary).is_empty() else []
	if e is Array:
		var out: Array = []
		for x in e:
			if x is Dictionary:
				out.append(x)
		return out
	return []


## Prüft einen (normalisierten) Zauber; leere Liste = gültig.
static func validate(spell: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	var sid := str(spell.get("id", ""))
	if sid.is_empty():
		errors.append("Zauber ohne id")
		sid = "?"
	if not spell.get("school", "") in SCHOOLS:
		errors.append("%s: unbekannte Schule '%s'" % [sid, spell.get("school", "")])
	if not spell.get("target", "") in TARGETS:
		errors.append("%s: unbekanntes Ziel '%s'" % [sid, spell.get("target", "")])
	if not spell.get("context", "") in CONTEXTS:
		errors.append("%s: unbekannter Kontext '%s'" % [sid, spell.get("context", "")])
	if not spell.get("category", "") in CATEGORIES:
		errors.append("%s: unbekannte Kategorie '%s'" % [sid, spell.get("category", "")])
	if not spell.get("learn", "level") in LEARN_MODES:
		errors.append("%s: unbekannte Lernart '%s'" % [sid, spell.get("learn", "")])
	if int(spell.get("level", 0)) < 1:
		errors.append("%s: level muss >= 1 sein" % sid)
	if int(spell.get("mp_cost", -1)) < 0:
		errors.append("%s: mp_cost muss >= 0 sein" % sid)
	var effects := effects_of(spell)
	if effects.is_empty():
		errors.append("%s: keine Effekte" % sid)
	for e: Dictionary in effects:
		if not e.get("type", "") in EFFECT_TYPES:
			errors.append("%s: unbekannter Effekt '%s'" % [sid, e.get("type", "")])
	return errors


## Lädt alle Zauber aus einem Verzeichnis. Gibt {"spells": {id: dict}, "errors": [...]}.
static func load_dir(dir_path := DATA_DIR) -> Dictionary:
	var spells := {}
	var errors: Array[String] = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		errors.append("Verzeichnis fehlt: %s" % dir_path)
		return {"spells": spells, "errors": errors}
	var files := Array(dir.get_files())
	files.sort()
	for f: String in files:
		if f.get_extension() != "json":
			continue
		var path := dir_path.path_join(f)
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed == null:
			errors.append("%s: kein gültiges JSON" % path)
			continue
		for raw in _entries(parsed):
			var school := ""
			if parsed is Dictionary:
				school = str((parsed as Dictionary).get("school", ""))
			var s := normalize(raw, school)
			var errs := validate(s)
			if not errs.is_empty():
				for e in errs:
					errors.append("%s: %s" % [f, e])
				continue
			if spells.has(s["id"]):
				errors.append("%s: doppelte Zauber-ID '%s'" % [f, s["id"]])
				continue
			s["source_file"] = path
			spells[s["id"]] = s
	return {"spells": spells, "errors": errors}


static func _entries(parsed: Variant) -> Array:
	if parsed is Array:
		return (parsed as Array).filter(func(x: Variant) -> bool: return x is Dictionary)
	if parsed is Dictionary:
		var d: Dictionary = parsed
		if d.has("spells") and d["spells"] is Array:
			return _entries(d["spells"])
		if d.has("id"):
			return [d]
	return []
