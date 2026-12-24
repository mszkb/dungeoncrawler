extends GutTest
## Südbrücke und Leben in der Stadt (docs/weltplan.md, Etappe 3).

const GATE := Vector2i(13, 17)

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


func _ask_falk() -> void:
	Dialog.start("town_bridge", "")
	_pick("Arbeiter")
	assert_eq(Dialog.current_node()["id"], "workers")
	Dialog.end()


func test_south_gate_opens_after_falk_and_leads_back() -> void:
	_use(GATE, Dir.S)
	assert_eq(Game.map.get_edge(GATE, Dir.S), DungeonMap.Edge.DOOR)
	assert_string_contains(objects.last_messages[-1], "Falk")
	_ask_falk()
	_use(GATE, Dir.S)
	assert_eq(Game.map.get_edge(GATE, Dir.S), DungeonMap.Edge.DOOR_OPEN)
	watch_signals(Events)
	assert_true(Game.mover.step(Dir.S))
	assert_true(Game.mover.step(Dir.S))
	var out: Array = get_signal_parameters(Events, "map_change_requested")
	assert_eq(out, ["bridge_1", Vector2i(6, 2), Dir.S])
	Game.load_map(out[0], out[1], out[2])
	assert_true(Game.mover.step(Dir.N))
	assert_eq(
		get_signal_parameters(Events, "map_change_requested"), ["town_1", Vector2i(13, 17), Dir.N]
	)


## Stand aus v0.26: Das Südtor hat nur „Verschlossen“ gemeldet, die neuen Leute fehlen.
func test_old_save_gets_gate_and_people() -> void:
	var added := ["exit_bridge", "npc_town_bridge", "npc_town_merchant", "npc_town_widow"]
	var data: Dictionary = JSON.parse_string(JSON.stringify(Game.save_data()))
	var state: Dictionary = data["maps"]["town_1"]
	for list: Array in [state["entities"], state["base"]["entities"]]:
		for i in range(list.size() - 1, -1, -1):
			if list[i]["id"] in added:
				list.remove_at(i)
			elif list[i]["id"] == "gate_south":
				list[i]["props"] = {"mechanism": true, "text": "Verschlossen."}
	Game.load_data(data)
	for id: String in added:
		assert_false(Game.map.get_entity(id).is_empty(), id)
	_ask_falk()
	_use(GATE, Dir.S)
	assert_eq(Game.map.get_edge(GATE, Dir.S), DungeonMap.Edge.DOOR_OPEN)


## Auch wer über tiefes Wasser kommt (Faltboot, Schwimmen), bleibt auf der Brücke.
func test_nobody_crosses_the_gap_even_with_a_boat() -> void:
	Game.load_map("bridge_1")
	Party.inventory.add_item("boat")
	assert_true(Party.can_traverse("water"))
	var seen := {Game.map.start_pos: true}
	var open: Array[Vector2i] = [Game.map.start_pos]
	while not open.is_empty():
		var at: Vector2i = open.pop_back()
		for d in 4:
			Game.mover.pos = at  # ohne Ereignisse, sonst wechselt der Ausgang die Karte
			var to := at + Dir.vec(d)
			if Game.mover.can_step(d) and not seen.has(to):
				seen[to] = true
				open.append(to)
	for cell: Vector2i in seen:
		assert_false(Game.map.is_deep_water(cell), str(cell))
		assert_lt(cell.y, 9, str(cell))
	assert_gt(seen.size(), 12)


func test_parapet_and_river_describe_themselves() -> void:
	Game.load_map("bridge_1")
	_use(Vector2i(7, 5), Dir.E)
	assert_string_contains(objects.last_messages[-1], "Brüstung")
	_use(Vector2i(6, 7), Dir.S)
	assert_string_contains(objects.last_messages[-1], "Fluss")
	Game.load_map("cellar_1")
	assert_eq(BiomeTheme.load_biome("cellar").grate_text, "")


## Nele zählt erst, wenn es dunkel ist; Falks Leute und Konrads Name kommen nach dem Schluss.
func test_people_react_to_the_first_night() -> void:
	assert_true(Game.map.get_entity("npc_town_child").is_empty())
	Dialog.start("town_merchant", "")
	assert_eq(Dialog.current_node()["id"], "hello")
	Dialog.end()
	Game.set_flag("tower_open")
	assert_false(Game.map.get_entity("npc_town_child").is_empty())
	for id: String in ["town_bridge", "town_merchant", "town_widow"]:
		Dialog.start(id, "")
		assert_eq(Dialog.current_node()["id"], "night", id)
		Dialog.end()
	Game.set_flag("game_won")
	for id: String in ["town_bridge", "town_widow"]:
		Dialog.start(id, "")
		assert_eq(Dialog.current_node()["id"], "back", id)
		Dialog.end()


func test_lambert_sells_from_his_pockets() -> void:
	Party.gold = 50
	Dialog.start("town_merchant", "")
	Dialog.choose(0)
	_pick("Taschen")
	_pick("Rüben")
	assert_eq(Party.gold, 46)
	Dialog.end()
