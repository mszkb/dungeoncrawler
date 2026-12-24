extends GutTest
## Alle Projektgrafiken nutzen nur Resurrect-64-Farben und harte Alpha (0/255). Monster,
## NPC-Figuren, Deko, Innenräume, Porträts und Icons
## haben eigene, dunkle Paletten (docs/style-study-monsters.md).

const MANIFEST := "res://assets/manifest.json"
const PALETTE := "res://assets/palettes/resurrect-64.hex"
const MONSTER_PALETTE := "res://assets/palettes/monster-dark.hex"
const DECO_PALETTE := "res://assets/palettes/deco-dark.hex"
const UI_PALETTE := "res://assets/palettes/ui-dark.hex"
const VFX_PALETTE := "res://assets/palettes/vfx-dark.hex"
const PAPER_PALETTE := "res://assets/palettes/paper.hex"
const BOOKS_PALETTE := "res://assets/palettes/books-dark.hex"
const BOOK_PAGE := "res://assets/gfx/ui/book_page.png"
const INTERIOR_PALETTE := "res://assets/palettes/interior-dark.hex"
const TOWER_PALETTE := "res://assets/palettes/tower-dark.hex"
const TOWN_PALETTE := "res://assets/palettes/town-dark.hex"
const WILDS_PALETTE := "res://assets/palettes/wilds-dark.hex"
## Der erste passende Pfad gilt; Boden-Clutter bleibt bei Resurrect 64.
const DARK := {
	"res://assets/gfx/biomes/cellar/clutter/": PALETTE,
	"res://assets/gfx/biomes/vault/clutter/": PALETTE,
	"res://assets/gfx/biomes/cellar/": INTERIOR_PALETTE,
	"res://assets/gfx/biomes/vault/": INTERIOR_PALETTE,
	"res://assets/gfx/biomes/tower/": TOWER_PALETTE,
	"res://assets/gfx/biomes/town/": TOWN_PALETTE,
	"res://assets/gfx/deco/town/": TOWN_PALETTE,
	"res://assets/gfx/deco/bridge/": TOWN_PALETTE,
	"res://assets/gfx/biomes/bridge/": TOWN_PALETTE,
	"res://assets/gfx/biomes/pass/": WILDS_PALETTE,
	"res://assets/gfx/biomes/moor/": WILDS_PALETTE,
	"res://assets/gfx/deco/pass/": WILDS_PALETTE,
	"res://assets/gfx/biomes/ground/": WILDS_PALETTE,
	"res://assets/gfx/deco/vault/niche.png": INTERIOR_PALETTE,
	"res://assets/gfx/deco/forest/tower": TOWER_PALETTE,
	"res://assets/gfx/deco/vault/pin_table.png": TOWER_PALETTE,
	"res://assets/gfx/deco/vault/slit_window.png": TOWER_PALETTE,
	"res://assets/gfx/deco/vault/wall_marks.png": TOWER_PALETTE,
	"res://assets/gfx/monsters/": MONSTER_PALETTE,
	"res://assets/gfx/portraits/": UI_PALETTE,
	"res://assets/gfx/icons/": UI_PALETTE,
	"res://assets/gfx/ui/book_niche.png": BOOKS_PALETTE,
	"res://assets/gfx/vfx/": VFX_PALETTE,
	"res://assets/gfx/npc/": DECO_PALETTE,
	"res://assets/gfx/deco/": DECO_PALETTE,
}
## Waldboden (Resurrect 64) mit gemaltem Bauteil (interior-dark)
const MIXED := [
	"res://assets/gfx/biomes/forest/door.png",
	"res://assets/gfx/biomes/forest/door_open.png",
	"res://assets/gfx/biomes/forest/grate.png",
	"res://assets/gfx/biomes/forest/pit.png",
	"res://assets/gfx/biomes/forest/stairs_down.png",
]
## Figur stammt aus dem Monster-Bogen (Velmor)
const MONSTER_FIGURES := ["res://assets/gfx/npc/velmor.png"]

var _colors := {}
var _dark := {}  # Palettenpfad -> Farben


func before_all() -> void:
	_colors = _read(PALETTE)
	for path: String in [
		MONSTER_PALETTE,
		DECO_PALETTE,
		INTERIOR_PALETTE,
		UI_PALETTE,
		VFX_PALETTE,
		TOWER_PALETTE,
		TOWN_PALETTE,
		WILDS_PALETTE,
		BOOKS_PALETTE
	]:
		_dark[path] = _read(path)


func _read(path: String) -> Dictionary:
	var colors := {}
	for line in FileAccess.get_file_as_string(path).split("\n", false):
		if line.strip_edges().length() == 6:
			colors[line.strip_edges().to_lower()] = true
	return colors


func _palette_for(path: String) -> Dictionary:
	if path in MONSTER_FIGURES:
		return _dark[MONSTER_PALETTE]
	if path == BOOK_PAGE:
		return _read(PAPER_PALETTE)
	if path in MIXED:
		return _colors.merged(_dark[INTERIOR_PALETTE])
	for dir: String in DARK:
		if path.begins_with(dir):
			return _dark.get(DARK[dir], _colors)
	return _colors


func test_dark_palettes_reach_black() -> void:
	for path: String in _dark:
		assert_between(_dark[path].size(), 64, 128, path)
		var darkest := 1.0
		for hex: String in _dark[path]:
			darkest = minf(darkest, Color(hex).get_luminance())
		assert_lt(darkest, 0.03, "%s: echte Schatten statt Violett" % path)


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
		var problem := _check(img, _palette_for(path))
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
