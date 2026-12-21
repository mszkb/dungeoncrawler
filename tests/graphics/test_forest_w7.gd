extends GutTest
## Wald im W7-Stil: freistehende Sprites mit hartem Alpha, Anker unten mittig,
## Böden/Panorama nahtlos (Vertrag mit dem Renderer, docs/assets.md).

const DIR := "res://assets/gfx/biomes/forest/w7/"
const TREES := 8
const GROUNDS := 4
const DECO := ["bush", "fern", "mushrooms", "log", "rock", "grass"]


func _img(name: String) -> Image:
	var tex := load(DIR + name + ".png") as Texture2D
	assert_not_null(tex, name)
	var img := tex.get_image()
	img.decompress()
	return img


func _check_sprite(name: String, w: int, h: int) -> void:
	var img := _img(name)
	assert_eq(img.get_size(), Vector2i(w, h), "%s Größe" % name)
	var partial := 0
	var bottom := false
	var left := w
	var right := -1
	for y in h:
		for x in w:
			var a := img.get_pixel(x, y).a8
			if a != 0 and a != 255:
				partial += 1
			if a == 255:
				left = mini(left, x)
				right = maxi(right, x)
				if y == h - 1:
					bottom = true
	assert_eq(partial, 0, "%s: kein halbtransparenter Rand" % name)
	assert_true(bottom, "%s: Anker unten (unterste Zeile belegt)" % name)
	var center := (left + right) / 2.0
	assert_almost_eq(center, w / 2.0, w * 0.2, "%s: ungefähr mittig" % name)
	for x in [0, w - 1]:
		for y in [0]:
			assert_eq(img.get_pixel(x, y).a8, 0, "%s: Ecke oben transparent" % name)


func test_trees_have_hard_alpha_and_bottom_anchor() -> void:
	for i in range(1, TREES + 1):
		_check_sprite("tree_%d" % i, 128, 192)


func test_deco_has_hard_alpha_and_bottom_anchor() -> void:
	for d: String in DECO:
		_check_sprite("deco_" + d, 64, 64)


func _seam(img: Image, horizontal: bool) -> float:
	var n := img.get_height() if horizontal else img.get_width()
	var sum := 0.0
	for i in n:
		var a := img.get_pixel(0, i) if horizontal else img.get_pixel(i, 0)
		var b := (
			img.get_pixel(img.get_width() - 1, i)
			if horizontal
			else img.get_pixel(i, img.get_height() - 1)
		)
		sum += absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)
	return sum / n


func test_grounds_are_opaque_and_seamless() -> void:
	for i in range(1, GROUNDS + 1):
		var img := _img("ground_%d" % i)
		assert_eq(img.get_size(), Vector2i(128, 128))
		assert_false(img.detect_alpha() != Image.ALPHA_NONE, "ground_%d deckend" % i)
		assert_lt(_seam(img, true), 0.05, "ground_%d Naht links/rechts" % i)
		assert_lt(_seam(img, false), 0.05, "ground_%d Naht oben/unten" % i)


func test_backdrop_wraps_horizontally() -> void:
	var img := _img("backdrop")
	assert_eq(img.get_size(), Vector2i(800, 80))
	assert_lt(_seam(img, true), 0.05, "Panorama Naht links/rechts")
