class_name PlayerController
extends Node
## Übersetzt Eingaben in GridMover-Aktionen (Wizardry-Steuerung).
## WASD/Pfeile = laufen, Q/E = drehen, Space/F = interagieren.
## Halten einer Taste wiederholt die Aktion (repeat_delay / repeat_rate).
## UI-Buttons rufen einfach `perform(GridMover.Action.X)` bzw. `interact()` auf.

const ACTIONS := {
	&"move_forward": GridMover.Action.FORWARD,
	&"move_back": GridMover.Action.BACK,
	&"strafe_left": GridMover.Action.STRAFE_LEFT,
	&"strafe_right": GridMover.Action.STRAFE_RIGHT,
	&"turn_left": GridMover.Action.TURN_LEFT,
	&"turn_right": GridMover.Action.TURN_RIGHT,
}

@export var repeat_delay: float = 0.28
@export var repeat_rate: float = 0.16

var _held: StringName = &""
var _timer := 0.0


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	for action: StringName in ACTIONS:
		if event.is_action_pressed(action):
			_held = action
			_timer = repeat_delay
			perform(ACTIONS[action])
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed(&"interact"):
		interact()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _held == &"":
		return
	if not Input.is_action_pressed(_held):
		_held = &""
		return
	_timer -= delta
	if _timer <= 0.0:
		_timer = repeat_rate
		perform(ACTIONS[_held])


func can_act() -> bool:
	return Game.map != null and Game.mode == Game.Mode.EXPLORE and not Game.is_input_blocked()


func perform(action: int) -> bool:
	if not can_act():
		return false
	return Game.mover.perform(action)


func interact() -> void:
	if not can_act():
		return
	Events.interact_requested.emit(Game.mover.front_cell(), Game.mover.facing)
