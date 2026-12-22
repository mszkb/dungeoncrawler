extends GutTest
## Porträts (#80): je Klasse vier Motive (eins je Volk) und die NPCs, 64×64, deckend,
## Palette ui-dark (test_palette),
## überwiegend dunkel, keine Dubletten; alle in data/ genannten Porträts existieren.

const DIR := "res://assets/gfx/portraits/"
const CLASSES := ["warrior", "rogue", "cleric", "mage"]
const PER_CLASS := 4
const NPCS := [
	"innkeeper",
	"merchant",
	"guard",
	"mayor",
	"velmor",
	"ghost",
	"chronicler",
	"hermit",
	"priest",
	"prisoner",
	"signpost",
	"ferryman",
]


func _ids() -> Array[String]:
	var ids: Array[String] = []
	for c: String in CLASSES:
		for i in range(1, PER_CLASS + 1):
			ids.append("%s_%d" % [c, i])
	for n: String in NPCS:
		ids.append("npc_" + n)
	return ids


func _img(id: String) -> Image:
	var tex := load(DIR + id + ".png") as Texture2D
	assert_not_null(tex, id)
	var img := tex.get_image()
	img.decompress()
	return img


func test_portraits_are_opaque_pixel_art() -> void:
	for id in _ids():
		var img := _img(id)
		assert_eq(img.get_size(), Vector2i(64, 64), id)
		var colors := {}
		var see_through := 0
		var dark := 0
		for y in img.get_height():
			for x in img.get_width():
				var c := img.get_pixel(x, y)
				colors[c.to_rgba32()] = true
				dark += int(c.get_luminance() < 0.2)
				if c.a8 != 255:
					see_through += 1
		assert_eq(see_through, 0, "%s: deckend" % id)
		assert_gt(colors.size(), 12, "%s: gemalt" % id)
		assert_gt(dark, 64 * 64 / 2, "%s: düster" % id)


func test_portraits_are_distinct() -> void:
	var seen := {}
	for id in _ids():
		var key := _img(id).get_data().hex_encode().md5_text()
		assert_false(seen.has(key), "%s gleicht %s" % [id, seen.get(key, "")])
		seen[key] = id


func test_portraits_named_in_data_exist() -> void:
	var found := {}
	_collect("res://data", found)
	assert_gt(found.size(), 10, "Porträt-Verweise in data/ gefunden")
	for value: String in found:
		var path := value if value.begins_with("res://") else DIR + value + ".png"
		assert_true(ResourceLoader.exists(path), "%s (%s)" % [value, found[value]])


func _collect(dir: String, found: Dictionary) -> void:
	for sub in DirAccess.get_directories_at(dir):
		_collect(dir.path_join(sub), found)
	for file in DirAccess.get_files_at(dir):
		if file.get_extension() == "json":
			var path := dir.path_join(file)
			_walk(JSON.parse_string(FileAccess.get_file_as_string(path)), path, found)


func _walk(node: Variant, path: String, found: Dictionary) -> void:
	if node is Dictionary:
		for key: Variant in node:
			if str(key) == "portrait" and node[key] is String and node[key] != "":
				found[node[key]] = path
			else:
				_walk(node[key], path, found)
	elif node is Array:
		for item: Variant in node:
			_walk(item, path, found)
