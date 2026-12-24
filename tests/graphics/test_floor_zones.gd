extends GutTest
## Untergründe je Feld (FloorZones, Karten-Meta `ground`) und Fernsicht je Himmelsrichtung.

const MAPS := [
	"town_1",
	"pass_1",
	"moor_1",
	"bridge_1",
	"forest_1",
	"cellar_1",
	"cellar_2",
	"vault_1",
	"crypt_1",
	"tower_1",
]


func test_maps_use_existing_grounds_inside_the_map() -> void:
	for id: String in MAPS:
		var map := MapLoader.load_map(id)
		var theme := BiomeTheme.load_biome(map.biome)
		assert_true(theme.uses_floor_blend(), id)
		var rects: Array = map.meta.get("ground", [])
		assert_gt(rects.size(), 0, id)
		for r: Array in rects:
			assert_between(int(r[0]), 0, mini(4, theme.floor_variants.size() - 1), id)
			var area := Rect2i(int(r[1]), int(r[2]), int(r[3]), int(r[4]))
			assert_true(Rect2i(0, 0, map.width, map.height).encloses(area), "%s %s" % [id, area])


func test_image_marks_later_rects_on_top() -> void:
	var map := MapLoader.load_map("town_1")
	map.meta = {"ground": [[2, 1, 1, 3, 3], [0, 2, 2, 1, 1]]}
	var img := FloorZones.image(map, 4)
	assert_eq(roundi(img.get_pixel(1, 1).r * 255.0), 2)
	assert_eq(roundi(img.get_pixel(2, 2).r * 255.0), 0)
	map.meta = {}
	assert_null(FloorZones.image(map, 4))


func test_only_the_east_of_town_shows_the_tower() -> void:
	var img := (load("res://assets/gfx/biomes/town/skyline.png") as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	var quarter := img.get_width() / 4
	for dir in 4:
		# Der Dom ist als Einziges schmal, hoch und dunkler als die fernen Berge
		var dark := 0
		for x in range(dir * quarter, (dir + 1) * quarter):
			var c := img.get_pixel(x, 55)
			if c.a > 0.5 and c.r < 0.65:
				dark += 1
		if dir == Dir.E:
			assert_gt(dark, 10, "Dom im Osten")
		else:
			assert_eq(dark, 0, "kein Turm in Richtung %d" % dir)
