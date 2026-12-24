extends Node
## Autoload "Quests": Quest-Zustände, Stufen, Belohnungen und Journal (#47).
## Definitionen: data/quests/<id>.json (Format: data/quests/README.md).
## Welt-Flags liegen in Game.flags; Quests setzt sie nur über Game.set_flag().
##
## Zustände: "inactive" → "active" (Stufe 0..n-1) → "done" | "failed".
## Jede Änderung emittiert Events.quest_updated(id) und journal_changed.

signal journal_changed

const SAVE_KEY := "quests"
const INACTIVE := "inactive"
const ACTIVE := "active"
const DONE := "done"
const FAILED := "failed"

## Optionaler Party-Ersatz (Tests). null = Autoload "Party".
var party: Object = null

var _defs: Dictionary = {}
## id -> {"state": String, "stage": int, "order": int}
var _states: Dictionary = {}
## Chronologische Journal-Einträge: {"quest": id, "text": String, "time": float}
var _log: Array[Dictionary] = []
var _order := 0


func _ready() -> void:
	SaveSystem.register_provider(SAVE_KEY, self)


# --- Definitionen -----------------------------------------------------------------


func get_quest(quest_id: String) -> Dictionary:
	if not _defs.has(quest_id):
		_defs[quest_id] = DialogData.load_quest(quest_id)
	return _defs[quest_id]


## Registriert eine Quest-Definition zur Laufzeit (Tests, generierte Quests).
func register_quest(data: Dictionary) -> void:
	_defs[str(data.get("id", ""))] = data


func has_quest(quest_id: String) -> bool:
	return not get_quest(quest_id).is_empty()


func all_quest_ids() -> PackedStringArray:
	return DialogData.list_ids(DialogData.QUEST_DIR)


func get_title(quest_id: String) -> String:
	return DialogData.localize(get_quest(quest_id).get("title", quest_id))


func stage_count(quest_id: String) -> int:
	return (get_quest(quest_id).get("stages", []) as Array).size()


func stage_text(quest_id: String, stage: int) -> String:
	var stages: Array = get_quest(quest_id).get("stages", [])
	if stage < 0 or stage >= stages.size():
		return ""
	var s: Variant = stages[stage]
	if s is Dictionary:
		return DialogData.localize((s as Dictionary).get("text", ""))
	return DialogData.localize(s)


## Was gerade offen ist: ein Satz aus `todo` der aktuellen Stufe, sonst die Notiz der Stufe.
## `todo` darf eine Liste {"if": Bedingung, "text"} sein; der erste passende Satz gilt.
func todo(quest_id: String) -> String:
	if not is_active(quest_id):
		return ""
	var stages: Array = get_quest(quest_id).get("stages", [])
	var n := get_stage(quest_id)
	var t: Variant = null
	if n >= 0 and n < stages.size() and stages[n] is Dictionary:
		t = stages[n].get("todo")
	if t is Array:
		for option: Dictionary in t:
			if Dialog.evaluate(option.get("if")):
				return DialogData.localize(option["text"])
		t = null
	return stage_text(quest_id, n) if t == null else DialogData.localize(t)


# --- Zustand ----------------------------------------------------------------------


func get_state(quest_id: String) -> String:
	return str(_states.get(quest_id, {}).get("state", INACTIVE))


func get_stage(quest_id: String) -> int:
	return int(_states.get(quest_id, {}).get("stage", -1))


func is_active(quest_id: String) -> bool:
	return get_state(quest_id) == ACTIVE


func is_done(quest_id: String) -> bool:
	return get_state(quest_id) == DONE


## Startet eine Quest (nur aus "inactive"). Liefert true bei Erfolg.
func start(quest_id: String) -> bool:
	if get_state(quest_id) != INACTIVE:
		return false
	if not has_quest(quest_id):
		push_warning("Quests: unbekannte Quest '%s'" % quest_id)
		return false
	_order += 1
	_states[quest_id] = {"state": ACTIVE, "stage": 0, "order": _order}
	Events.log_message("Im Buch: %s" % get_title(quest_id), "dialog")
	_add_log(quest_id, stage_text(quest_id, 0))
	_changed(quest_id)
	return true


## Setzt die Stufe (startet die Quest bei Bedarf). Stufe >= Anzahl → abgeschlossen.
func set_stage(quest_id: String, stage: int) -> bool:
	var st := get_state(quest_id)
	if st == DONE or st == FAILED:
		return false
	if st == INACTIVE and not start(quest_id):
		return false
	if stage >= stage_count(quest_id):
		return complete(quest_id)
	stage = maxi(0, stage)
	if stage == get_stage(quest_id):
		return false
	_states[quest_id]["stage"] = stage
	_add_log(quest_id, stage_text(quest_id, stage))
	Events.log_message("Im Buch ergänzt: %s" % get_title(quest_id), "dialog")
	_changed(quest_id)
	return true


func advance(quest_id: String) -> bool:
	if get_state(quest_id) == INACTIVE:
		return start(quest_id)
	return set_stage(quest_id, get_stage(quest_id) + 1)


## Schließt eine Quest ab und vergibt die Belohnung (auch ohne vorherigen Start).
func complete(quest_id: String) -> bool:
	var st := get_state(quest_id)
	if st == DONE or st == FAILED or not has_quest(quest_id):
		return false
	if st == INACTIVE:
		_order += 1
		_states[quest_id] = {"state": ACTIVE, "stage": 0, "order": _order}
	_states[quest_id]["state"] = DONE
	var q := get_quest(quest_id)
	_add_log(quest_id, DialogData.localize(q.get("done_text", "Erledigt.")))
	Events.log_message("Erledigt: %s" % get_title(quest_id), "dialog")
	_grant_rewards(q.get("rewards", {}))
	_changed(quest_id)
	return true


func fail(quest_id: String) -> bool:
	if get_state(quest_id) != ACTIVE:
		return false
	_states[quest_id]["state"] = FAILED
	var q := get_quest(quest_id)
	_add_log(quest_id, DialogData.localize(q.get("fail_text", "Gescheitert.")))
	Events.log_message("Gescheitert: %s" % get_title(quest_id), "dialog")
	_changed(quest_id)
	return true


func _grant_rewards(rewards: Dictionary) -> void:
	var p := DialogPartyAccess.resolve(party)
	var gold := int(rewards.get("gold", 0))
	if gold > 0 and DialogPartyAccess.add_gold(p, gold):
		Events.log_message("%d Gold erhalten" % gold, "loot")
	for it: Variant in rewards.get("items", []):
		var item_id := str(it.get("id", "")) if it is Dictionary else str(it)
		var n := int(it.get("count", 1)) if it is Dictionary else 1
		if DialogPartyAccess.add_item(p, item_id, n):
			Events.log_message("Erhalten: %s ×%d" % [DialogData.item_name(item_id), n], "loot")
	var xp := int(rewards.get("xp", 0))
	if xp > 0:
		DialogPartyAccess.give_xp(p, xp)
		Events.log_message("%d Erfahrung" % xp, "loot")
	var flags: Dictionary = rewards.get("flags", {})
	for f: String in flags:
		Game.set_flag(f, flags[f])


func _add_log(quest_id: String, text: String) -> void:
	if text.is_empty():
		return
	_log.append({"quest": quest_id, "text": text, "time": Game.playtime_seconds})


func _changed(quest_id: String) -> void:
	Events.quest_updated.emit(quest_id)
	journal_changed.emit()


# --- Journal ------------------------------------------------------------------------


## Quest-IDs in Startreihenfolge, optional gefiltert nach Zustand.
func quest_ids(state: String = "") -> Array[String]:
	var ids: Array[String] = []
	for id: String in _states:
		if state.is_empty() or get_state(id) == state:
			ids.append(id)
	ids.sort_custom(func(a: String, b: String) -> bool: return _states[a].order < _states[b].order)
	return ids


func active_quests() -> Array[String]:
	return quest_ids(ACTIVE)


func done_quests() -> Array[String]:
	return quest_ids(DONE)


## Journal-Daten für die UI: aktive zuerst (Hauptquest oben), dann erledigte/gescheiterte.
## Eintrag: {"id", "title", "description", "state", "main", "todo", "current", "history": [String]}
func journal_entries() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var ids := quest_ids()
	var rank := func(id: String) -> int:
		var r := 0 if get_state(id) == ACTIVE else 2
		if get_quest(id).get("main", false):
			r -= 1
		return r
	ids.sort_custom(
		func(a: String, b: String) -> bool:
			var ra: int = rank.call(a)
			var rb: int = rank.call(b)
			return ra < rb if ra != rb else _states[a].order < _states[b].order
	)
	for id in ids:
		var q := get_quest(id)
		var history: Array[String] = []
		for e in _log:
			if e.quest == id:
				history.append(str(e.text))
		(
			result
			. append(
				{
					"id": id,
					"title": get_title(id),
					"description": DialogData.localize(q.get("description", "")),
					"state": get_state(id),
					"main": bool(q.get("main", false)),
					"todo": todo(id),
					"current": history[-1] if not history.is_empty() else "",
					"history": history,
				}
			)
		)
	return result


## Chronologisches Protokoll aller Journal-Einträge (Kopie).
func journal_log() -> Array[Dictionary]:
	return _log.duplicate(true)


func reset() -> void:
	_states.clear()
	_log.clear()
	_order = 0
	journal_changed.emit()


# --- SaveSystem-Provider -------------------------------------------------------------


func save_data() -> Dictionary:
	return {"states": _states.duplicate(true), "log": _log.duplicate(true), "order": _order}


func load_data(data: Dictionary) -> void:
	_states = (data.get("states", {}) as Dictionary).duplicate(true)
	for id: String in _states:
		var s: Dictionary = _states[id]
		s["stage"] = int(s.get("stage", 0))
		s["order"] = int(s.get("order", 0))
	_log.clear()
	for e: Variant in data.get("log", []):
		if e is Dictionary:
			_log.append(e)
	_order = int(data.get("order", _states.size()))
	journal_changed.emit()
