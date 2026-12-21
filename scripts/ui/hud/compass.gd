class_name UiCompass
extends Control
## Kompass (#17): Blickrichtung groß in der Mitte, links/rechts die Nachbarn.
## Darunter Kartenname und Uhrzeit (#76). Folgt Events.player_moved/player_turned
## und Events.world_time_changed.

const NAMES_DE: Array[String] = ["N", "O", "S", "W"]

var facing := Dir.N
var map_name := ""
var time_text := ""
## Icons für Tageszeit und Wetter (#76/#77), 16×16
var time_icon: Texture2D
var weather_icon: Texture2D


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
	Events.weather_changed.connect(func(_o: String, _n: String) -> void: _on_time(0, ""))
	var world := get_node_or_null("/root/World")
	if world:
		time_text = str(world.call("clock_text"))
	if Game.map:
		map_name = Game.map.display_name if not Game.map.display_name.is_empty() else Game.map.id
		facing = Game.mover.facing


func _on_time(_minutes: int, _phase: String) -> void:
	var world := get_node_or_null("/root/World")
	time_text = str(world.call("clock_text")).replace("Tag ", "T") if world else ""
	time_icon = null
	weather_icon = null
	if world:
		var tp := "res://assets/gfx/icons/ui/time_%s.png" % world.call("phase")
		time_icon = load(tp) as Texture2D if ResourceLoader.exists(tp) else null
		var wp := str(world.call("weather_data").get("icon", ""))
		var in_sky := Game.map != null and BiomeTheme.load_biome(Game.map.biome).day_night
		if in_sky and ResourceLoader.exists(wp):
			weather_icon = load(wp) as Texture2D
		var wname := str(world.call("weather_data").get("name", ""))
		tooltip_text = "%s – %s" % [world.call("clock_text"), wname if in_sky else "drinnen"]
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
		if time_icon:
			draw_texture(time_icon, Vector2(2, size.y - 18))
		if weather_icon:
			draw_texture(weather_icon, Vector2(size.x - 18, size.y - 18))
		draw_string(
			font,
			Vector2(18, 33),
			time_text,
			HORIZONTAL_ALIGNMENT_CENTER,
			size.x - 36,
			UiThemeBuilder.base_size(),
			UiPalette.GREY
		)
