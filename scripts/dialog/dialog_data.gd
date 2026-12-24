class_name DialogData
extends RefCounted
## Laden, Lokalisieren und Validieren von Dialog-, Shop- und Quest-Daten (#45).
## Format: data/dialogs/README.md. Alle Funktionen sind statisch.

const DIALOG_DIR := "res://data/dialogs/"
const SHOP_DIR := "res://data/dialogs/shops/"
const QUEST_DIR := "res://data/quests/"
const DEFAULT_LANG := "de"
## Ziel-Knoten, der den Dialog beendet.
const END := "end"

const CONDITION_KEYS := [
	"flag", "not", "all", "any", "quest", "item", "gold", "class", "seen", "reading", "find"
]
const EFFECT_KEYS := [
	"set_flag",
	"clear_flag",
	"quest_start",
	"quest_stage",
	"quest_advance",
	"quest_complete",
	"quest_fail",
	"give_item",
	"take_item",
	"give_gold",
	"take_gold",
	"give_xp",
	"heal_party",
	"log",
	"encounter",
	"start_dialog",
	"remove_entity",
	"find",
	"end",
]
const QUEST_STATES := ["inactive", "active", "done", "failed"]


## Liest eine JSON-Datei. Leeres Dictionary bei Fehler.
static func read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed
	push_warning("DialogData: ungültiges JSON in %s" % path)
	return {}


static func dialog_path(dialog_id: String) -> String:
	return DIALOG_DIR + dialog_id + ".json"


static func load_dialog(dialog_id: String) -> Dictionary:
	return read_json(dialog_path(dialog_id))


static func load_shop(shop_id: String) -> Dictionary:
	return read_json(SHOP_DIR + shop_id + ".json")


static func load_quest(quest_id: String) -> Dictionary:
	return read_json(QUEST_DIR + quest_id + ".json")


## IDs aller JSON-Dateien eines Verzeichnisses (ohne Endung, sortiert).
static func list_ids(dir_path: String) -> PackedStringArray:
	var ids := PackedStringArray()
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return ids
	for f in dir.get_files():
		if f.ends_with(".json"):
			ids.append(f.get_basename())
	ids.sort()
	return ids


## Text kann String oder {"de": "...", "en": "..."} sein (Lokalisierung vorbereitet).
static func localize(value: Variant) -> String:
	if value is String:
		return value
	if value is Dictionary:
		var d: Dictionary = value
		var lang := TranslationServer.get_locale().substr(0, 2)
		if d.has(lang):
			return str(d[lang])
		if d.has(DEFAULT_LANG):
			return str(d[DEFAULT_LANG])
		if not d.is_empty():
			return str(d.values()[0])
	if value == null:
		return ""
	return str(value)


## Anzeigename eines Items, sonst die ID.
static func item_name(item_id: String) -> String:
	return localize(ItemDB.get_item(item_id).get("name", item_id))


# --- Validierung ---------------------------------------------------------------


## Prüft einen Dialog. `known_quests` (optional) = gültige Quest-IDs,
## `known_dialogs` (optional) = gültige Dialog-IDs für start_dialog.
## Liefert eine Liste lesbarer Fehlermeldungen (leer = gültig).
static func validate_dialog(
	data: Dictionary, known_quests: Array = [], known_dialogs: Array = []
) -> Array[String]:
	var errors: Array[String] = []
	var ctx := {"errors": errors, "quests": known_quests, "dialogs": known_dialogs}
	if str(data.get("id", "")).is_empty():
		errors.append("Feld 'id' fehlt")
	var nodes: Variant = data.get("nodes")
	if not nodes is Dictionary or (nodes as Dictionary).is_empty():
		errors.append("Feld 'nodes' fehlt oder ist leer")
		return errors
	ctx["nodes"] = nodes
	var start := str(data.get("start", ""))
	if start.is_empty() or not (nodes as Dictionary).has(start):
		errors.append("Startknoten '%s' existiert nicht" % start)
	var speakers: Dictionary = data.get("speakers", {})
	for kw: String in data.get("keywords", {}):
		_check_target(ctx, "keywords.%s" % kw, data["keywords"][kw])
	for node_id: String in nodes:
		var node: Variant = nodes[node_id]
		var where := "Knoten '%s'" % node_id
		if not node is Dictionary:
			errors.append("%s ist kein Objekt" % where)
			continue
		_validate_node(ctx, where, node, speakers)
	return errors


static func _validate_node(
	ctx: Dictionary, where: String, node: Dictionary, speakers: Dictionary
) -> void:
	var errors: Array[String] = ctx["errors"]
	if node.has("branch"):
		var branch: Variant = node["branch"]
		if not branch is Array or (branch as Array).is_empty():
			errors.append("%s: 'branch' muss eine nicht-leere Liste sein" % where)
			return
		for i in (branch as Array).size():
			var b: Variant = branch[i]
			if not b is Dictionary or not (b as Dictionary).has("node"):
				errors.append("%s: branch[%d] braucht 'node'" % [where, i])
				continue
			_check_target(ctx, "%s branch[%d]" % [where, i], b["node"])
			if b.has("if"):
				_validate_condition(ctx, "%s branch[%d]" % [where, i], b["if"])
		return
	if not node.has("text") and not node.has("shop"):
		errors.append("%s: 'text' fehlt" % where)
	var spk := str(node.get("speaker", ""))
	if not spk.is_empty() and not speakers.has(spk):
		errors.append("%s: Sprecher '%s' nicht in 'speakers'" % [where, spk])
	if node.has("next"):
		_check_target(ctx, where + " next", node["next"])
	if node.has("shop") and load_shop(str(node["shop"])).is_empty():
		errors.append("%s: Shop '%s' nicht gefunden" % [where, node["shop"]])
	_validate_effects(ctx, where, node.get("effects", []))
	for kw: String in node.get("keywords", {}):
		_check_target(ctx, "%s keywords.%s" % [where, kw], node["keywords"][kw])
	var choices: Variant = node.get("choices", [])
	if not choices is Array:
		errors.append("%s: 'choices' muss eine Liste sein" % where)
		return
	for i in (choices as Array).size():
		var c: Variant = choices[i]
		var cw := "%s choice[%d]" % [where, i]
		if not c is Dictionary:
			errors.append("%s ist kein Objekt" % cw)
			continue
		if not (c as Dictionary).has("text"):
			errors.append("%s: 'text' fehlt" % cw)
		if c.has("next"):
			_check_target(ctx, cw, c["next"])
		elif not node.has("next"):
			errors.append("%s: 'next' fehlt" % cw)
		if c.has("if"):
			_validate_condition(ctx, cw, c["if"])
		_validate_effects(ctx, cw, c.get("effects", []))


static func _check_target(ctx: Dictionary, where: String, target: Variant) -> void:
	var t := str(target)
	if t != END and not (ctx["nodes"] as Dictionary).has(t):
		(ctx["errors"] as Array[String]).append("%s: Ziel '%s' existiert nicht" % [where, t])


static func _validate_condition(ctx: Dictionary, where: String, cond: Variant) -> void:
	var errors: Array[String] = ctx["errors"]
	if cond is Array:
		for c: Variant in cond:
			_validate_condition(ctx, where, c)
		return
	if not cond is Dictionary:
		errors.append("%s: Bedingung muss Objekt oder Liste sein" % where)
		return
	var d: Dictionary = cond
	var key := _primary_key(d, CONDITION_KEYS)
	if key.is_empty():
		errors.append("%s: unbekannte Bedingung %s" % [where, JSON.stringify(d)])
		return
	match key:
		"not":
			_validate_condition(ctx, where, d["not"])
		"all", "any":
			_validate_condition(ctx, where, d[key])
		"quest":
			_check_quest(ctx, where, d["quest"])
			var st := str(d.get("state", "active"))
			if not st in QUEST_STATES:
				errors.append("%s: unbekannter Quest-Zustand '%s'" % [where, st])
		"reading":
			_check_reading(ctx, where, d)


static func _check_reading(ctx: Dictionary, where: String, cond: Dictionary) -> void:
	var path := "res://data/questions/%s.json" % cond["reading"]
	var ids: Array[String] = []
	if FileAccess.file_exists(path):
		for r: Dictionary in read_json(path).get("readings", []):
			ids.append(str(r["id"]))
	if ids.is_empty() or (cond.has("is") and not str(cond["is"]) in ids):
		(ctx["errors"] as Array[String]).append(
			"%s: Deutung %s existiert nicht" % [where, JSON.stringify(cond)]
		)


static func _validate_effects(ctx: Dictionary, where: String, effects: Variant) -> void:
	var errors: Array[String] = ctx["errors"]
	if not effects is Array:
		errors.append("%s: 'effects' muss eine Liste sein" % where)
		return
	for e: Variant in effects:
		if not e is Dictionary:
			errors.append("%s: Effekt ist kein Objekt" % where)
			continue
		var key := _primary_key(e, EFFECT_KEYS)
		if key.is_empty():
			errors.append("%s: unbekannter Effekt %s" % [where, JSON.stringify(e)])
			continue
		if key.begins_with("quest_"):
			_check_quest(ctx, where, e[key])
		elif key == "start_dialog":
			var dl: Array = ctx["dialogs"]
			if not dl.is_empty() and not str(e[key]) in dl:
				errors.append("%s: Dialog '%s' existiert nicht" % [where, e[key]])
		elif key == "encounter":
			_validate_effects(ctx, where + " on_victory", e.get("on_victory", []))
			_validate_effects(ctx, where + " on_defeat", e.get("on_defeat", []))


static func _check_quest(ctx: Dictionary, where: String, quest_id: Variant) -> void:
	var ql: Array = ctx["quests"]
	if not ql.is_empty() and not str(quest_id) in ql:
		(ctx["errors"] as Array[String]).append(
			"%s: Quest '%s' existiert nicht" % [where, quest_id]
		)


## Erster Schlüssel aus `keys`, der in `d` vorkommt (Reihenfolge von `keys`).
static func _primary_key(d: Dictionary, keys: Array) -> String:
	for k: String in keys:
		if d.has(k):
			return k
	return ""


## Prüft eine Quest-Definition.
static func validate_quest(data: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	if str(data.get("id", "")).is_empty():
		errors.append("Feld 'id' fehlt")
	if not data.has("title"):
		errors.append("Feld 'title' fehlt")
	var stages: Variant = data.get("stages")
	if not stages is Array or (stages as Array).is_empty():
		errors.append("Feld 'stages' fehlt oder ist leer")
		return errors
	for n in (stages as Array).size():
		var todo: Variant = stages[n].get("todo") if stages[n] is Dictionary else null
		if not todo is Array:
			continue
		var ctx := {"errors": errors, "quests": [], "dialogs": []}
		for option: Dictionary in todo:
			if option.has("if"):
				_validate_condition(ctx, "Stufe %d todo" % n, option["if"])
		if (todo as Array).is_empty() or (todo as Array)[-1].has("if"):
			errors.append("Stufe %d: 'todo' braucht am Ende einen Satz ohne 'if'" % n)
	var rewards: Variant = data.get("rewards", {})
	if not rewards is Dictionary:
		errors.append("'rewards' muss ein Objekt sein")
	return errors


## Prüft eine Shop-Definition.
static func validate_shop(data: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	if str(data.get("id", "")).is_empty():
		errors.append("Feld 'id' fehlt")
	var items: Variant = data.get("items")
	if not items is Array or (items as Array).is_empty():
		errors.append("Feld 'items' fehlt oder ist leer")
		return errors
	for i in (items as Array).size():
		var it: Variant = items[i]
		if not it is Dictionary or not (it as Dictionary).has("item"):
			errors.append("items[%d]: 'item' fehlt" % i)
		elif int(it.get("price", -1)) < 0:
			errors.append("items[%d]: 'price' fehlt oder negativ" % i)
	return errors
