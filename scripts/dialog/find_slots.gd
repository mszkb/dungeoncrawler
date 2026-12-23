class_name FindSlots
extends Control
## Die drei aufgelegten Funde einer Frage. Haben zwei Funde ein gemeinsames Merkmal,
## verbindet sie darunter eine Linie; beschriftet ist nur die Art des Merkmals
## (Zeit, Person …), nicht das Merkmal selbst – was es ist, muss man selbst sehen.

signal slot_pressed(index: int)

const CARD := Vector2(52, 40)
const GAP := 13.0
## Art des Merkmals (Teil vor dem Doppelpunkt) -> [Wort, Tintenfarbe]
const KINDS := {
	"time": ["Zeit", Color("7a3410")],
	"person": ["Person", Color("1d4670")],
	"place": ["Ort", Color("2b5526")],
	"number": ["Zahl", Color("4b3778")],
	"sign": ["Zeichen", Color("7a1c34")],
}

var ink := Color.BLACK
var contrast := false

var _plates: Array[FindPlate] = []
var _ids: Array[String] = []


func _init() -> void:
	custom_minimum_size = Vector2(CARD.x * 3 + GAP * 2, CARD.y + 18)
	for i in Research.MAX_LAID:
		var p := FindPlate.new()
		p.position = Vector2(i * (CARD.x + GAP), 0)
		p.size = CARD
		add_child(p)
		_plates.append(p)


func show_finds(ids: Array[String]) -> void:
	_ids = ids
	for i in _plates.size():
		_plates[i].visible = i < ids.size()
		if i < ids.size():
			_plates[i].find = Research.get_find(ids[i])
	# Platz für die untere Linie nur, wenn erster und dritter Fund verbunden sind
	var outer := ids.size() > 2 and not shared_kinds(ids[0], ids[2]).is_empty()
	custom_minimum_size.y = CARD.y + (34 if outer else 18)
	queue_redraw()


## Arten der gemeinsamen Merkmale zweier Funde, z. B. ["time", "sign"].
static func shared_kinds(a: String, b: String) -> Array[String]:
	var out: Array[String] = []
	for tag in Research.common_tags(a, b):
		var kind := tag.get_slice(":", 0)
		if not kind in out:
			out.append(kind)
	return out


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	for i in _ids.size():
		if Rect2(_plates[i].position, CARD).has_point(mb.position):
			accept_event()
			slot_pressed.emit(i)
			return


func _draw() -> void:
	for i in range(_ids.size(), _plates.size()):
		var r := Rect2(_plates[i].position, CARD)
		var corners: Array[Vector2] = [
			r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)
		]
		for side in 4:
			draw_dashed_line(corners[side], corners[(side + 1) % 4], Color(ink, 0.55), 1.0, 3.0)
	for pair: Array in [[0, 1], [1, 2], [0, 2]]:
		if pair[1] < _ids.size():
			_draw_link(pair[0], pair[1])


func _draw_link(a: int, b: int) -> void:
	var kinds := shared_kinds(_ids[a], _ids[b])
	if kinds.is_empty():
		return
	var wide := b - a > 1
	var y := CARD.y + (21.0 if wide else 6.0)
	var inset := 8.0 if wide else 20.0
	var xa: float = a * (CARD.x + GAP) + (inset if wide else CARD.x - inset)
	var xb: float = b * (CARD.x + GAP) + (CARD.x - inset if wide else inset)
	var words := PackedStringArray()
	for k in kinds.slice(0, 2):
		words.append(KINDS[k][0])
	var text := " · ".join(words)
	var col: Color = ink if contrast else KINDS[kinds[0]][1]
	var f := get_theme_font("font", "Label")
	var fs := get_theme_font_size("font_size", "Label")
	var tw := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var mid := (xa + xb) / 2.0
	draw_line(Vector2(xa, CARD.y), Vector2(xa, y), col, 1.0)
	draw_line(Vector2(xb, CARD.y), Vector2(xb, y), col, 1.0)
	draw_line(Vector2(xa, y), Vector2(xb, y), col, 1.0)
	var at := Vector2(roundf(mid - tw / 2.0), y + 10.0)
	draw_string(f, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
