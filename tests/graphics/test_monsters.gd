extends GutTest
## Monster-Sprites (#80): verschieden groß wie im Kampf, quadratisch, Füße am unteren Rand,
## und jedes Sprite aus data/monsters existiert.

const DIR := "res://assets/gfx/monsters/"


func _img(id: String) -> Image:
	var img := (load(DIR + id + ".png") as Texture2D).get_image()
	img.decompress()
	return img


func test_sizes_follow_body_size() -> void:
	var order := ["cellar/rat", "forest/wolf", "forest/bandit", "vault/lich", "forest/ogre"]
	var last := 0
	for id: String in order:
		var height := _img(id).get_height()
		assert_gt(height, last, "%s größer als das Monster davor" % id)
		last = height


func test_sprites_square_with_feet_on_ground() -> void:
	for biome in DirAccess.get_directories_at(DIR):
		for file in DirAccess.get_files_at(DIR + biome):
			if not file.ends_with(".png"):
				continue
			var img := _img("%s/%s" % [biome, file.get_basename()])
			assert_eq(img.get_width(), img.get_height(), file)
			var used := img.get_used_rect()
			assert_lte(img.get_height() - used.end.y, 1, "%s steht auf dem Boden" % file)


func test_monster_data_sprites_exist() -> void:
	var files := DirAccess.get_files_at("res://data/monsters")
	assert_gt(files.size(), 20)
	for file in files:
		if file.get_extension() != "json":
			continue
		var data: Dictionary = JSON.parse_string(
			FileAccess.get_file_as_string("res://data/monsters/" + file)
		)
		assert_true(ResourceLoader.exists(str(data.get("sprite", ""))), file)


## Kampfposen (docs/assets.md): Ruhebild so groß wie das Grundbild, Angriffsbild mindestens so groß.
func test_poses_match_base_sprite() -> void:
	var count := 0
	for biome in DirAccess.get_directories_at(DIR):
		for file in DirAccess.get_files_at(DIR + biome):
			if not file.ends_with("_idle.png"):
				continue
			count += 1
			var id := "%s/%s" % [biome, file.trim_suffix("_idle.png")]
			var base := _img(id)
			assert_eq(_img(id + "_idle").get_size(), base.get_size(), id)
			assert_true(ResourceLoader.exists(DIR + id + "_attack.png"), "%s: Angriff" % id)
			assert_gte(_img(id + "_attack").get_width(), base.get_width(), "%s: Angriff" % id)
	assert_gte(count, 24)
