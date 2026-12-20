class_name DebugOverlay
extends CanvasLayer
## Debug-Overlay (F3): Position, Blickrichtung, Karte, FPS + 2D-Draufsicht.

var _label: Label
var _map_view: MapDebugView


func _ready() -> void:
	layer = 100
	# Standard aus; F3 (debug_toggle) schaltet ein. Im Release-Build nie sichtbar.
	visible = false
	_label = Label.new()
	_label.position = Vector2(2, 2)
	_label.add_theme_font_size_override("font_size", 8)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 2)
	add_child(_label)
	_map_view = MapDebugView.new()
	_map_view.cell_px = 4
	_map_view.position = Vector2(2, 40)
	add_child(_map_view)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_toggle") and OS.is_debug_build():
		visible = not visible
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if not visible:
		return
	var m := Game.map
	_label.text = (
		"%s  pos %s  %s  %d fps"
		% [
			m.id if m else "-",
			Game.mover.pos,
			Dir.name_of(Game.mover.facing),
			Engine.get_frames_per_second(),
		]
	)
