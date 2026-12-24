class_name UiShortcutButton
extends UiButton
## Gegenstand zum Anklicken statt Textknopf (Karte, Lager, Buch, Haus im Feld unten rechts).
## Ohne Kasten: Unter dem Mauszeiger wird er heller und bekommt einen goldenen Umriss,
## gedrückt rutscht er einen Pixel tiefer. Fehlt das Bild, steht der Name da.

const OFFSETS: Array[Vector2] = [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]
const REST_TINT := Color(0.88, 0.88, 0.88)
const DISABLED_TINT := Color(0.42, 0.4, 0.45)

## Umriss auch ohne Mauszeiger (0–1), z. B. für neue Einträge im Buch
var glow := 0.0:
	set(value):
		glow = value
		queue_redraw()

var _picture: Texture2D
var _outline: Texture2D


func _init(picture_path := "", fallback := "") -> void:
	focus_mode = Control.FOCUS_NONE
	for style: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(style, StyleBoxEmpty.new())
	if ResourceLoader.exists(picture_path):
		_picture = load(picture_path)
		_outline = _silhouette(_picture)
	else:
		text = fallback


## Weiße Fläche in der Form des Bildes, wird beim Zeichnen eingefärbt.
static func _silhouette(texture: Texture2D) -> Texture2D:
	var img := texture.get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			img.set_pixel(x, y, Color(1, 1, 1, img.get_pixel(x, y).a))
	return ImageTexture.create_from_image(img)


func _draw() -> void:
	if _picture == null:
		return
	var at := ((size - _picture.get_size()) / 2.0).floor()
	if button_pressed or get_draw_mode() == DRAW_HOVER_PRESSED or get_draw_mode() == DRAW_PRESSED:
		at.y += 1
	var hot := is_hovered() and not disabled
	var strength := 1.0 if hot else glow
	if strength > 0.0:
		for o in OFFSETS:
			draw_texture(_outline, at + o, Color(UiPalette.accent(), strength))
	var tint := Color.WHITE if hot else REST_TINT
	draw_texture(_picture, at, DISABLED_TINT if disabled else tint)
