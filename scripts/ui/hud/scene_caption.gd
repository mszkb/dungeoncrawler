class_name UiSceneCaption
extends Control
## Beobachtung mittig in der Ego-Ansicht (Events.scene_text). Hält das Spiel nicht an und
## verschwindet nach der Lesezeit; Dialoge, Fenster und Kartenwechsel nehmen sie sofort weg.
## Liegt auch über der Kampf-UI, unterhalb von Rundenanzeige und Zielname.

const TOP := 34
const WIDTH := 330
const PAD := Vector2(10, 5)
const FADE := 0.6

var label: Label
var _time_left := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	label = Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(label)


func _ready() -> void:
	add_to_group(&"ui_text_size")
	apply_text_size()
	Events.scene_text.connect(show_text)
	Events.map_loaded.connect(func(_m: DungeonMap) -> void: clear())
	Events.game_mode_changed.connect(_on_mode_changed)


func apply_text_size() -> void:
	label.add_theme_font_size_override("font_size", UiSettings.text_size())


## Lesezeit in Sekunden, großzügig für langsames Lesen.
static func reading_time(text: String) -> float:
	return maxf(4.5, 2.5 + text.length() * 0.06)


func show_text(text: String) -> void:
	if text.is_empty():
		return
	label.text = text
	label.add_theme_color_override("font_color", UiPalette.text())
	_layout()
	_time_left = reading_time(text) + FADE
	modulate.a = 1.0
	visible = true


func clear() -> void:
	visible = false
	_time_left = 0.0


func _layout() -> void:
	var font := label.get_theme_font("font")
	var fs := label.get_theme_font_size("font_size")
	var full := font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 2.0
	# Zwei Zeilen etwa gleich lang statt einer vollen und eines einzelnen Worts
	var w := minf(full, WIDTH)
	if full > WIDTH:
		w = clampf(full / ceilf(full / WIDTH) * 1.12, WIDTH * 0.6, WIDTH)
	label.size = Vector2(w, 0)
	var h := font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_CENTER, w, fs).y
	label.size = Vector2(w, maxf(h, label.get_minimum_size().y))
	label.position = Vector2(roundf((size.x - w) / 2.0), TOP)
	queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	_time_left -= delta
	modulate.a = clampf(_time_left / FADE, 0.0, 1.0)
	if _time_left <= 0.0:
		clear()


func _on_mode_changed(_old: int, new_mode: int) -> void:
	if new_mode != Game.Mode.COMBAT:
		clear()


func _draw() -> void:
	var r := Rect2(label.position - PAD, label.size + PAD * 2.0)
	var back := Color.BLACK if UiPalette.high_contrast else Color(UiPalette.INK, 0.82)
	draw_rect(r, back)
