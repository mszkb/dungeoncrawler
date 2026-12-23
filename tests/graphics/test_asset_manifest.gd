extends GutTest
## Prüft, dass jede Datei aus assets/manifest.json (docs/assets.md) existiert,
## lädt und die vereinbarte Größe hat.

const MANIFEST := "res://assets/manifest.json"

var _manifest: Dictionary


func before_all() -> void:
	var f := FileAccess.open(MANIFEST, FileAccess.READ)
	assert_not_null(f, "Manifest fehlt")
	_manifest = JSON.parse_string(f.get_as_text())


func test_manifest_has_entries() -> void:
	assert_gt(_manifest.get("gfx", {}).size(), 150)
	assert_gt(_manifest.get("audio", []).size(), 50)


func test_all_graphics_exist_with_size() -> void:
	var bad: Array[String] = []
	for path: String in _manifest["gfx"]:
		var want: Array = _manifest["gfx"][path]
		var tex := load(path) as Texture2D
		if tex == null:
			bad.append("%s fehlt" % path)
			continue
		var h := int(want[1])
		var w := int(want[0])
		if tex.get_height() != h:
			bad.append("%s Höhe %d statt %d" % [path, tex.get_height(), h])
		elif w == 0:
			if tex.get_width() % h != 0 or tex.get_width() < h:
				bad.append("%s Streifenbreite %d kein Vielfaches" % [path, tex.get_width()])
		elif tex.get_width() != w:
			bad.append("%s Breite %d statt %d" % [path, tex.get_width(), w])
	assert_eq(bad, [] as Array[String])


func test_all_audio_exists() -> void:
	var bad: Array[String] = []
	for path: String in _manifest["audio"]:
		var s := load(path) as AudioStream
		if s == null:
			bad.append(path)
		elif s.get_length() <= 0.0:
			bad.append("%s leer" % path)
	assert_eq(bad, [] as Array[String])


func test_music_and_ambient_loop() -> void:
	for path: String in _manifest["audio"]:
		if path.begins_with("res://assets/music/") or path.contains("/ambient/"):
			var s := load(path) as AudioStreamOggVorbis
			assert_not_null(s, path)
			if s:
				assert_true(s.loop, "%s soll loopen" % path)


func test_fonts_have_german_glyphs() -> void:
	for path: String in _manifest["fonts"]:
		var font := load(path) as FontFile
		assert_not_null(font, path)
		if font == null:
			continue
		for ch in "äöüÄÖÜß":
			assert_true(font.has_char(ch.unicode_at(0)), "%s: '%s'" % [path, ch])
		# Pixelschrift hart, Alegreya mit Kantenglättung
		var smooth := font.antialiasing != TextServer.FONT_ANTIALIASING_NONE
		assert_eq(smooth, path.contains("Alegreya"), path)


func test_every_monster_has_own_sfx() -> void:
	var missing: Array[String] = []
	for file in DirAccess.get_files_at("res://data/monsters"):
		if not file.ends_with(".json"):
			continue
		var id := file.get_basename()
		var path := "res://assets/sfx/monster/%s.ogg" % id
		if not path in _manifest["audio"] or not ResourceLoader.exists(path):
			missing.append(id)
	assert_eq(missing, [] as Array[String], "Gegnerlaut fehlt (assets/sfx/monster/<id>.ogg)")


func test_monster_sfx_are_short_and_not_looping() -> void:
	for path: String in _manifest["audio"]:
		if path.begins_with("res://assets/sfx/monster/"):
			var s := load(path) as AudioStreamOggVorbis
			assert_not_null(s, path)
			if s:
				assert_false(s.loop, "%s soll nicht loopen" % path)
				assert_lt(s.get_length(), 3.0, path)
