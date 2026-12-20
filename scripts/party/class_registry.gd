class_name ClassRegistry
extends RefCounted
## Statischer Zugriff auf die Klassen-/Balancing-Daten unter `data/classes/`
## (Klassen, Völker, Fähigkeiten, Progression, Presets). Alles wird beim
## ersten Zugriff geladen und gecacht; `reload()` verwirft den Cache.
##
## Klassen-Dateien: jede `data/classes/*.json` mit Feld `"id"` und `"hp_base"`.
## Sonderdateien: `progression.json`, `races.json`, `skills.json`, `presets.json`.

const DATA_DIR := "res://data/classes/"

static var _classes: Dictionary = {}
static var _races: Dictionary = {}
static var _skills: Dictionary = {}
static var _presets: Dictionary = {}
static var _progression: Dictionary = {}
static var _loaded := false


static func reload() -> void:
	_loaded = false
	_ensure_loaded()


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_classes.clear()
	_races.clear()
	_skills.clear()
	_presets.clear()
	_progression = load_json(DATA_DIR.path_join("progression.json"))
	for r: Dictionary in load_json(DATA_DIR.path_join("races.json")).get("races", []):
		_races[r["id"]] = r
	for s: Dictionary in load_json(DATA_DIR.path_join("skills.json")).get("skills", []):
		_skills[s["id"]] = s
	for p: Dictionary in load_json(DATA_DIR.path_join("presets.json")).get("presets", []):
		_presets[p["id"]] = p
	for file in DirAccess.get_files_at(DATA_DIR):
		if not file.ends_with(".json"):
			continue
		var d := load_json(DATA_DIR.path_join(file))
		if d.has("id") and d.has("hp_base"):
			_classes[d["id"]] = d


## Liest eine JSON-Datei als Dictionary ({} bei Fehler).
static func load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		return parsed
	push_error("ClassRegistry: ungültiges JSON in %s" % path)
	return {}


# --- Klassen ------------------------------------------------------------------------


static func class_ids() -> Array:
	_ensure_loaded()
	var ids := _classes.keys()
	ids.sort()
	return ids


static func has_class(class_id: String) -> bool:
	_ensure_loaded()
	return _classes.has(class_id)


static func get_class_data(class_id: String) -> Dictionary:
	_ensure_loaded()
	return _classes.get(class_id, {})


static func class_name_of(class_id: String) -> String:
	return str(get_class_data(class_id).get("name", class_id))


## Zauberschulen der Klasse (z. B. ["fire", "ice", ...]). Vertrag mit Bereich Zauber.
static func spell_schools(class_id: String) -> Array:
	return get_class_data(class_id).get("spell_schools", [])


## Höchste Zauberstufe, die die Klasse auf `level` wirken darf (0 = keine).
static func max_spell_level(class_id: String, level: int) -> int:
	var table: Dictionary = get_class_data(class_id).get("spell_levels", {})
	var best := 0
	for key: String in table:
		if level >= int(key):
			best = maxi(best, int(table[key]))
	return best


## Titel der Klasse für ein Level (höchste Schwelle <= level).
static func title_for(class_id: String, level: int) -> String:
	var table: Dictionary = get_class_data(class_id).get("titles", {})
	var best_lvl := -1
	var title := ""
	for key: String in table:
		if level >= int(key) and int(key) > best_lvl:
			best_lvl = int(key)
			title = str(table[key])
	return title


# --- Völker -------------------------------------------------------------------------


static func race_ids() -> Array:
	_ensure_loaded()
	return _races.keys()


static func get_race(race_id: String) -> Dictionary:
	_ensure_loaded()
	return _races.get(race_id, {})


# --- Fähigkeiten --------------------------------------------------------------------


static func skill_ids() -> Array:
	_ensure_loaded()
	return _skills.keys()


static func get_skill(skill_id: String) -> Dictionary:
	_ensure_loaded()
	return _skills.get(skill_id, {})


## Eintrag des Skillbaums einer Klasse für eine Fähigkeit ({} wenn nicht enthalten).
static func skill_tree_entry(class_id: String, skill_id: String) -> Dictionary:
	for e: Dictionary in get_class_data(class_id).get("skill_tree", []):
		if e.get("skill", "") == skill_id:
			return e
	return {}


# --- Presets ------------------------------------------------------------------------


static func preset_ids() -> Array:
	_ensure_loaded()
	return _presets.keys()


static func get_preset(preset_id: String) -> Dictionary:
	_ensure_loaded()
	return _presets.get(preset_id, {})


# --- Progression / Balancing ----------------------------------------------------------


static func progression() -> Dictionary:
	_ensure_loaded()
	return _progression


static func attribute_keys() -> Array:
	return progression().get("attribute_order", ["str", "dex", "con", "int", "wis", "cha"])


static func attribute_name(attr: String) -> String:
	return str(progression().get("attributes", {}).get(attr, attr))


static func max_level() -> int:
	return int(progression().get("max_level", 20))


## Gesamt-XP, die für `level` nötig sind (Level 1 = 0). Tabelle hat Vorrang vor Kurve.
static func xp_for_level(level: int) -> int:
	if level <= 1:
		return 0
	var curve: Dictionary = progression().get("xp_curve", {})
	var table: Array = curve.get("table", [])
	if level - 1 < table.size():
		return int(table[level - 1])
	var base := float(curve.get("base", 100))
	var expo := float(curve.get("exponent", 1.8))
	return int(round(base * pow(level - 1, expo)))


## Level, das zu einer XP-Summe gehört (gedeckelt auf max_level).
static func level_for_xp(xp: int) -> int:
	var lvl := 1
	while lvl < max_level() and xp >= xp_for_level(lvl + 1):
		lvl += 1
	return lvl
