extends GutTest
## Szenentexte: Gegner erblicken, sparsam unterwegs, Tag/Nacht, Textregeln.

const BIOMES := ["forest", "cellar", "vault", "inn", "tower", "town", "pass", "moor", "bridge"]

var objects: DungeonObjects
var flavor: SceneFlavor
var texts: PackedStringArray


func before_each() -> void:
	_end_combat()  # falls eine andere Suite einen Kampf offen lässt
	World.reset(1)
	Game.reset()
	Party.start_new_party(CharacterGenerator.build_preset("classic"))
	objects = DungeonObjects.new()
	add_child_autofree(objects)
	objects.ambience.fade_enabled = false
	flavor = objects.flavor
	flavor.rng.seed = 3
	flavor.set_process(false)  # Tests rufen flush() selbst
	texts = []
	Events.flavor_text.connect(_on_text)
	Game.mode = Game.Mode.EXPLORE
	Game.load_map("forest_1")
	flavor.flush()  # Lagerfeuer am Start
	texts.clear()


func after_each() -> void:
	Events.flavor_text.disconnect(_on_text)
	_end_combat()
	Party.reset()
	World.reset(1)
	Game.reset()


func _on_text(t: String, _speaker: String) -> void:
	texts.append(t)


func _end_combat() -> void:
	Combat.win_now()
	Combat.finish()


func _put(cell: Vector2i, facing: int) -> void:
	Game.mover.place(cell, facing)
	flavor._on_player_moved(cell, facing)
	flavor.flush()


func _all(group: String, sep := SceneFlavor.LINE) -> Array:
	var out: Array = []
	for list: Array in flavor.data["sight"][group].values():
		for lines: Array in list:
			out.append(sep.join(PackedStringArray(lines)))
	return out


func test_enemy_in_view_is_described_once() -> void:
	_put(Vector2i(11, 19), Dir.N)
	assert_eq(texts.size(), 1)
	assert_has(_all("forest_wolves"), texts[0])
	for i in 6:
		_put(Vector2i(11, 19), Dir.N)
	assert_eq(texts.size(), 1, "wer im Blick bleibt, wird nicht neu beschrieben")


func test_enemy_behind_or_far_is_not_described() -> void:
	_put(Vector2i(11, 19), Dir.S)
	_put(Vector2i(11, 21), Dir.N)
	assert_eq(texts.size(), 0)
	Game.mover.place(Vector2i(11, 19), Dir.S)
	Game.mover.perform(GridMover.Action.TURN_LEFT)
	Game.mover.perform(GridMover.Action.TURN_LEFT)
	flavor.flush()
	assert_eq(texts.size(), 1, "Umdrehen genügt")


func test_random_fight_text_stays_in_the_log() -> void:
	watch_signals(Events)
	Combat.start_encounter({"group": "forest_boars", "source": "random"})
	flavor.flush()
	assert_eq(texts.size(), 0, "der untere Rand gehört dem Kampf")
	var logged := false
	for i in get_signal_emit_count(Events, "message_logged"):
		var line: String = get_signal_parameters(Events, "message_logged", i)[0]
		logged = logged or _all("forest_boars", " ").has(line)
	assert_true(logged)


func test_camp_and_places_open_once_per_save() -> void:
	Game.set_flag("scene_seen/forest_1/safe_camp", false)
	objects._last_cell = Vector2i(3, 17)
	objects._on_cell_entered(Vector2i(3, 18))
	flavor.flush()
	assert_eq(texts.size(), 1)
	assert_string_contains(texts[0], "knistert ein Feuer")
	objects._on_cell_entered(Vector2i(3, 17))
	objects._on_cell_entered(Vector2i(3, 18))
	flavor.flush()
	assert_eq(texts.size(), 1, "zweites Mal nur im Log")
	assert_string_contains(objects.last_messages[-1], "Lagerfeuer")
	objects._on_cell_entered(Vector2i(3, 9))
	flavor.flush()
	assert_eq(texts.size(), 2)
	assert_string_contains(texts[1], "Grabsteine")


func test_one_step_gives_one_text_and_waits_for_dialogs() -> void:
	flavor.show_place("a", "Eins")
	flavor.show_place("b", "Zwei")
	Game.mode = Game.Mode.DIALOG
	flavor.flush()
	assert_eq(texts.size(), 0)
	Game.mode = Game.Mode.EXPLORE
	flavor.flush()
	assert_eq(Array(texts), ["Eins\n\nZwei"])


func test_auto_run_is_not_stopped() -> void:
	flavor.show_place("a", "Eins")
	Game.mode = Game.Mode.IDLE
	flavor.flush()
	Game.mode = Game.Mode.EXPLORE
	flavor.flush()
	assert_eq(texts.size(), 0)
	assert_false(Game.get_flag("scene_seen/forest_1/a", false), "später noch zu sehen")


func test_walking_is_sparse() -> void:
	flavor.data["walk_chance"] = 1.0
	for i in 80:
		_put(Vector2i(3, 13), Dir.N)
	assert_eq(texts.size(), 2, "höchstens alle walk_min_steps Schritte")


func test_no_walk_text_at_the_camp() -> void:
	flavor.data["walk_chance"] = 1.0
	for i in 40:
		_put(Vector2i(3, 20), Dir.N)
	assert_eq(texts.size(), 0)


func test_day_and_night_differ() -> void:
	var lists := {"any": [], "time:day": [["Tag"]], "time:night": [["Nacht"]]}
	assert_eq(flavor.pick("t", lists), "Tag")
	World.release_night()
	assert_eq(World.phase(), "night")
	assert_eq(flavor.pick("t", lists), "Nacht")


func test_every_text_once_before_repeating() -> void:
	var lists := {"any": [["a"], ["b"], ["c"]]}
	var got := {}
	for i in 3:
		got[flavor.pick("x", lists)] = true
	assert_eq(got.size(), 3)


func test_no_texts_without_file() -> void:
	assert_true(SceneFlavor.load_data("gibt_es_nicht").is_empty())


## Nach einem Kartenwechsel ist die Eingabe kurz gesperrt: Der Text wartet, statt zu verfallen.
func test_text_waits_while_input_is_blocked() -> void:
	Game.push_input_block("test")
	flavor.show_place("a", "Eins")
	flavor.flush()
	var early := texts.size()
	Game.pop_input_block("test")
	flavor.flush()
	assert_eq(early, 0)
	assert_eq(Array(texts), ["Eins"])


func test_cellar_and_vault_have_their_own_texts() -> void:
	for spec: Array in [["cellar_1", "cellar_rats"], ["vault_1", "vault_golems"]]:
		Game.load_map(spec[0])
		assert_true(flavor.data["sight"].has(spec[1]), spec[0])
		assert_false(flavor.data["walk"].is_empty(), spec[0])


## Jede Gruppe, der man begegnen kann, hat genug Varianten; im Wald auch für Tag und Nacht.
## Velmor spricht selbst.
func test_all_groups_have_texts() -> void:
	for f in DirAccess.get_files_at("res://data/encounters"):
		var id := f.get_basename()
		var g := CombatData.group(id)
		if str(g.get("id", id)) != id:  # nur ein Alias
			continue
		var file := SceneFlavor.load_data(str(g.get("biome", "")))
		if not g.has("monsters") or id.begins_with("vault_boss") or file.is_empty():
			continue
		var lists: Dictionary = file["sight"].get(id, {})
		assert_gte(lists.get("any", []).size(), 3, id)
		if g["biome"] == "forest":
			assert_gte(lists.get("time:day", []).size(), 1, id)
			assert_gte(lists.get("time:night", []).size(), 2, id)


func test_place_texts_belong_to_map_entities() -> void:
	var ids := {}
	for map_id: String in [
		"forest_1",
		"cellar_1",
		"cellar_2",
		"crypt_1",
		"vault_1",
		"inn_1",
		"tower_1",
		"town_1",
		"pass_1",
		"moor_1",
		"bridge_1"
	]:
		for e in MapLoader.load_map(map_id).entities:
			ids[str(e.get("id", ""))] = true
	for biome: String in BIOMES:
		for id: String in SceneFlavor.load_data(biome)["places"]:
			assert_true(ids.has(id), "%s: %s" % [biome, id])


## Erstes Betreten: längere Szene in Absätzen vor dem Rastplatz, nur einmal je Spielstand.
func test_arrival_comes_first_and_only_once() -> void:
	texts.clear()
	Game.load_map("cellar_1")
	flavor.flush()
	assert_eq(texts.size(), 1)
	var pages := texts[0].split(SceneFlavor.PAGE)
	assert_eq(pages.size(), 4, "drei Absätze, dann das Gasthaus")
	assert_string_starts_with(pages[0], "Die Stufen sind nass")
	assert_string_contains(pages[3], "Pfanne")
	texts.clear()
	Game.load_map("forest_1")
	Game.load_map("cellar_1")
	flavor.flush()
	assert_eq(texts.size(), 0)


## Alte Spielstände, die auf der Karte schon unterwegs waren, bekommen keine Ankunft.
func test_no_arrival_on_a_map_already_walked() -> void:
	var m := MapLoader.load_map("cellar_2")
	m.mark_explored(Vector2i(3, 3), 2)
	Game.map_states["cellar_2"] = m
	Game.load_map("cellar_2")
	flavor.flush()
	assert_false(Game.get_flag("scene_seen/cellar_2/arrive", false))


func test_every_playable_map_has_an_arrival() -> void:
	for map_id: String in [
		"forest_1",
		"cellar_1",
		"cellar_2",
		"crypt_1",
		"vault_1",
		"inn_1",
		"tower_1",
		"town_1",
		"pass_1",
		"moor_1",
		"bridge_1"
	]:
		var file := SceneFlavor.load_data(MapLoader.load_map(map_id).biome)
		assert_true(file["arrive"].has(map_id), map_id)


## DungeonObjects meldet den Rastplatz, bevor SceneFlavor den Kartenwechsel mitbekommt.
func test_place_text_after_coming_from_another_biome() -> void:
	Game.load_map("inn_1")
	flavor.flush()
	texts.clear()
	Game.set_flag("scene_seen/forest_1/safe_camp", false)
	Game.load_map("forest_1")
	flavor.flush()
	assert_eq(texts.size(), 1)
	assert_string_contains("".join(texts), "knistert ein Feuer")


## Kurze Zeilen, die zusammen dastehen, nie nur ein Satz; und keine Glocke (die wäre ein Zeichen).
func test_lines_are_short() -> void:
	# Die Stimme lenkt nicht und entscheidet nicht für die Gruppe (docs/story.md)
	var steering := RegEx.create_from_string(
		(
			"(?i)\\b(soll(te)?t|müsst|könnt|dürft|wollt|beschließt|fürchtet|hofft) (ihr|euch)\\b"
			+ "|\\bihr (soll(te)?t|müsst|könnt|dürft|wollt|beschließt|fürchtet|hofft)\\b"
			+ "|\\b(rastet|flieht|kehrt um|geht nach|folgt)\\b"
		)
	)
	var texts_all: Array = []
	for biome: String in BIOMES:
		var file := SceneFlavor.load_data(biome)
		texts_all.append_array(file["places"].values())
		for paragraphs: Array in file["arrive"].values():
			assert_eq(paragraphs.size(), 3, biome)
			for sentences: Array in paragraphs:
				for s: String in sentences:
					assert_false("glocke" in s.to_lower(), s)
					assert_null(steering.search(s), "lenkt die Gruppe: " + s)
		var lists: Array = file["sight"].values()
		lists.append(file["walk"])
		for l: Dictionary in lists:
			for t: Array in l.values():
				texts_all.append_array(t)
	for lines: Array in texts_all:
		assert_between(lines.size(), 3, 4, str(lines))
		for s: String in lines:
			assert_lte(s.length(), 110, s)
			assert_false("glocke" in s.to_lower(), s)
			assert_null(steering.search(s), "lenkt die Gruppe: " + s)
