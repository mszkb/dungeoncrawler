extends GutTest
## UI-Skin (#80): Alle Felder von data/ui/skin.tres sind belegt, die Texturen passen zum
## 9-Slice-Rand, Kanten und Fläche sind gleichmäßig (kacheln ohne Muster).

const FIELDS := [
	"panel",
	"window",
	"title_bar",
	"view_frame",
	"dialog_box",
	"combat_panel",
	"combat_panel_active",
	"slot_frame",
	"portrait_frame",
	"button_normal",
	"button_hover",
	"button_pressed",
	"button_disabled",
	"line_edit",
]
const OPEN := ["view_frame", "portrait_frame"]  # Mitte frei


func _skin() -> UiSkin:
	return load("res://data/ui/skin.tres") as UiSkin


func _img(field: String) -> Image:
	var img := (_skin().get(field) as Texture2D).get_image()
	img.decompress()
	return img


func _margin(field: String) -> int:
	return int(_skin().style_for(field).texture_margin_left)


## Gleich, wobei die Farbe unter transparenten Pixeln egal ist (Import füllt sie auf).
func _same(a: Color, b: Color) -> bool:
	return a == b or (a.a8 == 0 and b.a8 == 0)


func test_all_fields_have_textures() -> void:
	for f: String in FIELDS:
		var tex := _skin().get(f) as Texture2D
		assert_not_null(tex, f)
		assert_gt(tex.get_width(), 2 * _margin(f), "%s: Platz für die Mitte" % f)
		assert_gt(tex.get_height(), 2 * _margin(f), "%s: Platz für die Mitte" % f)


func test_edges_and_fill_are_uniform() -> void:
	for f: String in FIELDS:
		var img := _img(f)
		var m := _margin(f)
		var w := img.get_width()
		var h := img.get_height()
		var bad := 0
		for y in h:
			for x in range(m, w - m):
				if not _same(img.get_pixel(x, y), img.get_pixel(m, y)):
					bad += 1
		for x in w:
			for y in range(m, h - m):
				if not _same(img.get_pixel(x, y), img.get_pixel(x, m)):
					bad += 1
		assert_eq(bad, 0, "%s: Kanten und Fläche gleichmäßig" % f)


func test_only_frames_are_open() -> void:
	for f: String in FIELDS:
		var img := _img(f)
		var a := img.get_pixel(img.get_width() / 2, img.get_height() / 2).a8
		assert_eq(a, 0 if f in OPEN else 255, f)


func test_button_states_differ() -> void:
	var seen := {}
	for f: String in ["button_normal", "button_hover", "button_pressed", "button_disabled"]:
		seen[_img(f).get_data()] = f
	assert_eq(seen.size(), 4, "vier unterscheidbare Zustände")
