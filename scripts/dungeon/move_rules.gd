class_name MoveRules
extends RefCounted
## Bewegungstempo aus data/world/movement.json (#82). Alle Werte in Sekunden.

const DATA_PATH := "res://data/world/movement.json"
const DEFAULTS := {"step_interval_ms": 250, "turn_repeat_ms": 160, "repeat_delay_ms": 280}

static var _data: Dictionary = {}


## Mindestabstand zwischen zwei Feldwechseln der Party.
static func step_interval() -> float:
	return _seconds("step_interval_ms")


## Wiederholung beim Halten einer Drehtaste.
static func turn_repeat() -> float:
	return _seconds("turn_repeat_ms")


## Pause zwischen dem ersten Tastendruck und der Wiederholung beim Halten.
static func repeat_delay() -> float:
	return _seconds("repeat_delay_ms")


## Wechselt diese GridMover-Aktion das Feld (im Unterschied zum Drehen)?
static func is_step(action: int) -> bool:
	return action != GridMover.Action.TURN_LEFT and action != GridMover.Action.TURN_RIGHT


static func _seconds(key: String) -> float:
	if _data.is_empty():
		_data = DEFAULTS.duplicate()
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
		if parsed is Dictionary:
			_data.merge(parsed, true)
		else:
			push_warning("MoveRules: %s fehlt oder ist ungültig" % DATA_PATH)
	return maxf(0.0, float(_data[key]) / 1000.0)
