extends GutTest
## KI-Texturen (ElevenLabs) müssen nahtlos kacheln: Rand-Spalten/-Zeilen dürfen sich
## nicht stärker unterscheiden als benachbarte Spalten/Zeilen im Inneren.

const SEAMLESS := [
	"res://assets/gfx/biomes/forest/wall_2.png",
	"res://assets/gfx/biomes/forest/floor.png",
	"res://assets/gfx/biomes/cellar/wall.png",
	"res://assets/gfx/biomes/cellar/wall_2.png",
	"res://assets/gfx/biomes/cellar/floor.png",
	"res://assets/gfx/biomes/vault/wall.png",
	"res://assets/gfx/biomes/vault/wall_2.png",
	"res://assets/gfx/biomes/vault/floor.png",
	"res://assets/gfx/biomes/tower/wall.png",
	"res://assets/gfx/biomes/tower/wall_2.png",
	"res://assets/gfx/biomes/tower/floor.png",
	"res://assets/gfx/biomes/town/wall.png",
	"res://assets/gfx/biomes/town/wall_2.png",
	"res://assets/gfx/biomes/town/wall_3.png",
	"res://assets/gfx/biomes/pass/wall.png",
	"res://assets/gfx/biomes/pass/wall_2.png",
	"res://assets/gfx/biomes/pass/floor.png",
	"res://assets/gfx/biomes/moor/floor.png",
	"res://assets/gfx/biomes/town/roof.png",
	"res://assets/gfx/biomes/town/stone.png",
	"res://assets/gfx/biomes/town/floor.png",
	"res://assets/gfx/biomes/town/floor_2.png",
]

## Obergeschoss: liegt nur einmal übereinander, muss also nur seitlich passen.
const SIDEWAYS := [
	"res://assets/gfx/biomes/town/upper.png",
	"res://assets/gfx/biomes/town/upper_2.png",
]


func _col_diff(img: Image, a: int, b: int) -> float:
	var sum := 0.0
	for y in img.get_height():
		var ca := img.get_pixel(a, y)
		var cb := img.get_pixel(b, y)
		sum += absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b)
	return sum / img.get_height()


func _check(img: Image) -> Array[float]:
	var w := img.get_width()
	var inner := 0.0
	for x in range(1, w - 1):
		inner += _col_diff(img, x, x + 1)
	inner /= w - 2
	return [_col_diff(img, w - 1, 0), inner]


func test_ai_textures_tile_seamlessly() -> void:
	for path: String in SEAMLESS + SIDEWAYS:
		var img := (load(path) as Texture2D).get_image()
		img.decompress()
		var h := _check(img)
		assert_lte(h[0], h[1] * 1.5 + 0.02, "%s Naht links/rechts" % path)
		if path in SIDEWAYS:
			continue
		var rot := img.duplicate() as Image
		rot.rotate_90(CLOCKWISE)
		var v := _check(rot)
		assert_lte(v[0], v[1] * 1.5 + 0.02, "%s Naht oben/unten" % path)
