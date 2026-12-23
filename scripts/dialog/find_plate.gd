class_name FindPlate
extends Control
## Abbildung eines Fundes im Forscherbuch: das vorhandene Deko-Bild (oder Portrait) auf
## einen dunklen Grund eingeklebt. Braucht keine eigenen Grafiken pro Fund.

const BACK := Color("2a211d")
const FRAME := Color("5a4330")
const PAD := 3.0

static var _used: Dictionary = {}  # Texturpfad -> Rect2 der sichtbaren Pixel

var find: Dictionary = {}:
	set(value):
		find = value
		_tex = texture_of(value)
		queue_redraw()

var _tex: Texture2D  # festhalten: der Zeichenbefehl allein hält die Textur nicht


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE


static func texture_of(f: Dictionary) -> Texture2D:
	var path := str(f.get("image", ""))
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


static func _used_rect(tex: Texture2D) -> Rect2:
	var key := tex.resource_path
	if not _used.has(key):
		var img := tex.get_image()
		_used[key] = Rect2(Vector2.ZERO, tex.get_size())
		if img != null:
			if img.is_compressed():
				img.decompress()
			var r := img.get_used_rect()
			if r.has_area():
				_used[key] = Rect2(r)
	return _used[key]


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), FRAME)
	draw_rect(Rect2(Vector2.ONE, size - Vector2(2, 2)), BACK)
	var tex := _tex
	if tex == null:
		return
	var src := _used_rect(tex)
	var room := size - Vector2(PAD, PAD) * 2.0
	var factor := minf(room.x / src.size.x, room.y / src.size.y)
	var dst := (src.size * factor).floor()
	draw_texture_rect_region(tex, Rect2(((size - dst) / 2.0).floor(), dst), src)
