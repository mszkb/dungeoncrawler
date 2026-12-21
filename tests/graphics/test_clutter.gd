extends GutTest
## Boden-Clutter: je Motiv 3 Varianten, 64×64, harter Alpha, Anker unten mittig,
## Varianten unterscheiden sich (kein Stempel-Effekt).

const CLUTTER := {
	"forest": ["stones", "mushrooms", "leaves", "twigs", "tufts", "roots", "moss"],
	"cellar": ["rubble", "bones", "shards", "puddles", "straw", "containers"],
	"vault": ["bonepiles", "urns", "dust", "candles", "crystals"],
}


func _img(path: String) -> Image:
	var tex := load(path) as Texture2D
	assert_not_null(tex, path)
	var img := tex.get_image()
	img.decompress()
	return img


func _bbox(img: Image) -> Rect2i:
	var r := Rect2i()
	var first := true
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a8 == 255:
				var p := Rect2i(x, y, 1, 1)
				r = p if first else r.merge(p)
				first = false
	return r


func test_clutter_sprites_follow_contract() -> void:
	for biome: String in CLUTTER:
		for motif: String in CLUTTER[biome]:
			var boxes: Array[Rect2i] = []
			for i in range(1, 4):
				var path := "res://assets/gfx/biomes/%s/clutter/%s_%d.png" % [biome, motif, i]
				var img := _img(path)
				assert_eq(img.get_size(), Vector2i(64, 64), path)
				var partial := 0
				for y in 64:
					for x in 64:
						var a := img.get_pixel(x, y).a8
						if a != 0 and a != 255:
							partial += 1
				assert_eq(partial, 0, "%s: kein halbtransparenter Rand" % path)
				var bb := _bbox(img)
				assert_eq(bb.end.y, 64, "%s: Anker unten" % path)
				assert_almost_eq(bb.get_center().x, 32.0, 6.0, "%s: mittig" % path)
				boxes.append(bb)
			assert_false(
				boxes[0].size == boxes[1].size and boxes[1].size == boxes[2].size,
				"%s/%s: Varianten unterscheiden sich" % [biome, motif]
			)
