class_name UiCompass
extends Control
## Kompass (#17): Blickrichtung groß in der Mitte, links/rechts die Nachbarn.
## Darunter Kartenname und Uhrzeit (#76). Folgt Events.player_moved/player_turned
## und Events.world_time_changed.

const NAMES_DE: Array[String] = ["N", "O", "S", "W"]

var facing := Dir.N
var map_name := ""
var time_text := ""


func _ready() -> void:
	add_to_group(&"ui_redraw")
	mouse_filter = Control.MOUSE_FILTER_PASS
	Events.player_turned.connect(_on_turned)
	Events.player_moved.connect(func(_p: Vector2i, f: int) -> void: _on_turned(f))
	Events.map_loaded.connect(
		func(m: DungeonMap) -> void:
			map_name = m.display_name if not m.display_name.is_empty() else m.id
			queue_redraw()
	)
	Events.world_time_changed.connect(_on_time)
	var world := get_node_or_null("/root/World")
	if world:
		time_text = str(world.call("clock_text"))
	if Game.map:
		map_name = Game.map.display_name if not Game.map.display_name.is_empty() else Game.map.id
		facing = Game.mover.facing


func _on_time(_minutes: int, _phase: String) -> void:
	var world := get_node_or_null("/root/World")
	time_text = str(world.call("clock_text")) if world else ""
	queue_redraw()


func _on_turned(f: int) -> void:
	facing = f
	tooltip_text = "Blickrichtung: %s" % ["Norden", "Osten", "Süden", "Westen"][facing]
	queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	draw_rect(Rect2(Vector2.ZERO, size), UiPalette.bg())
	draw_rect(Rect2(Vector2(0.5, 0.5), size - Vector2.ONE), UiPalette.border(), false, 1.0)
	var cx := size.x / 2.0
	var left := NAMES_DE[Dir.turn_left(facing)]
	var right := NAMES_DE[Dir.turn_right(facing)]
	draw_string(
		font,
		Vector2(cx - 5, 11),
		NAMES_DE[facing],
		HORIZONTAL_ALIGNMENT_CENTER,
		10,
		UiThemeBuilder.base_size(),
		UiPalette.accent()
	)
	draw_string(
		font,
		Vector2(4, 11),
		left,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		UiThemeBuilder.base_size(),
		UiPalette.GREY
	)
	draw_string(
		font,
		Vector2(size.x - 4 - 10, 11),
		right,
		HORIZONTAL_ALIGNMENT_RIGHT,
		10,
		UiThemeBuilder.base_size(),
		UiPalette.GREY
	)
	if size.y >= 18:
		draw_string(
			font,
			Vector2(2, 21),
			map_name,
			HORIZONTAL_ALIGNMENT_CENTER,
			size.x - 4,
			UiThemeBuilder.base_size(),
			UiPalette.text()
		)
	if size.y >= 30 and not time_text.is_empty():
		draw_string(
			font,
			Vector2(2, 33),
			time_text,
			HORIZONTAL_ALIGNMENT_CENTER,
			size.x - 4,
			UiThemeBuilder.base_size(),
			UiPalette.GREY
		)
