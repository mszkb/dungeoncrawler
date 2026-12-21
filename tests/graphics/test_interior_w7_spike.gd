extends GutTest
## Keller/Gewölbe im W7-Stil (Spike): Wand deckend und nahtlos, Bogen und Wandleuchte
## mit hartem Alpha, Anker unten mittig (docs/assets.md).

const BIOMES := {"cellar": "torch", "vault": "runelight"}


func _img(path: String) -> Image:
	var tex := load(path) as Texture2D
	assert_not_null(tex, path)
	var img := tex.get_image()
	img.decompress()
	return img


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


func _check_sprite(path: String, w: int, h: int) -> void:
	var img := _img(path)
	assert_eq(img.get_size(), Vector2i(w, h), "%s Größe" % path)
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
	assert_eq(partial, 0, "%s: kein halbtransparenter Rand" % path)
	assert_true(bottom, "%s: Anker unten" % path)
	assert_almost_eq((left + right) / 2.0, w / 2.0, w * 0.2, "%s: ungefähr mittig" % path)


func test_walls_are_opaque_and_seamless() -> void:
	for b: String in BIOMES:
		var img := _img("res://assets/gfx/biomes/%s/w7/wall.png" % b)
		assert_eq(img.get_size(), Vector2i(128, 128))
		assert_false(img.detect_alpha() != Image.ALPHA_NONE, "%s Wand deckend" % b)
		assert_lt(_seam(img, true), 0.05, "%s Naht links/rechts" % b)
		assert_lt(_seam(img, false), 0.05, "%s Naht oben/unten" % b)


func test_arches_and_lights_have_hard_alpha() -> void:
	for b: String in BIOMES:
		var dir := "res://assets/gfx/biomes/%s/w7/" % b
		_check_sprite(dir + "arch.png", 128, 192)
		_check_sprite(dir + BIOMES[b] + ".png", 64, 64)


func test_arch_opening_is_transparent() -> void:
	for b: String in BIOMES:
		var img := _img("res://assets/gfx/biomes/%s/w7/arch.png" % b)
		assert_eq(img.get_pixel(64, 150).a8, 0, "%s: Durchgang unter dem Bogen frei" % b)
