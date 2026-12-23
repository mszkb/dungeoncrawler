class_name CombatWinCheat
extends Label
## Playtest-Schalter „Kampf gewinnen“ (Taste G oder Klick). Nur mit aktiven Cheats
## (`DebugTools.cheats_enabled()`: Web `?debug=1`, `--debug`, Debug-Build), sonst unsichtbar
## und ohne Wirkung.

signal pressed

const KEY := KEY_G


## Legt den Schalter eine Zeile unter `above`, mit gleicher Breite und Kontur.
static func attach(above: Label, on_pressed: Callable) -> CombatWinCheat:
	var cheat := CombatWinCheat.new()
	cheat.name = "WinCheat"
	cheat.position = above.position + Vector2(0, above.size.y)
	cheat.size = above.size
	cheat.pressed.connect(on_pressed)
	above.get_parent().add_child(cheat)
	CombatUiWidgets.outline([cheat], CombatUI.C_DARK)
	return cheat


func _ready() -> void:
	text = "[G] Kampf gewinnen"
	horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	mouse_filter = Control.MOUSE_FILTER_STOP
	refresh()


func refresh() -> void:
	visible = DebugTools.cheats_enabled()


func _gui_input(event: InputEvent) -> void:
	if CombatUI._is_click(event):
		accept_event()
		_trigger()


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventKey:
		return
	var key := event as InputEventKey
	if key.pressed and not key.echo and key.physical_keycode == KEY:
		get_viewport().set_input_as_handled()
		_trigger()


func _trigger() -> void:
	if DebugTools.cheats_enabled():
		pressed.emit()
