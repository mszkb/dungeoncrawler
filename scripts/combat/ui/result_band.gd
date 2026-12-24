class_name ResultBand
extends RefCounted
## Dunkle Leiste für das Kampfergebnis, damit die Schrift nicht auf den Gegnern steht.

const COLOR := Color(0.0, 0.0, 0.0, 0.75)
const TOP := 60.0


static func style(label: Label, view: Rect2, line_height: float) -> void:
	label.size = Vector2(view.size.x, line_height + 2)
	label.position = view.position + Vector2(0, TOP)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var band := StyleBoxFlat.new()
	band.bg_color = COLOR
	label.add_theme_stylebox_override("normal", band)
	label.hide()
