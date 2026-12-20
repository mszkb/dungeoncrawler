class_name UiTypewriter
extends RichTextLabel
## Textbox mit Schreibmaschinen-Effekt (#23). Geschwindigkeit aus den Optionen
## (`UiSettings.get_value("text_speed")`, Zeichen/Sekunde, 0 = sofort).
## Klick / ui_accept zeigt den restlichen Text sofort.

signal typing_finished

## Zeichen pro Sekunde; < 0 = aus den Optionen übernehmen.
@export var chars_per_second: float = -1.0

var _progress := 0.0


func _init() -> void:
	bbcode_enabled = true
	scroll_active = false
	visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	add_to_group(&"ui_text_size")
	apply_text_size()


func apply_text_size() -> void:
	add_theme_font_size_override("normal_font_size", UiSettings.text_size())


func show_text(bbcode: String) -> void:
	text = bbcode
	_progress = 0.0
	visible_characters = 0
	if _speed() <= 0.0:
		skip()
	else:
		set_process(true)


func skip() -> void:
	visible_characters = -1
	set_process(false)
	typing_finished.emit()


func is_typing_done() -> bool:
	return visible_characters < 0 or visible_characters >= get_total_character_count()


func _speed() -> float:
	if chars_per_second >= 0.0:
		return chars_per_second
	return float(UiSettings.get_value("text_speed"))


func _process(delta: float) -> void:
	if is_typing_done():
		skip()
		return
	_progress += delta * _speed()
	visible_characters = int(_progress)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and not is_typing_done():
		skip()
		accept_event()
