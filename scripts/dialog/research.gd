extends Node
## Autoload "Research": Forscherbuch – Funde, Fragen, Deutungen (docs/story.md).
## Daten: data/finds/<karte>.json, data/questions/<id>.json (Formate: README.md dort).
##
## - Funde entstehen von selbst: Schild gelesen, Ort betreten (Events.entity_examined) oder
##   Gesprächsknoten gezeigt (Dialog.node_changed).
## - Eine Frage erscheint, sobald genug ihrer auslösenden Funde da sind.
## - Der Spieler legt 2–3 Funde auf und wählt eine Deutung, sobald alle aufgelegten Funde
##   über gemeinsame Merkmale verbunden sind. Ob sie stimmt, sagt das Buch nicht.
## - Dialoge reagieren über die Bedingung {"reading": "<frage>", "is": "<deutung>"}.
## - Widerspricht ein Fund, wird die Deutung durchgestrichen: sofort bei einem neuen Fund,
##   bei einem schon bekannten erst nach `rethink_minutes` Spielzeit.

signal changed
## Zahl der Neuigkeiten hat sich geändert; `added`: Es ist gerade etwas dazugekommen.
signal news_changed(added: bool)

const SAVE_KEY := "research"
const FIND_DIR := "res://data/finds/"
const QUESTION_DIR := "res://data/questions/"
const MAX_LAID := 3
const MIN_LAID := 2
const RETHINK_MINUTES := 240

## Fund-ID -> Definition (Reihenfolge der Dateien, ergänzt um "map")
var finds: Dictionary = {}
## Frage-ID -> Definition
var questions: Dictionary = {}

## Fund-ID -> laufende Nummer
var _found: Dictionary = {}
## Im Buch noch nicht angesehen: Fund-ID, "question:<id>" oder "quest:<id>"
var _unread: Dictionary = {}
## Dazugekommen, seit das Buch zuletzt offen war (gleiche Schlüssel, neueste zuletzt)
var _news: Dictionary = {}
## Frage-ID -> {"order", "laid": [Fund-ID], "reading", "since", "struck": {Deutung: Fund-ID}}
var _open: Dictionary = {}
var _by_entity: Dictionary = {}
var _by_node: Dictionary = {}
var _by_item: Dictionary = {}
var _from_save := false


func _ready() -> void:
	load_definitions()
	SaveSystem.register_provider(SAVE_KEY, self)
	Events.entity_examined.connect(_on_entity_examined)
	Events.world_time_changed.connect(func(_m: int, _p: String) -> void: _rethink())
	Events.game_loaded.connect(_on_game_loaded)
	Events.map_loaded.connect(func(_m: DungeonMap) -> void: _check_items())
	Party.inventory.changed.connect(func(_i: String, _n: int) -> void: _check_items())
	Dialog.node_changed.connect(_on_dialog_node)
	Events.quest_updated.connect(func(id: String) -> void: _add_news("quest:" + id))


# --- Definitionen -----------------------------------------------------------------


func load_definitions() -> void:
	finds.clear()
	questions.clear()
	_by_entity.clear()
	_by_node.clear()
	_by_item.clear()
	var files: Array[Dictionary] = []
	for file_id in DialogData.list_ids(FIND_DIR):
		files.append(DialogData.read_json(FIND_DIR + file_id + ".json"))
		files[-1]["map"] = file_id
	files.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool:
			return int(a.get("order", 0)) < int(b.get("order", 0))
	)
	for data in files:
		for f: Dictionary in data.get("finds", []):
			register_find(f, data["map"])
	for qid in DialogData.list_ids(QUESTION_DIR):
		questions[qid] = DialogData.read_json(QUESTION_DIR + qid + ".json")


func register_find(find: Dictionary, map_id: String) -> void:
	var f := find.duplicate(true)
	f["map"] = map_id
	finds[str(f["id"])] = f
	for e: String in f.get("entities", []):
		_by_entity["%s:%s" % [map_id, e]] = f["id"]
	for n: String in f.get("nodes", []):
		_by_node[n] = f["id"]
	for i: String in f.get("items", []):
		_by_item[i] = f["id"]


func get_find(find_id: String) -> Dictionary:
	return finds.get(find_id, {})


func get_question(question_id: String) -> Dictionary:
	return questions.get(question_id, {})


# --- Funde ------------------------------------------------------------------------


func has_find(find_id: String) -> bool:
	return _found.has(find_id)


## Gefundenes in Reihenfolge der Karten und Dateien (für die Liste im Buch).
func found_ids() -> Array[String]:
	var out: Array[String] = []
	for id: String in finds:
		if _found.has(id):
			out.append(id)
	return out


## Trägt einen Fund ein. true = neu. `silent`: ohne Meldung und Effekte (alte Spielstände).
func add_find(find_id: String, silent := false) -> bool:
	if _found.has(find_id):
		return false
	var f := get_find(find_id)
	if f.is_empty():
		push_warning("Research: unbekannter Fund '%s'" % find_id)
		return false
	_found[find_id] = _found.size() + 1
	_unread[find_id] = true
	if not silent:
		_add_news(find_id)
		Events.log_message("Fund: %s" % DialogData.localize(f["title"]), "dialog")
	_open_questions(silent)
	for qid: String in _open:
		var r := reading(qid)
		if not r.is_empty() and find_id in _reading_def(qid, r).get("contradicted_by", []):
			_strike(qid, r, find_id)
	if not silent:
		Dialog.apply_effects(f.get("effects", []))
	changed.emit()
	return true


## Schlüssel wie in `_unread`.
func is_unread(key: String) -> bool:
	return _unread.has(key)


func mark_read(key: String) -> void:
	_unread.erase(key)


# --- Neuigkeiten ------------------------------------------------------------------


## Einträge, die dazukamen, seit das Buch zuletzt offen war (Marke am Buch-Knopf).
func news_count() -> int:
	return _news.size()


## Schlüssel des neuesten Eintrags, "" wenn es nichts Neues gibt.
func latest_news() -> String:
	return "" if _news.is_empty() else str(_news.keys()[-1])


## Das Buch wurde aufgeschlagen: Die Marke verschwindet, ungelesene Zeilen bleiben markiert.
func see_news() -> void:
	if not _news.is_empty():
		_news.clear()
		news_changed.emit(false)


func _add_news(key: String) -> void:
	_unread[key] = true
	_news.erase(key)  # erneut geändert: wieder der neueste
	_news[key] = true
	news_changed.emit(true)


## Felder der aktuellen Karte mit noch nicht eingetragenen Funden (Option „Offene Spuren“).
func open_traces(map: DungeonMap) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if map == null:
		return out
	for e in map.entities:
		var id := str(_by_entity.get("%s:%s" % [map.id, e.get("id", "")], ""))
		if not id.is_empty() and not _found.has(id):
			out.append(Vector2i(int(e.get("x", -1)), int(e.get("y", -1))))
	return out


# --- Fragen -----------------------------------------------------------------------


func question_ids() -> Array[String]:
	var out: Array[String] = []
	out.assign(_open.keys())
	out.sort_custom(func(a: String, b: String) -> bool: return _open[a].order < _open[b].order)
	return out


func laid(question_id: String) -> Array[String]:
	var out: Array[String] = []
	out.assign(_open.get(question_id, {}).get("laid", []))
	return out


## Legt einen Fund auf oder nimmt ihn weg. false = nicht möglich (voll, unbekannt).
func toggle_laid(question_id: String, find_id: String) -> bool:
	if not _open.has(question_id) or not _found.has(find_id):
		return false
	var list: Array = _open[question_id]["laid"]
	if find_id in list:
		list.erase(find_id)
	elif list.size() >= MAX_LAID:
		return false
	else:
		list.append(find_id)
	changed.emit()
	return true


## Gemeinsame Merkmale zweier Funde ("time:…", "person:…", "sign:…").
func common_tags(a: String, b: String) -> Array[String]:
	var out: Array[String] = []
	for t: String in get_find(a).get("tags", []):
		if t in get_find(b).get("tags", []):
			out.append(t)
	return out


## Sind mindestens zwei Funde aufgelegt und alle miteinander verbunden (auch über Dritte)?
func can_interpret(question_id: String) -> bool:
	var list := laid(question_id)
	if list.size() < MIN_LAID:
		return false
	var reached := {list[0]: true}
	for _i in list.size():
		for a: String in list:
			for b: String in list:
				if reached.has(a) and not common_tags(a, b).is_empty():
					reached[b] = true
	return reached.size() == list.size()


## Gewählte Deutung, "" wenn keine.
func reading(question_id: String) -> String:
	return str(_open.get(question_id, {}).get("reading", ""))


## Durchgestrichene Deutungen: {Deutungs-ID: widersprechender Fund}.
func struck(question_id: String) -> Dictionary:
	return _open.get(question_id, {}).get("struck", {})


## Wählt eine Deutung (auch neu, solange sie nicht durchgestrichen ist).
func choose_reading(question_id: String, reading_id: String) -> bool:
	if _reading_def(question_id, reading_id).is_empty() or not can_interpret(question_id):
		return false
	if struck(question_id).has(reading_id) or reading(question_id) == reading_id:
		return false
	_open[question_id]["reading"] = reading_id
	_open[question_id]["since"] = World.minutes
	changed.emit()
	return true


func _reading_def(question_id: String, reading_id: String) -> Dictionary:
	if not _open.has(question_id):
		return {}
	for r: Dictionary in get_question(question_id).get("readings", []):
		if str(r["id"]) == reading_id:
			return r
	return {}


func _open_questions(silent: bool) -> void:
	for qid: String in questions:
		if _open.has(qid):
			continue
		var cond: Dictionary = questions[qid].get("appears", {})
		var n := 0
		for f: String in cond.get("finds", []):
			n += int(_found.has(f))
		if n < int(cond.get("count", 2)):
			continue
		_open[qid] = {"order": _open.size(), "laid": [], "reading": "", "since": 0, "struck": {}}
		if not silent:
			var title := DialogData.localize(questions[qid]["title"])
			Events.log_message("Neue Frage: %s" % title, "dialog")
			_add_news("question:" + qid)


func _strike(question_id: String, reading_id: String, find_id: String) -> void:
	_open[question_id]["struck"][reading_id] = find_id
	_open[question_id]["reading"] = ""
	var text := DialogData.localize(_reading_def(question_id, reading_id)["text"])
	Events.log_message("Im Buch durchgestrichen: %s" % text, "dialog")
	_add_news("question:" + question_id)


## Bekannte Widersprüche fallen erst nach einiger Zeit auf.
func _rethink() -> void:
	var hit := false
	for qid: String in _open:
		var r := reading(qid)
		if r.is_empty():
			continue
		var wait := int(get_question(qid).get("rethink_minutes", RETHINK_MINUTES))
		if World.minutes - int(_open[qid]["since"]) < wait:
			continue
		for f: String in _reading_def(qid, r).get("contradicted_by", []):
			if _found.has(f):
				_strike(qid, r, f)
				hit = true
				break
	if hit:
		changed.emit()


# --- Auslöser ---------------------------------------------------------------------


func _on_entity_examined(entity_id: String) -> void:
	if Game.map == null:
		return
	var id := str(_by_entity.get("%s:%s" % [Game.map.id, entity_id], ""))
	if not id.is_empty():
		add_find(id)


## Gegenstände im Gepäck, die ein Fund sind (erst, wenn das Spiel läuft).
func _check_items() -> void:
	if Game.map == null:
		return
	for i: String in _by_item:
		if not _found.has(_by_item[i]) and Party.inventory.count(i) > 0:
			add_find(_by_item[i])


func _on_dialog_node(node: Dictionary) -> void:
	var id := str(_by_node.get("%s:%s" % [node.get("dialog", ""), node.get("id", "")], ""))
	if not id.is_empty():
		add_find(id)


## Stände von vor dem Forscherbuch: Funde aus bereits geführten Gesprächen und gelesenen
## Schriftstücken nachtragen. Schilder stehen noch da und lassen sich erneut lesen.
func _on_game_loaded(_slot: int) -> void:
	if not _from_save:
		reset()
	_from_save = false
	for node_id: String in _by_node:
		if Dialog.has_seen(node_id):
			add_find(_by_node[node_id], true)


# --- Zustand ----------------------------------------------------------------------


func reset() -> void:
	_from_save = false
	_found.clear()
	_unread.clear()
	_news.clear()
	_open.clear()
	changed.emit()
	news_changed.emit(false)


func save_data() -> Dictionary:
	return {
		"found": _found.duplicate(),
		"unread": _unread.duplicate(),
		"news": _news.keys(),
		"open": _open.duplicate(true)
	}


func load_data(data: Dictionary) -> void:
	_from_save = true
	_found = {}
	_unread = {}
	_news = {}
	_open = {}
	# Unbekannte IDs (z. B. aus neueren Ständen) still weglassen
	for id: String in data.get("found", {}):
		if finds.has(id):
			_found[id] = int(data["found"][id])
	for id: String in data.get("unread", {}):
		if _knows(id):
			_unread[id] = true
	for id: String in data.get("news", []):
		if _knows(id):
			_news[id] = true
	for qid: String in data.get("open", {}):
		if not questions.has(qid):
			continue
		var s: Dictionary = data["open"][qid]
		_open[qid] = {
			"order": int(s.get("order", _open.size())),
			"laid":
			(s.get("laid", []) as Array).filter(func(f: String) -> bool: return _found.has(f)),
			"reading": "",
			"since": int(s.get("since", 0)),
			"struck": (s.get("struck", {}) as Dictionary).duplicate(),
		}
		if not _reading_def(qid, str(s.get("reading", ""))).is_empty():
			_open[qid]["reading"] = str(s["reading"])
	_open_questions(true)
	changed.emit()
	news_changed.emit(false)


func _knows(key: String) -> bool:
	if key.begins_with("question:"):
		return questions.has(key.trim_prefix("question:"))
	return _found.has(key) or key.begins_with("quest:")
