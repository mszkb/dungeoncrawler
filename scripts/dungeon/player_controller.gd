class_name PlayerController
extends Node
## Übersetzt Eingaben in GridMover-Aktionen (Wizardry-Steuerung).
## WASD/Pfeile = laufen, Q/E = drehen, Space/F = interagieren.
## Halten einer Taste wiederholt die Aktion. Feldwechsel sind höchstens alle
## `step_interval` Sekunden möglich (#82, Werte: data/world/movement.json); Eingaben
## davor verfallen, es gibt keine Warteschlange. Drehen ist nicht begrenzt.
## UI-Buttons rufen einfach `perform(GridMover.Action.X)` bzw. `interact()` auf.

const ACTIONS := {
	&"move_forward": GridMover.Action.FORWARD,
	&"move_back": GridMover.Action.BACK,
	&"strafe_left": GridMover.Action.STRAFE_LEFT,
	&"strafe_right": GridMover.Action.STRAFE_RIGHT,
	&"turn_left": GridMover.Action.TURN_LEFT,
	&"turn_right": GridMover.Action.TURN_RIGHT,
}

var step_interval: float = MoveRules.step_interval()
var turn_repeat: float = MoveRules.turn_repeat()
var repeat_delay: float = MoveRules.repeat_delay()

var _held: StringName = &""
var _timer := 0.0
## Restzeit bis zum nächsten erlaubten Feldwechsel.
var _cooldown := 0.0


func _unhandled_input(event: InputEvent) -> void:
	# Gesperrt (z. B. Forscherbuch offen): Tasten gehören dem Fenster davor
	if event.is_echo() or Game.is_input_blocked():
		return
	for action: StringName in ACTIONS:
		if event.is_action_pressed(action):
			_held = action
			# Während der Sperre gedrückt und gehalten: Schritt, sobald sie abläuft.
			var waiting := MoveRules.is_step(ACTIONS[action]) and _cooldown > 0.0
			_timer = _cooldown if waiting else repeat_delay
			perform(ACTIONS[action])
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed(&"interact"):
		interact()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	if _held == &"":
		return
	if not Input.is_action_pressed(_held):
		_held = &""
		return
	_timer -= delta
	if _timer <= 0.0:
		_timer = step_interval if MoveRules.is_step(ACTIONS[_held]) else turn_repeat
		perform(ACTIONS[_held])


func can_act() -> bool:
	return Game.map != null and Game.mode == Game.Mode.EXPLORE and not Game.is_input_blocked()


func perform(action: int) -> bool:
	if not can_act():
		return false
	if not MoveRules.is_step(action):
		return Game.mover.perform(action)
	if _cooldown > 0.0:
		return false
	var ok := Game.mover.perform(action)
	if ok:
		_cooldown = step_interval
	return ok


func interact() -> void:
	if not can_act():
		return
	Events.interact_requested.emit(Game.mover.front_cell(), Game.mover.facing)
