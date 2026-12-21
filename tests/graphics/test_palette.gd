extends GutTest
## Alle Projektgrafiken nutzen nur Resurrect-64-Farben und harte Alpha (0/255). Die Monster
## haben eine eigene, dunkle Palette (docs/style-study-monsters.md).

const MANIFEST := "res://assets/manifest.json"
const PALETTE := "res://assets/palettes/resurrect-64.hex"
const DARK_PALETTE := "res://assets/palettes/monster-dark.hex"
const DARK_DIR := "res://assets/gfx/monsters/"

var _colors := {}
var _dark := {}


func before_all() -> void:
	_colors = _read(PALETTE)
	_dark = _read(DARK_PALETTE)


func _read(path: String) -> Dictionary:
	var colors := {}
	for line in FileAccess.get_file_as_string(path).split("\n", false):
		if line.strip_edges().length() == 6:
			colors[line.strip_edges().to_lower()] = true
	return colors


func test_dark_palette_reaches_black() -> void:
	assert_between(_dark.size(), 64, 128)
	var darkest := 1.0
	for hex: String in _dark:
		darkest = minf(darkest, Color(hex).get_luminance())
	assert_lt(darkest, 0.03, "echte Schatten statt Violett")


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
		var problem := _check(img, _dark if path.begins_with(DARK_DIR) else _colors)
		if problem != "":
			bad.append("%s: %s" % [path, problem])
	assert_eq(bad, [] as Array[String])


func _check(img: Image, colors: Dictionary) -> String:
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			var a := c.a8
			if a != 0 and a != 255:
				return "Alpha %d bei %d,%d" % [a, x, y]
			if a == 255 and not colors.has(c.to_html(false).to_lower()):
				return "Farbe %s bei %d,%d" % [c.to_html(false), x, y]
	return ""
