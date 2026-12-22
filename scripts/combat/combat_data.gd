class_name CombatData
extends RefCounted
## Lädt und cached die Kampfdaten: Monster (data/monsters), Gruppen und
## Zufallstabellen (data/encounters), Fallback-Zauber/-Items und Auto-Presets
## (data/combat). Baut aus einer Begegnung die Gegner-Einheiten.

const MONSTER_DIR := "res://data/monsters/"
const ENCOUNTER_DIR := "res://data/encounters/"
const ITEM_DIR := "res://data/items/"
const FALLBACK_SPELLS := "res://data/combat/fallback_spells.json"
const FALLBACK_ITEMS := "res://data/combat/fallback_items.json"
const PRESETS := "res://data/combat/auto_presets.json"
const RANDOM_ENCOUNTERS := "res://data/combat/random_encounters.json"
const PLACEHOLDER_SPRITE := "res://assets/gfx/placeholder/monster.png"
const MAX_ENEMIES := 9

static var _monsters: Dictionary = {}
static var _groups: Dictionary = {}
static var _tables: Dictionary = {}
static var _spells: Dictionary = {}
static var _items: Dictionary = {}
static var _presets: Dictionary = {}
static var _random: Dictionary = {}
static var _loaded := false


static func reload() -> void:
	_loaded = false
	_ensure_loaded()


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_monsters.clear()
	_groups.clear()
	_tables.clear()
	_spells.clear()
	_items.clear()
	_presets.clear()
	for d in _read_dir(MONSTER_DIR):
		_monsters[str(d.get("id", ""))] = d
	for d in _read_dir(ENCOUNTER_DIR):
		if d.has("table"):
			_tables[str(d.get("id", ""))] = d
		else:
			_groups[str(d.get("id", ""))] = d
	for s in _read_json(FALLBACK_SPELLS).get("spells", []):
		_spells[str(s.get("id", ""))] = s
	for i in _read_json(FALLBACK_ITEMS).get("items", []):
		_items[str(i.get("id", ""))] = i
	for p in _read_json(PRESETS).get("presets", []):
		_presets[str(p.get("id", ""))] = p
	_random = _read_json(RANDOM_ENCOUNTERS)


static func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	return parsed if parsed is Dictionary else {}


static func _read_dir(dir_path: String) -> Array:
	var out: Array = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return out
	var files := dir.get_files()
	files.sort()
	for file in files:
		if file.ends_with(".json"):
			var d := _read_json(dir_path + file)
			if not d.is_empty():
				out.append(d)
	return out


## Gruppen/Tabellen dürfen Aliase sein: {"id": "vault_lich", "alias_of": "vault_boss"}.
static func _resolve_alias(dict: Dictionary, key: String) -> String:
	var seen := 0
	while dict.has(key) and dict[key].has("alias_of") and seen < 8:
		key = str(dict[key]["alias_of"])
		seen += 1
	return key


static func monster(monster_id: String) -> Dictionary:
	_ensure_loaded()
	return _monsters.get(monster_id, {})


static func monster_ids() -> Array:
	_ensure_loaded()
	return _monsters.keys()


static func group(group_id: String) -> Dictionary:
	_ensure_loaded()
	return _groups.get(_resolve_alias(_groups, group_id), {})


static func group_ids() -> Array:
	_ensure_loaded()
	return _groups.keys()


static func table(table_id: String) -> Dictionary:
	_ensure_loaded()
	return _tables.get(_resolve_alias(_tables, table_id), {})


static func table_ids() -> Array:
	_ensure_loaded()
	return _tables.keys()


static func fallback_spell(spell_id: String) -> Dictionary:
	_ensure_loaded()
	return _spells.get(spell_id, {})


static func presets() -> Dictionary:
	_ensure_loaded()
	return _presets


## Item-Daten: ItemDB (Bereich Klassen & Party, löst Aliase auf), sonst Fallback.
static func item(item_id: String) -> Dictionary:
	_ensure_loaded()
	var d := ItemDB.get_item(item_id)
	if not d.is_empty():
		return d
	return _items.get(item_id, {})


## Alle bekannten Verbrauchsgüter (ItemDB + Fallback).
static func consumable_ids() -> Array:
	_ensure_loaded()
	var ids: Array = ItemDB.ids_of_type("consumable").duplicate()
	for iid in _items:
		if iid not in ids:
			ids.append(iid)
	return ids


## Kampfwirkung eines Items im Wirkungsformat (docs/combat.md).
## Versteht das Format von Klassen & Party (use.effect = "heal", "restore_mp",
## "cure", "revive" mit amount/status/fraction) und Dictionaries.
## Ergebnis: {"effect": Dictionary, "target": String, "context": String}.
static func item_use(info: Dictionary) -> Dictionary:
	var use: Dictionary = info.get("use", {})
	var raw: Variant = use.get("effect", {})
	var eff := {}
	if raw is Dictionary:
		eff = raw
	else:
		match str(raw):
			"heal":
				eff = {"heal": int(use.get("amount", 0)), "flat": true}
			"restore_mp":
				eff = {"restore_mp": int(use.get("amount", 0))}
			"cure":
				eff = {"cure": use.get("status", ["poison"])}
			"revive":
				eff = {"revive": 1, "revive_fraction": float(use.get("fraction", 0.25))}
	return {
		"effect": eff,
		"target": str(use.get("target", "ally")),
		"context": str(use.get("context", "both")),
	}


## Aktive Klassenfähigkeit (data/classes/skills.json über ClassRegistry).
static func skill(skill_id: String) -> Dictionary:
	return ClassRegistry.get_skill(skill_id)


## Gruppe aus einer Zufallstabelle wählen (gewichtet). Ist `table_id` selbst
## eine Gruppe, wird sie zurückgegeben.
static func pick_group(table_id: String, rng: RandomNumberGenerator) -> String:
	_ensure_loaded()
	if _groups.has(table_id):
		return table_id
	var entries: Array = table(table_id).get("table", [])
	var total := 0
	for e in entries:
		total += int(e.get("weight", 1))
	if total <= 0:
		return ""
	var roll := rng.randi_range(1, total)
	for e in entries:
		roll -= int(e.get("weight", 1))
		if roll <= 0:
			return str(e.get("group", ""))
	return ""


## Regeln für Zufallsbegegnungen (data/combat/random_encounters.json, #83).
static func random_rules() -> Dictionary:
	_ensure_loaded()
	return _random


## Monsterliste einer Begegnung: encounter.monsters oder Gruppe encounter.group.
static func encounter_monsters(encounter: Dictionary) -> Array:
	if encounter.has("monsters"):
		return encounter["monsters"]
	return group(str(encounter.get("group", ""))).get("monsters", [])


## Schwächungsfaktor (z. B. Boss nach Story-Flag): encounter.weakened → group.weaken_scale.
static func weaken_scale(encounter: Dictionary) -> float:
	if not encounter.get("weakened", false):
		return 1.0
	return float(group(str(encounter.get("group", ""))).get("weaken_scale", 0.75))


static func encounter_level(encounter: Dictionary) -> int:
	if encounter.has("level"):
		return int(encounter["level"])
	return int(group(str(encounter.get("group", ""))).get("level", 0))


static func is_no_flee(encounter: Dictionary) -> bool:
	if encounter.has("no_flee"):
		return bool(encounter["no_flee"])
	return bool(group(str(encounter.get("group", ""))).get("no_flee", false))


## Sprite-Pfad, falls die Datei existiert, sonst der Platzhalter (Grafik-Bereich
## liefert Monster-Sprites unter res://assets/gfx/monsters/<biom>/<id>.png).
static func sprite_path(path: String) -> String:
	if not path.is_empty() and ResourceLoader.exists(path):
		return path
	return PLACEHOLDER_SPRITE


## Sprite für die Kartenansicht (Gruppe → erstes Monster → Platzhalter).
static func group_sprite(group_id: String) -> String:
	var g := group(group_id)
	if g.has("sprite"):
		return sprite_path(str(g["sprite"]))
	for m in g.get("monsters", []):
		var md := monster(str(m.get("id", "")))
		if md.has("sprite"):
			return sprite_path(str(md["sprite"]))
	return PLACEHOLDER_SPRITE


## Baut die Gegner-Einheiten. Eine Gruppe pro Eintrag (Monster-Typ).
static func build_enemies(encounter: Dictionary, rng: RandomNumberGenerator) -> Array:
	var units: Array = []
	var level := encounter_level(encounter)
	var gi := 0
	for entry in encounter_monsters(encounter):
		var mid := str(entry.get("id", ""))
		var md := monster(mid)
		if md.is_empty():
			push_warning("Kampf: unbekanntes Monster '%s'" % mid)
			continue
		var count_v: Variant = entry.get("count", 1)
		var count := 1
		if count_v is Array and count_v.size() >= 2:
			count = rng.randi_range(int(count_v[0]), int(count_v[1]))
		else:
			count = int(count_v)
		var scale := CombatRules.level_scale(level, int(md.get("level", 1)))
		scale *= weaken_scale(encounter)
		var group_id := "%s#%d" % [mid, gi]
		for i in count:
			if units.size() >= MAX_ENEMIES:
				break
			var u := CombatUnit.from_monster(md, "%s_%d" % [group_id, i + 1], group_id, scale)
			if count > 1:
				u.display_name = "%s %s" % [u.display_name, char(65 + i)]
			u.data["sprite"] = sprite_path(str(u.data.get("sprite", "")))
			# Farbton nur für den Platzhalter (unterscheidbare Gegner ohne eigene Grafik).
			u.data["placeholder"] = u.data["sprite"] == PLACEHOLDER_SPRITE
			units.append(u)
		gi += 1
	return units
