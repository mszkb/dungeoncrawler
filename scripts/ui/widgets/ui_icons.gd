class_name UiIcons
extends RefCounted
## Kleine Pixel-Icons (7×7) aus Textmustern, bis Grafik & Audio echte Icons liefert.
## "#" = Vordergrund, "." = transparent.

const PATTERNS := {
	"up": ["...#...", "..###..", ".#####.", "#######", "..###..", "..###..", "..###.."],
	"down": ["..###..", "..###..", "..###..", "#######", ".#####.", "..###..", "...#..."],
	"left": ["...#...", "..##...", ".######", "#######", ".######", "..##...", "...#..."],
	"right": ["...#...", "...##..", "######.", "#######", "######.", "...##..", "...#..."],
	"turn_left": [".#.....", "##.....", "######.", ".#...#.", ".....#.", ".....#.", "...###."],
	"turn_right": [".....#.", ".....##", ".######", ".#...#.", ".#.....", ".#.....", ".###..."],
	"grabber": ["####", "####", "####", "####", "####", "####", "####", "####"],
	"check_on": ["#######", "#.....#", "#.###.#", "#.###.#", "#.###.#", "#.....#", "#######"],
	"check_off": ["#######", "#.....#", "#.....#", "#.....#", "#.....#", "#.....#", "#######"],
}

static var _cache: Dictionary = {}


static func get_icon(icon_name: String, color := Color("c7dcd0")) -> Texture2D:
	var key := "%s_%s" % [icon_name, color.to_html()]
	if _cache.has(key):
		return _cache[key]
	var rows: Array = PATTERNS.get(icon_name, [])
	if rows.is_empty():
		return null
	var img := Image.create(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			if row[x] == "#":
				img.set_pixel(x, y, color)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex
