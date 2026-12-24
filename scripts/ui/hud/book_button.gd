class_name UiBookButton
extends UiButton
## Ein Band im Bücherregal unten rechts (UiBookShelf). Klickfläche ist der Umriss des Buchs,
## nicht sein Rechteck. Unter dem Mauszeiger wird der Band heller und bekommt eine goldene
## Kante; `glow` zeigt sie auch ohne Mauszeiger (neue Einträge im Forscherbuch).

const HOT := Color(1.35, 1.3, 1.2)

var glow := 0.0:
	set(value):
		glow = value
		queue_redraw()

var _art: Texture2D
var _outline: PackedVector2Array  # im Knopf
var _uv: PackedVector2Array


## `outline` in Pixeln des Regalbilds.
func setup(art: Texture2D, outline: PackedVector2Array) -> void:
	_art = art
	focus_mode = Control.FOCUS_NONE
	for style: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(style, StyleBoxEmpty.new())
	var box := Rect2(outline[0], Vector2.ZERO)
	for p in outline:
		box = box.expand(p)
	position = box.position
	size = box.size
	for p in outline:
		_outline.append(p - box.position)
		_uv.append(p / art.get_size())


func _has_point(point: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(point, _outline)


func _draw() -> void:
	var hot := is_hovered() and not disabled
	if hot:
		draw_polygon(_outline, [HOT if not button_pressed else Color.WHITE], _uv, _art)
	var strength := 1.0 if hot else glow
	if strength > 0.0:
		var line := _outline.duplicate()
		line.append(line[0])
		draw_polyline(line, Color(UiPalette.accent(), strength), 1.0)
