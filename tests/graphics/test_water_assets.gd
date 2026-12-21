extends GutTest
## Wasser (#81): Maße, Alpha, Nähte und Audio der Assets nach docs/adr/0003-water.md.

const DIR := "res://assets/gfx/water/"
const CLUTTER := "res://assets/gfx/biomes/forest/clutter/"


func _img(path: String) -> Image:
	var img := (load(path) as Texture2D).get_image()
	img.decompress()
	return img


func _alphas(img: Image) -> Dictionary:
	var found := {}
	for y in img.get_height():
		for x in img.get_width():
			found[img.get_pixel(x, y).a8] = true
	return found


## Mittlerer Farbunterschied der gegenüberliegenden Ränder (0 = nahtlos).
func _seam(img: Image, horizontal: bool) -> float:
	var n := img.get_height() if horizontal else img.get_width()
	var far := (img.get_width() if horizontal else img.get_height()) - 1
	var sum := 0.0
	for i in n:
		var a := img.get_pixel(0, i) if horizontal else img.get_pixel(i, 0)
		var b := img.get_pixel(far, i) if horizontal else img.get_pixel(i, far)
		sum += absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) + absf(a.a - b.a)
	return sum / n


func test_water_is_opaque_and_seamless() -> void:
	for name: String in ["water_1", "water_2", "shallow"]:
		var img := _img(DIR + name + ".png")
		assert_eq(img.get_size(), Vector2i(128, 128), name)
		assert_eq(_alphas(img).keys(), [255], "%s deckend" % name)
		assert_lt(_seam(img, true), 0.05, "%s Naht x" % name)
		assert_lt(_seam(img, false), 0.05, "%s Naht y" % name)


func test_shore_strip() -> void:
	var img := _img(DIR + "shore_n.png")
	assert_eq(img.get_size(), Vector2i(128, 32))
	for a: int in _alphas(img):
		assert_true(a in [0, 255], "Alpha hart")
	assert_lt(_seam(img, true), 0.15, "links/rechts nahtlos")
	for x in 128:
		assert_eq(img.get_pixel(x, 12).a8, 255, "Ufer durchgehend (x=%d)" % x)
	var corner := _img(DIR + "shore_corner.png")
	assert_eq(corner.get_size(), Vector2i(32, 32))
	assert_eq(corner.get_pixel(31, 31).a8, 0, "Ecke läuft zum Land hin aus")


func test_shore_clutter_and_boat() -> void:
	for m: String in ["reeds", "water_stones"]:
		for i in range(1, 4):
			var img := _img(CLUTTER + "%s_%d.png" % [m, i])
			assert_eq(img.get_size(), Vector2i(64, 64), m)
			assert_eq(img.get_used_rect().end.y, 64, "%s_%d: Anker unten" % [m, i])
	assert_eq(_img("res://assets/gfx/icons/items/boat.png").get_size(), Vector2i(24, 24))


func test_water_audio() -> void:
	var lake := load("res://assets/sfx/ambient/water_lake.ogg") as AudioStreamOggVorbis
	assert_true(lake.loop, "See-Loop")
	assert_between(lake.get_length(), 20.0, 30.0)
	for i in [1, 2]:
		var s := load("res://assets/sfx/splash_%d.ogg" % i) as AudioStreamOggVorbis
		assert_false(s.loop)
		assert_between(s.get_length(), 0.2, 2.0, "splash_%d" % i)
