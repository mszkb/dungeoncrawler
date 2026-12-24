extends GutTest
## Hagenbrück (docs/weltplan.md, Etappe 1): Auftrag, Tore, Rückweg, Bezahlung, alte Spielstände.

const FOLK := ["town_mayor", "town_guard", "town_warden", "town_carter", "town_peat"]

var objects: DungeonObjects


func before_each() -> void:
	_reset()
	Party.start_new_party(CharacterGenerator.build_preset("classic"))
	objects = DungeonObjects.new()
	add_child_autofree(objects)
	objects.ambience.fade_enabled = false
	Game.mode = Game.Mode.EXPLORE
	Game.load_map("town_1")


func after_each() -> void:
	_reset()


func _reset() -> void:
	Party.reset()
	Game.reset()
	Dialog.reset()
	Quests.reset()
	Research.reset()


## Benutzt die Kante vor der Gruppe.
func _use(pos: Vector2i, dir: int) -> void:
	Game.mover.place(pos, dir)
	Events.interact_requested.emit(pos + Dir.vec(dir), dir)


func _pick(part: String) -> void:
	var choices: Array = Dialog.current_node()["choices"]
	for i in choices.size():
		if part in str(choices[i]["text"]):
			Dialog.choose(i)
			return
	fail_test("Antwort fehlt: " + part)


func _accept() -> void:
	Dialog.start("town_mayor", "npc_town_mayor")
	Dialog.choose(0)
	_pick("Einverstanden")
	Dialog.end()


func test_town_is_safe_and_bright() -> void:
	assert_false(Survival.is_dark_map())
	for y in range(2, 18):
		for x in range(2, 18):
			assert_true(LevelRules.is_safe(Game.map, Vector2i(x, y)))
	for type: String in ["monster_spawn", "encounter_zone"]:
		assert_eq(Game.map.get_entities_of_type(type).size(), 0, type)


func test_forest_gate_opens_only_after_the_commission() -> void:
	_use(Vector2i(17, 9), Dir.E)
	assert_eq(Game.map.get_edge(Vector2i(17, 9), Dir.E), DungeonMap.Edge.DOOR)
	assert_string_contains(objects.last_messages[-1], "Verschlossen")
	_accept()
	assert_true(Quests.is_active("main_names"))
	_use(Vector2i(17, 9), Dir.E)
	assert_eq(Game.map.get_edge(Vector2i(17, 9), Dir.E), DungeonMap.Edge.DOOR_OPEN)
	watch_signals(Events)
	assert_true(Game.mover.step(Dir.E))
	assert_true(Game.mover.step(Dir.E))
	assert_signal_emitted_with_parameters(
		Events, "map_change_requested", ["forest_1", Vector2i(2, 20), Dir.E]
	)


func test_commission_can_be_declined_and_asked_again() -> void:
	Dialog.start("town_mayor", "")
	Dialog.choose(0)
	_pick("überlegen")
	Dialog.end()
	assert_false(Quests.is_active("main_names"))
	Dialog.start("town_mayor", "")
	assert_eq(Dialog.current_node()["id"], "task")


func test_other_gates_stay_closed() -> void:
	_accept()
	for spot: Array in [
		[Vector2i(9, 1), Dir.N],
		[Vector2i(1, 9), Dir.W],
		[Vector2i(5, 17), Dir.S],
		[Vector2i(13, 17), Dir.S],
	]:
		_use(spot[0], spot[1])
		assert_eq(Game.map.get_edge(spot[0], spot[1]), DungeonMap.Edge.DOOR, str(spot))
		assert_string_contains(objects.last_messages[-1], "Verschlossen")


func test_west_gate_is_closed_because_it_is_closed() -> void:
	Dialog.start("town_warden", "")
	_pick("Warum")
	assert_eq(Dialog.current_node()["text"], "Weil es zu ist.")


func test_way_back_from_the_forest() -> void:
	Game.load_map("forest_1", Vector2i(2, 20), Dir.W)
	watch_signals(Events)
	assert_true(Game.mover.step(Dir.W))
	assert_signal_emitted_with_parameters(
		Events, "map_change_requested", ["town_1", Vector2i(17, 9), Dir.W]
	)


## Alte Spielstände kennen im Wald weder Tor noch Stadt.
func test_old_save_gets_the_way_to_town_and_an_open_gate() -> void:
	Quests.start("main_names")
	Game.load_map("forest_1", Vector2i(3, 20), Dir.N)
	var data: Dictionary = JSON.parse_string(JSON.stringify(Game.save_data()))
	data["maps"].erase("town_1")
	var state: Dictionary = data["maps"]["forest_1"]
	for key: String in ["exit_town", "town_wall_1", "town_wall_2"]:
		state["entities"] = state["entities"].filter(
			func(e: Dictionary) -> bool: return e["id"] != key
		)
		if state["base"].get("entities") is Array:
			state["base"]["entities"] = state["base"]["entities"].filter(
				func(e: Variant) -> bool: return not (e is Dictionary and e.get("id") == key)
			)
		elif state["base"].get("entities") is Dictionary:
			state["base"]["entities"].erase(key)
	Game.load_data(data)
	assert_eq(Game.map.id, "forest_1")
	assert_eq(Game.mover.pos, Vector2i(3, 20))
	assert_false(Game.map.get_entity("exit_town").is_empty(), "Weg in die Stadt fehlt")
	Game.load_map("town_1", Vector2i(17, 9), Dir.W)
	Dialog.start("town_mayor", "")
	assert_eq(Dialog.current_node()["id"], "known", "Anselm erkennt den Auftrag")
	Dialog.end()
	_use(Vector2i(17, 9), Dir.E)
	assert_eq(Game.map.get_edge(Vector2i(17, 9), Dir.E), DungeonMap.Edge.DOOR_OPEN)


func test_anselm_pays_once_after_the_tower() -> void:
	_accept()
	var gold := Party.gold
	Game.set_flag("tower_open")
	Dialog.start("town_mayor", "")
	Dialog.choose(0)
	assert_eq(Dialog.current_dialog_id(), "outro")
	while Dialog.is_active():
		Dialog.choose(0)
	assert_true(Quests.is_done("main_names"))
	assert_eq(Party.gold, gold + 300)
	Dialog.start("town_mayor", "")
	assert_eq(Dialog.current_node()["id"], "after")


func test_everybody_talks_by_day_and_by_night() -> void:
	for night: bool in [false, true]:
		Game.set_flag("tower_open", night)
		for id: String in FOLK:
			assert_true(Dialog.start(id, ""), id)
			assert_ne(str(Dialog.current_node()["text"]), "", id)
			while Dialog.is_active():  # Anselm geht nachts in den Schluss über
				Dialog.end()


func test_houses_have_an_upper_floor_and_the_wall_surrounds_them() -> void:
	var t := BiomeTheme.load_biome("town")
	assert_eq(
		TownWalls.ground(Game.map, t, Vector2i(9, 2), Dir.E), t.wall_for(Vector2i(9, 2), Dir.E)
	)
	assert_eq(TownWalls.ground(Game.map, t, Vector2i(8, 2), Dir.N), t.border_wall)
	assert_true(TownWalls.is_open_end(Game.map, t, Vector2i(19, 9), Dir.E))
	var forest := BiomeTheme.load_biome("forest")
	assert_false(TownWalls.is_border(Game.map, forest, Vector2i(8, 2), Dir.N))
