class_name CombatEnemy
extends Control
## Ein Gegner auf der Kampf-Bühne: Schatten, Sprite, Klickfläche. Weil sich die Gegner
## überlappen, zählt beim Klick der sichtbare Körper. Der Lebensbalken liegt in einer
## eigenen Ebene über allen Gegnern und verschwindet mit ihm.

const SHADOW := Color(0.0, 0.0, 0.0, 0.5)
const OPAQUE := 0.3

static var _images: Dictionary = {}

var spot: CombatStage.Spot
var sprite: TextureRect
var bar: ColorRect
var _image: Image


func _init(tex: Texture2D, p_spot: CombatStage.Spot, bar_bg: ColorRect, fill: ColorRect) -> void:
	spot = p_spot
	bar = fill
	_image = image_of(tex)
	position = spot.rect.position
	size = spot.rect.size
	mouse_filter = Control.MOUSE_FILTER_STOP
	sprite = TextureRect.new()
	sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sprite.texture = tex
	sprite.size = size
	sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sprite)
	visibility_changed.connect(func() -> void: bar_bg.visible = visible)
	tree_exiting.connect(bar_bg.queue_free)


static func texture_of(e: CombatUnit) -> Texture2D:
	return load(str(e.data.get("sprite", CombatData.PLACEHOLDER_SPRITE))) as Texture2D


## Aufstellung aller Gegner: [Einheit, Platz], von hinten nach vorn.
static func line_up(enemies: Array, view: Vector2, bottom: float) -> Array:
	var units: Array = [[], []]
	var sizes: Array = [[], []]
	var bodies: Array = [[], []]
	for e: CombatUnit in enemies:
		var r := mini(e.row, 1)
		var tex := texture_of(e)
		units[r].append(e)
		sizes[r].append(tex.get_size())
		bodies[r].append(body_of(tex))
	var rows := CombatStage.layout(sizes, bodies, view, bottom)
	var placed: Array = []
	for r in 2:
		for i in units[r].size():
			placed.append([units[r][i], rows[r][i]])
	placed.sort_custom(func(a: Array, b: Array) -> bool: return a[1].depth < b[1].depth)
	return placed


## Bilddaten je Textur, einmal gelesen (im Web kostet das Lesen Zeit).
static func image_of(tex: Texture2D) -> Image:
	var key := tex.resource_path
	if key.is_empty() or not _images.has(key):
		var img := tex.get_image()
		if img != null and img.is_compressed():
			img.decompress()
		if key.is_empty():
			return img
		_images[key] = img
	return _images[key]


## Sichtbarer Bereich im Bild; ohne Bilddaten das ganze Bild.
static func body_of(tex: Texture2D) -> Rect2:
	var img := image_of(tex)
	var used := Rect2(img.get_used_rect()) if img != null else Rect2()
	return used if used.has_area() else Rect2(Vector2.ZERO, tex.get_size())


## Punkt über dem Kopf, in Koordinaten der Gegner-Ebene (Zielmarker).
func head() -> Vector2:
	return Vector2(spot.body.get_center().x, spot.body.position.y)


## Mitte des Oberkörpers (Schadenszahlen).
func chest() -> Vector2:
	return spot.body.position + spot.body.size * Vector2(0.5, 0.33)


## Liegt hier (lokal) ein sichtbarer Pixel des Grundbilds?
func hits_body(point: Vector2) -> bool:
	if not Rect2(Vector2.ZERO, size).has_point(point):
		return false
	if _image == null:
		return true
	var px := Vector2i(point / size * Vector2(_image.get_size()))
	return _image.get_pixelv(px.min(_image.get_size() - Vector2i.ONE)).a >= OPAQUE


## Neben dem Körper gilt der Klick noch, wenn dort kein anderer Gegner zu sehen ist.
func _has_point(point: Vector2) -> bool:
	if hits_body(point):
		return true
	if not Rect2(spot.body.position - position, spot.body.size).has_point(point):
		return false
	for other in get_parent().get_children():
		if other != self and other is CombatEnemy and (other as CombatEnemy).visible:
			if (other as CombatEnemy).hits_body(point + position - (other as Control).position):
				return false
	return true


## Flacher Schatten unter den Füßen, in ganzen Pixelzeilen.
func _draw() -> void:
	var w := spot.body.size.x * 0.92
	var h := clampf(roundf(w / 11.0), 4.0, 14.0)
	var mid := spot.body.get_center().x - position.x
	var foot := spot.body.end.y - position.y
	for i in int(h):
		var t := (i + 0.5) / h * 2.0 - 1.0
		var half := floorf(w / 2.0 * sqrt(1.0 - t * t))
		draw_rect(Rect2(floorf(mid) - half, foot - floorf(h * 0.6) + i, half * 2.0, 1), SHADOW)
