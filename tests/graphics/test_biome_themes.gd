extends GutTest
## Biome nutzen echte Assets (keine Platzhalter) und verweisen auf vorhandenes Audio.

const BIOMES := ["forest", "cellar", "vault", "tower", "town", "pass", "moor", "bridge"]
## Im Turm spielt keine Musik (docs/story.md)
const SILENT := ["tower"]
## Kantenlänge der gemalten Flächen (#80); wall und floor im Wald sind noch 64 px
const TILE := 128
const OLD_TILES := ["forest/wall.png", "forest/floor.png"]


func test_biomes_load_with_textures() -> void:
	for id: String in BIOMES:
		var t := BiomeTheme.load_biome(id)
		assert_not_null(t, id)
		assert_eq(t.id, id)
		for tex: Texture2D in [t.wall, t.floor_tex, t.door, t.door_open, t.grate, t.pit]:
			assert_not_null(tex, "%s: Textur fehlt" % id)
			if tex:
				var old := OLD_TILES.any(tex.resource_path.ends_with)
				var edge := 64 if old else TILE
				assert_eq(tex.get_size(), Vector2(edge, edge), "%s %s" % [id, tex.resource_path])
				assert_false(tex.resource_path.contains("placeholder"), tex.resource_path)
		assert_false(t.wall_variants.is_empty(), "%s: Wandvariante" % id)


func test_ceiling_only_with_has_ceiling() -> void:
	for id: String in BIOMES:
		var t := BiomeTheme.load_biome(id)
		if t.has_ceiling:
			assert_not_null(t.ceiling, id)
			assert_not_null(t.stairs_up, id)


func test_biome_audio_paths_exist() -> void:
	for id: String in BIOMES:
		var t := BiomeTheme.load_biome(id)
		for path: String in [t.music, t.ambient_sound, t.step_sfx]:
			if path == "" and path == t.music and id in SILENT:
				continue
			assert_ne(path, "", id)
			assert_true(ResourceLoader.exists(path), "%s: %s" % [id, path])


func test_door_open_has_transparent_center() -> void:
	for id: String in BIOMES:
		var img := BiomeTheme.load_biome(id).door_open.get_image()
		img.decompress()
		assert_eq(img.get_pixel(TILE / 2, TILE * 5 / 8).a, 0.0, "%s: Mitte offen" % id)
