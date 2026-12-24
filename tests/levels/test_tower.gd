extends GutTest
## Erster Turm: Tor im Wald, Innenraum, Weg zurück (docs/story.md).

var objects: DungeonObjects


func before_each() -> void:
	Game.reset()
	Dialog.reset()
	Quests.reset()
	Research.reset()
	Party.start_new_party([Character.new()])
	objects = DungeonObjects.new()
	add_child_autofree(objects)
	objects.ambience.fade_enabled = false
	Game.mode = Game.Mode.EXPLORE
	Game.load_map("forest_1")
	Game.mover.place(Vector2i(9, 18), Dir.N)


func after_each() -> void:
	Party.reset()
	Game.reset()
	Dialog.reset()
	Quests.reset()
	Research.reset()


func _use_gate() -> void:
	Events.interact_requested.emit(Vector2i(9, 17), Dir.N)


func _gate() -> Dictionary:
	return Game.map.get_entity("tower_gate")["props"]


func test_group_carries_the_rod_from_the_start() -> void:
	assert_eq(Party.inventory.count("iron_rod"), 1)
	assert_true(Research.has_find("iron_rod"))


func test_old_saves_get_the_rod() -> void:
	var data := Party.save_data()
	data["inventory"] = {}
	Party.load_data(data)
	assert_eq(Party.inventory.count("iron_rod"), 1)


func test_rod_alone_is_too_short() -> void:
	_use_gate()
	assert_true(_gate()["locked"])
	assert_string_contains(objects.last_messages[-1], "nur zur Hälfte")
	assert_true(Research.has_find("tower_gate"))
	assert_false(Game.mover.step(Dir.N), "Tor blockiert")
	assert_eq(World.phase(), "day")


func test_rod_and_ruler_open_the_gate_and_night_falls() -> void:
	Quests.start("main_names")
	Party.inventory.add_item("iron_ruler", 1)
	_use_gate()
	assert_false(_gate()["locked"])
	assert_string_contains(_gate()["sprite"], "tower_open")
	assert_eq(World.phase(), "night")
	assert_eq(Quests.get_stage("main_names"), 6)
	watch_signals(Events)
	Game.mover.step(Dir.N)
	assert_signal_emitted_with_parameters(
		Events, "map_change_requested", ["tower_1", Vector2i(4, 8), Dir.N]
	)


func test_open_gate_survives_saving() -> void:
	Party.inventory.add_item("iron_ruler", 1)
	_use_gate()
	var data: Dictionary = JSON.parse_string(JSON.stringify(Game.save_data()))
	Game.load_data(data)
	assert_false(_gate()["locked"])
	assert_false(_gate()["blocks"])


func test_velmor_beaten_in_an_old_save_gives_the_ruler() -> void:
	assert_eq(Party.inventory.count("iron_ruler"), 0)
	Game.set_flag("velmor_defeated")
	Game.load_map("cellar_1")
	assert_eq(Party.inventory.count("iron_ruler"), 1)
	Game.load_map("forest_1")
	assert_eq(Party.inventory.count("iron_ruler"), 1, "nur einmal")


func test_tower_leaves_an_open_question() -> void:
	Game.load_map("tower_1")
	assert_true(Survival.is_dark_map())
	for id in ["tower_table", "tower_window", "tower_marks"]:
		Events.entity_examined.emit(id)
	assert_true("four_pins" in Research.question_ids())
	assert_eq(Research.reading("four_pins"), "")


func test_name_comes_from_selene_and_the_place() -> void:
	assert_false(Research.has_find("st_dom"))
	Game.set_flag("velmor_defeated")
	Game.load_map("vault_1")
	Dialog.start("vault_chronicler", "")
	Dialog.choose(0)
	assert_string_contains(Dialog.current_node().text, "Kölner Dom")
	assert_true(Research.has_find("st_dom"))
	Game.load_map("tower_1")
	assert_eq(Game.map.display_name, "Kölner Dom")


func test_anselm_ends_the_story_only_after_the_tower() -> void:
	Quests.start("main_names")
	Game.set_flag("velmor_defeated")
	assert_true(Dialog.start("town_mayor", ""))
	assert_eq(Dialog.current_dialog_id(), "town_mayor")
	assert_false(bool(Game.get_flag("game_won")))
	Dialog.end()
	Game.set_flag("tower_open")
	Dialog.start("town_mayor", "")
	for _i in 12:
		if not Dialog.is_active():
			break
		Dialog.choose(0)
	assert_true(Game.get_flag("game_won"))
	assert_eq(Quests.get_state("main_names"), "done")
