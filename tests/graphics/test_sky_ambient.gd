extends GutTest
## Himmel (#76) und zufällige Umgebungsgeräusche (#75, Testsatz): Baumlinie und Wolken mit
## hartem Alpha und horizontal nahtlos, Geräusche ladbar und kurz (docs/assets.md).

const TREELINE := "res://assets/gfx/biomes/forest/w7/backdrop_treeline.png"
const CLOUDS := "res://assets/gfx/sky/clouds.png"
const AMBIENT := [
	"forest_owl",
	"forest_wolf",
	"forest_branch",
	"cellar_drips",
	"cellar_chains",
	"cellar_scratch",
	"vault_scream",
	"vault_stone",
	"vault_whispers",
]


func _img(path: String) -> Image:
	var tex := load(path) as Texture2D
	assert_not_null(tex, path)
	var img := tex.get_image()
	img.decompress()
	return img


func _partial_alpha(img: Image) -> int:
	var n := 0
	for y in img.get_height():
		for x in img.get_width():
			var a := img.get_pixel(x, y).a8
			if a != 0 and a != 255:
				n += 1
	return n


func _edge_alpha_mismatch(img: Image) -> float:
	var diff := 0
	for y in img.get_height():
		if img.get_pixel(0, y).a8 != img.get_pixel(img.get_width() - 1, y).a8:
			diff += 1
	return float(diff) / img.get_height()


func test_treeline_has_transparent_sky_and_wraps() -> void:
	var img := _img(TREELINE)
	assert_eq(img.get_size(), Vector2i(800, 80))
	assert_eq(_partial_alpha(img), 0, "Baumlinie: Alpha hart")
	for x in range(0, 800, 40):
		assert_eq(img.get_pixel(x, 0).a8, 0, "Himmel oben frei (x=%d)" % x)
		assert_eq(img.get_pixel(x, 79).a8, 255, "Bäume reichen bis unten (x=%d)" % x)
	assert_lt(_edge_alpha_mismatch(img), 0.15, "Baumlinie links/rechts nahtlos")


func test_clouds_are_hard_alpha_and_free_at_seam() -> void:
	var img := _img(CLOUDS)
	assert_eq(img.get_size(), Vector2i(800, 60))
	assert_eq(_partial_alpha(img), 0, "Wolken: Alpha hart")
	for y in 60:
		assert_eq(img.get_pixel(0, y).a8, 0, "Naht links frei")
		assert_eq(img.get_pixel(799, y).a8, 0, "Naht rechts frei")


func test_random_ambient_sounds_load() -> void:
	for a: String in AMBIENT:
		var stream := load("res://assets/sfx/random/%s.ogg" % a) as AudioStream
		assert_not_null(stream, a)
		if stream:
			assert_between(stream.get_length(), 1.5, 8.0, "%s: kurzes Einzelgeräusch" % a)
