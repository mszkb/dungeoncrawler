extends GutTest
## Wetter (#77) und Tageszeit-Icons (#76): Partikel winzig mit hartem Alpha, Boden-Overlays
## nahtlos, HUD-Icons 16×16, Loops nahtlos und als Loop importiert (docs/assets.md).

const DIR := "res://assets/gfx/weather/"
const PARTICLES := {
	"rain_1": Vector2i(2, 8),
	"rain_2": Vector2i(2, 12),
	"rain_3": Vector2i(3, 16),
	"snow_1": Vector2i(2, 2),
	"snow_2": Vector2i(2, 2),
	"snow_3": Vector2i(3, 3),
	"snow_4": Vector2i(3, 3),
	"snow_5": Vector2i(5, 5),
	"snow_6": Vector2i(5, 5),
	"dust_1": Vector2i(2, 2),
}
const ICONS := [
	"time_dawn",
	"time_day",
	"time_dusk",
	"time_night",
	"weather_clear",
	"weather_wind",
	"weather_rain",
	"weather_snow",
	"weather_fog",
]
const LOOPS := ["rain_light", "rain_heavy", "wind", "snow", "night_forest"]


func _img(path: String) -> Image:
	var tex := load(path) as Texture2D
	assert_not_null(tex, path)
	var img := tex.get_image()
	img.decompress()
	return img


func _hard_alpha(img: Image) -> bool:
	for y in img.get_height():
		for x in img.get_width():
			var a := img.get_pixel(x, y).a8
			if a != 0 and a != 255:
				return false
	return true


func _not_empty(img: Image) -> bool:
	return img.get_used_rect().size != Vector2i.ZERO


func test_particles_are_tiny_and_hard() -> void:
	var all := PARTICLES.duplicate()
	for n in range(1, 5):
		for f in ["a", "b"]:
			all["leaf_%d%s" % [n, f]] = Vector2i(6, 6)
	for name: String in all:
		var img := _img(DIR + name + ".png")
		assert_eq(img.get_size(), all[name], name)
		assert_true(_hard_alpha(img), "%s: Alpha hart" % name)
		assert_true(_not_empty(img), "%s: nicht leer" % name)


func test_leaf_frames_differ() -> void:
	for n in range(1, 5):
		var a := _img(DIR + "leaf_%da.png" % n)
		var b := _img(DIR + "leaf_%db.png" % n)
		assert_ne(a.get_data(), b.get_data(), "leaf_%d: zwei verschiedene Frames" % n)


func test_ground_overlays_tile() -> void:
	var puddles := _img(DIR + "puddles.png")
	assert_eq(puddles.get_size(), Vector2i(128, 128))
	assert_true(_hard_alpha(puddles), "Pfützen: Alpha hart")
	for i in 128:  # Rand frei -> kachelt ohne Naht
		assert_eq(puddles.get_pixel(0, i).a8, puddles.get_pixel(127, i).a8, "Pfützen Naht x")
		assert_eq(puddles.get_pixel(i, 0).a8, puddles.get_pixel(i, 127).a8, "Pfützen Naht y")
	var snow := _img(DIR + "snow_cover.png")
	assert_eq(snow.get_size(), Vector2i(128, 128))
	assert_false(snow.detect_alpha() != Image.ALPHA_NONE, "Schneedecke deckend")
	for i in range(1, 4):
		var p := _img(DIR + "snow_patch_%d.png" % i)
		assert_eq(p.get_size(), Vector2i(64, 64))
		assert_true(_hard_alpha(p), "snow_patch_%d: Alpha hart" % i)


func test_hud_icons() -> void:
	for i: String in ICONS:
		var img := _img("res://assets/gfx/icons/ui/%s.png" % i)
		assert_eq(img.get_size(), Vector2i(16, 16), i)
		assert_true(_hard_alpha(img), "%s: Alpha hart" % i)


func test_weather_loops() -> void:
	for l: String in LOOPS:
		var s := load("res://assets/sfx/ambient/weather/%s.ogg" % l) as AudioStreamOggVorbis
		assert_not_null(s, l)
		if s:
			assert_true(s.loop, "%s: Loop" % l)
			assert_between(s.get_length(), 20.0, 40.0, "%s: 20-40 s" % l)
