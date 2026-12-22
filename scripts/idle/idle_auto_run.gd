class_name IdleAutoRun
extends Node
## Sichtbare Auto-Erkundung (#59): Die Party läuft über `Game.mover` (sofortige
## Tile-Schritte, KEINE Tweens) getaktet durch bereits betretene Bereiche,
## kämpft automatisch (`Combat.simulate` bzw. `IdleCombatMock`) und kehrt zum
## Startfeld zurück. Abbruch bei Eingabe, Gefahr, Niederlage oder niedrigen HP.
##
## Lebt als Kind des Autoloads "Idle" (keine Nodes in fremden Szenen).
## Testbar ohne Zeit: `advance()` führt genau eine Aktion aus.

signal run_started(source_id: String)
signal run_step(pos: Vector2i, facing: int)
## summary: {"source", "completed", "reason", "steps", "fights", "victories",
##           "gains": {res: float}, "loot": [], "reward": {res: float}}
signal run_finished(summary: Dictionary)

## Meldungen fürs Log je Grund-Code.
const REASON_TEXTS := {
	"completed": "Auto-Erkundung abgeschlossen.",
	"input": "Auto-Erkundung abgebrochen.",
	"danger": "Auto-Erkundung unterbrochen: Gefahr!",
	"defeat": "Auto-Erkundung: Niederlage – die Party zieht sich zurück.",
	"fled": "Auto-Erkundung: Die Party ist geflohen.",
	"retreat": "Auto-Erkundung: Rückzug wegen niedriger Lebenspunkte.",
	"blocked": "Auto-Erkundung: Weg versperrt.",
	"no_map": "Hier ist keine Auto-Erkundung möglich.",
	"no_source": "Hier ist keine Auto-Erkundung möglich.",
	"wrong_map": "Hier ist keine Auto-Erkundung möglich.",
	"locked": "Dieses Gebiet ist noch nicht für die Auto-Erkundung freigeschaltet.",
	"busy": "Auto-Erkundung gerade nicht möglich.",
	"active": "Auto-Erkundung läuft bereits.",
	"no_route": "Kein erkundeter Rundweg vorhanden.",
}

## Sekunden zwischen zwei Aktionen (Drehen oder Schritt).
var step_interval: float = 0.35
## Rückzug, wenn der HP-Anteil der Party darunter fällt.
var retreat_hp_ratio: float = 0.3
var max_steps: int = 2000
## func(encounter: Dictionary, party: Object) -> Dictionary. Leer = automatisch.
var combat_simulate: Callable = Callable()
## Party-Objekt für Kampf/HP (Standard: Autoload "Party", falls vorhanden).
var party: Object = null
var engine: IdleEngine

var _active: bool = false
var _source_id: String = ""
var _source: Dictionary = {}
var _route: Array[Vector2i] = []
var _queue: Array[int] = []
var _timer: float = 0.0
var _prev_mode: int = Game.Mode.EXPLORE
var _rng := RandomNumberGenerator.new()
var _summary: Dictionary = {}


func _ready() -> void:
	Events.encounter_triggered.connect(func(_e: Dictionary) -> void: stop("danger"))
	Events.combat_started.connect(func(_e: Dictionary) -> void: stop("danger"))
	Events.map_change_requested.connect(
		func(_id: String, _p: Vector2i, _f: int) -> void: stop("map_change")
	)


func configure(cfg: Dictionary) -> void:
	# Nie schneller als die Party von Hand laufen kann (#82).
	step_interval = maxf(float(cfg.get("step_interval", step_interval)), MoveRules.step_interval())
	retreat_hp_ratio = float(cfg.get("retreat_hp_ratio", retreat_hp_ratio))
	max_steps = int(cfg.get("max_steps", max_steps))


func is_active() -> bool:
	return _active


func current_source() -> String:
	return _source_id


## Verbleibende Zellen des Rundgangs (für UI/Debug).
func remaining_route() -> Array[Vector2i]:
	return _route.duplicate()


## Prüft, ob auf der aktuellen Karte ein Auto-Run möglich ist. "" = ja, sonst Grund.
func check_start(source_id: String = "") -> String:
	if _active:
		return "active"
	if Game.map == null:
		return "no_map"
	var sid := source_id if not source_id.is_empty() else engine.source_for_map(Game.map.id)
	if sid.is_empty() or not engine.source_defs.has(sid):
		return "no_source"
	if str(engine.source_defs[sid].get("map", "")) != Game.map.id:
		return "wrong_map"
	if not engine.is_source_unlocked(sid):
		return "locked"
	if Game.mode != Game.Mode.EXPLORE:
		return "busy"
	if IdleExplorer.plan_route(Game.map, Game.mover.pos).is_empty():
		return "no_route"
	return ""


## Startet einen Run auf der aktuellen Karte. true bei Erfolg.
func start(source_id: String = "") -> bool:
	var why := check_start(source_id)
	if not why.is_empty():
		Events.log_message(_reason_text(why), "warning")
		return false
	_source_id = source_id if not source_id.is_empty() else engine.source_for_map(Game.map.id)
	_source = engine.source_defs[_source_id]
	_route = IdleExplorer.plan_route(Game.map, Game.mover.pos)
	_queue.clear()
	_timer = step_interval
	# Fester Seed pro Run -> reproduzierbar (Karte + Anzahl bisheriger Runs).
	_rng.seed = hash("%s:%d" % [_source_id, int(engine.mastery.get(_source_id, 0))])
	_summary = {
		"source": _source_id,
		"completed": false,
		"reason": "",
		"steps": 0,
		"fights": 0,
		"victories": 0,
		"gains": {},
		"loot": [],
		"reward": {},
	}
	_prev_mode = Game.mode
	_active = true
	Game.mode = Game.Mode.IDLE
	Events.log_message("Auto-Erkundung: %s" % _source.get("name", _source_id), "system")
	run_started.emit(_source_id)
	return true


## Bricht den Run ab (reason z. B. "input", "danger", "defeat", "retreat", "blocked").
func stop(reason: String = "stopped") -> void:
	if not _active:
		return
	_finish(false, reason)


func _process(delta: float) -> void:
	if not _active or get_tree().paused:
		return
	_timer -= delta
	# Höchstens eine Aktion pro Frame, kein Aufholen nach Rucklern (#82).
	if _timer <= 0.0:
		_timer = step_interval
		advance()


## Jede Taste / jeder Mausklick bricht die Auto-Erkundung ab.
func _input(event: InputEvent) -> void:
	if not _active:
		return
	var pressed: bool = (
		(event is InputEventKey and event.pressed and not event.is_echo())
		or (event is InputEventMouseButton and event.pressed)
		or (event is InputEventJoypadButton and event.pressed)
	)
	if pressed:
		stop("input")
		get_viewport().set_input_as_handled()


## Führt genau eine Aktion aus (Drehen oder Schritt). Gibt false zurück, wenn der Run endet.
func advance() -> bool:
	if not _active:
		return false
	if _queue.is_empty():
		if _route.is_empty():
			_finish(true, "completed")
			return false
		_queue = IdleExplorer.actions_to_neighbor(Game.mover.facing, Game.mover.pos, _route[0])
		if _queue.is_empty():
			stop("blocked")
			return false
	var action: int = _queue.pop_front()
	if not Game.mover.perform(action):
		stop("blocked")
		return false
	if action == GridMover.Action.FORWARD:
		_route.pop_front()
		_summary["steps"] = int(_summary["steps"]) + 1
		run_step.emit(Game.mover.pos, Game.mover.facing)
		if not _after_step():
			return false
		if int(_summary["steps"]) >= max_steps:
			stop("max_steps")
			return false
	return true


## Kampf-Check nach jedem Schritt. false = Run beendet.
func _after_step() -> bool:
	var encounter := _encounter_here()
	if encounter.is_empty():
		return true
	var result := _simulate(encounter)
	_summary["fights"] = int(_summary["fights"]) + 1
	var outcome := str(result.get("result", "defeat"))
	if outcome != "victory":
		stop("defeat" if outcome == "defeat" else "fled")
		return false
	_summary["victories"] = int(_summary["victories"]) + 1
	var gains := {}
	if int(result.get("xp", 0)) > 0:
		gains["xp"] = float(result["xp"])
	if int(result.get("gold", 0)) > 0:
		gains["gold"] = float(result["gold"])
	engine.add_resources(gains)
	_merge(_summary["gains"], gains)
	(_summary["loot"] as Array).append_array(result.get("loot", []))
	if IdleCombatMock.party_hp_ratio(_party()) < retreat_hp_ratio:
		stop("retreat")
		return false
	return true


## Begegnung auf dem aktuellen Feld: monster_spawn-Entity oder Zufallswurf.
func _encounter_here() -> Dictionary:
	for e in Game.map.get_entities_at(Game.mover.pos):
		if e.get("type", "") == "monster_spawn":
			var props: Dictionary = e.get("props", {})
			return {
				"group": str(props.get("group", "")),
				"source": "idle",
				"entity_id": str(e.get("id", "")),
			}
	var chance := float(_source.get("encounter_chance", 0.0))
	if chance > 0.0 and _rng.randf() < chance:
		return {"group": str(_source.get("encounter_group", "")), "source": "idle"}
	return {}


func _simulate(encounter: Dictionary) -> Dictionary:
	if combat_simulate.is_valid():
		return combat_simulate.call(encounter, _party())
	if Combat.has_method("simulate"):
		return Combat.call("simulate", encounter, _party())
	return IdleCombatMock.simulate(encounter, _party())


func _party() -> Object:
	if party != null:
		return party
	return get_node_or_null(^"/root/Party")


func _finish(completed: bool, reason: String) -> void:
	_active = false
	_queue.clear()
	_route.clear()
	_summary["completed"] = completed
	_summary["reason"] = reason
	if completed:
		var reward := engine.complete_run(_source_id)
		_summary["reward"] = reward
		_merge(_summary["gains"], reward)
	if Game.mode == Game.Mode.IDLE:
		Game.mode = _prev_mode
	Events.log_message(_reason_text(reason), "system")
	var summary := _summary.duplicate(true)
	_source_id = ""
	run_finished.emit(summary)


static func _merge(into: Dictionary, add: Dictionary) -> void:
	for r in add:
		into[r] = float(into.get(r, 0.0)) + float(add[r])


static func _reason_text(reason: String) -> String:
	return REASON_TEXTS.get(reason, "Auto-Erkundung beendet (%s)." % reason)
