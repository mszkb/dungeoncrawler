class_name UiCompass
extends Control
## Kompass (#17): Blickrichtung groß in der Mitte, links/rechts die Nachbarn.
## Darunter Kartenname und Uhrzeit (#76), außen Icons für Tageszeit und Wetter. Sitzt
## im Balken über der Ego-Ansicht (`UiTopBar`, #84). Folgt Events.player_moved/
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
	var fs := caption_size(w)
	draw_string(
		get_theme_default_font(),
		Vector2(x, 24),
		caption(),
		HORIZONTAL_ALIGNMENT_CENTER,
		w,
		fs,
		UiPalette.text()
	)


## Schriftgröße der zweiten Zeile: lange Ortsnamen etwas kleiner, damit sie ganz dastehen.
func caption_size(w: float) -> int:
	var font := get_theme_default_font()
	var fs := UiThemeBuilder.base_size()
	while fs > 9 and font.get_string_size(caption(), 0, -1, fs).x > w:
		fs -= 1
	return fs


func _text(text: String, pos: Vector2, w: float, align: HorizontalAlignment, col: Color) -> void:
	draw_string(get_theme_default_font(), pos, text, align, w, UiThemeBuilder.base_size(), col)
