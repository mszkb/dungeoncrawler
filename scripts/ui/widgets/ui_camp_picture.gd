class_name UiCampPicture
extends Control
## Bild im Rast-Fenster (Paket D): die aktuelle Ego-Ansicht mit einem Lagerfeuer
## davor. Das Feuer flackert in groben Schritten (8 Hz) wie die Fackeln.

const FIRE := preload("res://assets/gfx/deco/forest/campfire.png")
const GLOW := Color("f79617")
const RINGS := 7

var _step := 0
var _time := 0.0


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	if int(_time * 8.0) != _step:
		_step = int(_time * 8.0)
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), UiPalette.INK)
	var view := DungeonView.find_in(get_tree())
	var tex: Texture2D = view.get_viewport_texture() if view else null
	if tex:
		# Unterer Teil der Ansicht im Maßstab 1:1, damit das Feuer auf dem Boden steht
		var src := Rect2(Vector2(tex.get_size()) - size, size)
		src.position.x = floorf((tex.get_width() - size.x) / 2.0)
		draw_texture_rect_region(tex, Rect2(Vector2.ZERO, size), src, Color(0.8, 0.75, 0.75))
	var flick := fposmod(sin(_step * 12.9898) * 43758.5453, 1.0)
	var fire_size := Vector2(FIRE.get_size())
	var center := Vector2(floorf(size.x / 2.0), size.y - 34.0)
	for i in RINGS:
		var r := 22.0 + i * 17.0 + roundf(flick * 6.0)
		draw_circle(center, r, Color(GLOW, 0.055))
	if not _shows_fire():
		return
	var origin := Vector2(center.x - fire_size.x / 2.0, size.y - fire_size.y - 2.0)
	var tone := 0.9 + flick * 0.2
	draw_texture(FIRE, origin.floor(), Color(tone, tone, tone))


## Kein zweites Feuer malen, wenn die Ansicht schon eins zeigt, und keins im Gasthaus.
func _shows_fire() -> bool:
	if Game.map == null:
		return true
	var zone := LevelRules.safe_zone_at(Game.map, Game.mover.pos)
	if str(zone.get("props", {}).get("kind", "")) == "inn":
		return false
	var ahead := Game.mover.pos + Dir.vec(Game.mover.facing)
	return not Game.map.get_entities_at(ahead).any(
		func(e: Dictionary) -> bool: return e.get("type") == "campfire"
	)
