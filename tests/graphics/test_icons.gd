extends GutTest
## Icons (#80): Items, Zauber und Schulen 24×24, Status und UI 16×16; harter Alpha, genug
## Fläche, und jedes in data/ genannte Icon existiert.

const DIR := "res://assets/gfx/icons/"
const SIZES := {"items": 24, "spells": 24, "schools": 24, "status": 16, "ui": 16}


func test_icon_sizes_and_coverage() -> void:
	for folder: String in SIZES:
		var size: int = SIZES[folder]
		var count := 0
		for file in DirAccess.get_files_at(DIR + folder):
			if not file.ends_with(".png"):
				continue
			count += 1
			var img := (load(DIR.path_join(folder).path_join(file)) as Texture2D).get_image()
			img.decompress()
			assert_eq(img.get_size(), Vector2i(size, size), "%s/%s" % [folder, file])
			var solid := 0
			for y in img.get_height():
				for x in img.get_width():
					solid += int(img.get_pixel(x, y).a8 == 255)
			assert_gt(solid, size * size / 10, "%s/%s: genug Fläche" % [folder, file])
		assert_gt(count, 5, folder)


func test_icons_named_in_data_exist() -> void:
	var found := {}
	_collect("res://data", found)
	assert_gt(found.size(), 60, "Icon-Verweise in data/ gefunden")
	for path: String in found:
		assert_true(ResourceLoader.exists(path), "%s (%s)" % [path, found[path]])


func _collect(dir: String, found: Dictionary) -> void:
	for sub in DirAccess.get_directories_at(dir):
		_collect(dir.path_join(sub), found)
	var pattern := RegEx.create_from_string('res://assets/gfx/icons/[^"]+\\.png')
	for file in DirAccess.get_files_at(dir):
		if file.get_extension() == "json":
			var path := dir.path_join(file)
			for hit in pattern.search_all(FileAccess.get_file_as_string(path)):
				found[hit.get_string()] = path
