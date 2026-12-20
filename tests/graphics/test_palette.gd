extends GutTest
## Alle Projektgrafiken nutzen nur Resurrect-64-Farben und harte Alpha (0/255).

const MANIFEST := "res://assets/manifest.json"
const PALETTE := "res://assets/palettes/resurrect-64.hex"

var _colors := {}


func before_all() -> void:
	var f := FileAccess.open(PALETTE, FileAccess.READ)
	while not f.eof_reached():
		var line := f.get_line().strip_edges()
		if line.length() == 6:
			_colors[line.to_lower()] = true


func test_palette_has_64_colors() -> void:
	assert_eq(_colors.size(), 64)


func test_graphics_use_palette_and_hard_alpha() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	var bad: Array[String] = []
	for path: String in data["gfx"]:
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		if img == null:
			bad.append("%s nicht ladbar" % path)
			continue
		img.convert(Image.FORMAT_RGBA8)
		var problem := _check(img)
		if problem != "":
			bad.append("%s: %s" % [path, problem])
	assert_eq(bad, [] as Array[String])


func _check(img: Image) -> String:
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			var a := c.a8
			if a != 0 and a != 255:
				return "Alpha %d bei %d,%d" % [a, x, y]
			if a == 255 and not _colors.has(c.to_html(false).to_lower()):
				return "Farbe %s bei %d,%d" % [c.to_html(false), x, y]
	return ""
