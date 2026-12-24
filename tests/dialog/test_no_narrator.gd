extends GutTest
## Textregeln (docs/story.md „Wer spricht?“): kein Erzähler. Gesprochen wird nur von Figuren,
## alles andere ist Fund, Notiz oder nüchterne Meldung – ohne „ihr/euch/eure“.

const MAPS := [
	"forest_1",
	"cellar_1",
	"cellar_2",
	"crypt_1",
	"vault_1",
	"tower_1",
	"inn_1",
	"town_1",
	"pass_1",
	"moor_1",
	"bridge_1"
]
const DATA_DIRS := ["finds", "questions", "quests", "items", "survival", "idle", "spells"]
## data/flavor (Szenentexte) darf die Gruppe ansprechen und fehlt deshalb hier.
## Werkzeuge und Platzhalter, die im Spiel niemand liest
const SKIP := ["/dev/", "/debug/", "mock"]

var _address := RegEx.create_from_string("\\b([Ii]hr|[Ee]uch|[Ee]ure?[mnrs]?)\\b")
var _quote := RegEx.create_from_string("„[^“]*“")
var _literal := RegEx.create_from_string('"((?:[^"\\\\]|\\\\.)*)"')


## Zitate dürfen alles; außerhalb wird niemand angesprochen.
func _addresses(text: String) -> bool:
	return _address.search(_quote.sub(text, "", true)) != null


func _strings(v: Variant, out: PackedStringArray) -> void:
	if v is String:
		out.append(v)
	elif v is Array:
		for x: Variant in v:
			_strings(x, out)
	elif v is Dictionary:
		for x: Variant in v.values():
			_strings(x, out)


func _files(dir: String, ext: String) -> PackedStringArray:
	var out: PackedStringArray = []
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_files(dir.path_join(d), ext))
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(ext):
			out.append(dir.path_join(f))
	return out


func test_every_dialog_line_has_a_named_speaker() -> void:
	for id in DialogData.list_ids(DialogData.DIALOG_DIR):
		var data := DialogData.read_json(DialogData.dialog_path(id))
		assert_false(data["speakers"].has("narrator"), id)
		for s: String in data["speakers"]:
			assert_ne(str(data["speakers"][s].get("name", "")), "", "%s: %s ohne Namen" % [id, s])
	assert_false(FileAccess.file_exists(DialogData.dialog_path("intro")))


func test_maps_describe_without_addressing_the_player() -> void:
	for id: String in MAPS:
		var m := MapLoader.load_map(id)
		assert_false(m.meta.has("enter_text"), "%s: Betreten meldet nur den Ortsnamen" % id)
		var texts: PackedStringArray = []
		_strings(m.entities, texts)
		for t in texts:
			assert_false(_addresses(t), "%s: %s" % [id, t])


func test_data_texts_do_not_address_the_player() -> void:
	for dir: String in DATA_DIRS:
		for path in _files("res://data/" + dir, ".json"):
			var texts: PackedStringArray = []
			_strings(JSON.parse_string(FileAccess.get_file_as_string(path)), texts)
			for t in texts:
				assert_false(_addresses(t), "%s: %s" % [path, t])


func test_script_messages_do_not_address_the_player() -> void:
	for path in _files("res://scripts", ".gd"):
		if SKIP.any(func(s: String) -> bool: return s in path):
			continue
		for line in FileAccess.get_file_as_string(path).split("\n"):
			if line.strip_edges().begins_with("#"):
				continue
			for hit in _literal.search_all(line):
				assert_false(_addresses(hit.get_string(1)), "%s: %s" % [path, hit.get_string(1)])


## Eine Glocke wäre im Spiel ein Zeichen, deshalb läutet keine zufällig.
func test_no_random_bells() -> void:
	var text := FileAccess.get_file_as_string("res://data/ambient_sounds.json")
	var data: Dictionary = JSON.parse_string(text)
	for biome: String in data["biomes"]:
		for s: Dictionary in data["biomes"][biome]:
			assert_does_not_have(["forest_bell", "vault_toll"], s["id"])
