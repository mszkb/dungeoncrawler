class_name UiCompass
extends Control
## Kompass (#17): Blickrichtung groß in der Mitte, links/rechts die Nachbarn.
## Darunter Kartenname und Uhrzeit (#76), außen Icons für Tageszeit und Wetter. Leiste
## oben in der Ego-Ansicht (#84), halb durchsichtig. Folgt Events.player_moved/
## player_turned und Events.world_time_changed.

const ICON := 16
const PAD := 4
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


## Zweite Zeile: Ort und Uhrzeit.
func caption() -> String:
	return map_name if time_text.is_empty() else "%s · %s" % [map_name, time_text]


func _draw() -> void:
	var back := UiPalette.bg()
	back.a = 1.0 if UiPalette.high_contrast else 0.75
	draw_rect(Rect2(Vector2.ZERO, size), back)
	# Schmaler Steg links, rechts und unten; oben schließt der Spielrahmen an
	var edge := Color.WHITE if UiPalette.high_contrast else UiGameFrame.STONE_LIGHT
	draw_rect(Rect2(0, 0, 1, size.y), edge)
	draw_rect(Rect2(size.x - 1, 0, 1, size.y), edge)
	draw_rect(Rect2(0, size.y - 1, size.x, 1), edge)
	var icon_y := floorf((size.y - ICON) / 2.0) + 1
	if time_icon:
		draw_texture(time_icon, Vector2(PAD, icon_y))
	if weather_icon:
		draw_texture(weather_icon, Vector2(size.x - PAD - ICON, icon_y))
	var x := float(PAD + ICON + 2)
	var w := size.x - 2 * x
	var left := NAMES_DE[Dir.turn_left(facing)]
	var right := NAMES_DE[Dir.turn_right(facing)]
	_text(left, Vector2(x, 12), w, HORIZONTAL_ALIGNMENT_LEFT, UiPalette.MUTED)
	_text(NAMES_DE[facing], Vector2(x, 12), w, HORIZONTAL_ALIGNMENT_CENTER, UiPalette.accent())
	_text(right, Vector2(x, 12), w, HORIZONTAL_ALIGNMENT_RIGHT, UiPalette.MUTED)
	_text(caption(), Vector2(x, 24), w, HORIZONTAL_ALIGNMENT_CENTER, UiPalette.text())


func _text(text: String, pos: Vector2, w: float, align: HorizontalAlignment, col: Color) -> void:
	draw_string(get_theme_default_font(), pos, text, align, w, UiThemeBuilder.base_size(), col)
