extends GutTest
## Nordpass und Moor (docs/weltplan.md, Etappe 2): Warnung, Tore, starke Wächter, Flucht.

## Tor: [Feld davor, Richtung, Figur, Knoten mit der Warnung, Karte dahinter]
const WAYS := [
	[Vector2i(9, 1), Dir.N, "town_carter", "trolls", "pass_1"],
	[Vector2i(5, 17), Dir.S, "town_peat", "choker", "moor_1"],
]
const GROUPS := ["pass_trolls", "moor_choker"]
const GEAR := [
	"plate_armor", "chain_mail", "iron_helm", "iron_shield", "battle_axe", "crypt_mace", "oak_staff"
]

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


func _hear(dialog: String, node: String) -> void:
	Dialog.start(dialog, "")
	while Dialog.current_node()["id"] != "menu":
		Dialog.choose(0)
	for c: Dictionary in Dialog.current_node()["choices"]:
		if str(c["text"]) in ["Was ist am Pass?", "Warum nicht?"]:
			Dialog.choose(Dialog.current_node()["choices"].find(c))
			break
	assert_eq(Dialog.current_node()["id"], node)
	Dialog.end()


func _level_up(level: int) -> void:
	for c: Character in Party.members:
		while c.level < level:
			c.add_xp(c.xp_to_next())
		c.hp = c.get_stat("hp_max")


## Siege von `fights` automatisch ausgetragenen Kämpfen; jeder beginnt mit frischer Gruppe.
func _wins(group: String, level: int, fights: int) -> int:
	var wins := 0
	for i in fights:
		Party.reset()
		Party.start_new_party(CharacterGenerator.build_preset("classic"))
		_level_up(level)
		for c: Character in Party.members:
			for item: String in GEAR:
				c.equip(item)
			c.hp = c.get_stat("hp_max")
			c.mp = c.get_stat("mp_max")
		if Combat.simulate(group, Party.members, {"seed": i})["result"] == "victory":
			wins += 1
	return wins


func test_gates_open_after_the_warning() -> void:
	for w: Array in WAYS:
		_use(w[0], w[1])
		assert_eq(Game.map.get_edge(w[0], w[1]), DungeonMap.Edge.DOOR, "%s: noch zu" % w[4])
		assert_string_contains(objects.last_messages[-1], "fragen")
		_hear(w[2], w[3])
		_use(w[0], w[1])
		assert_eq(Game.map.get_edge(w[0], w[1]), DungeonMap.Edge.DOOR_OPEN, w[4])


func test_way_out_and_back() -> void:
	for w: Array in WAYS:
		Game.load_map("town_1", w[0], w[1])
		_hear(w[2], w[3])
		_use(w[0], w[1])
		watch_signals(Events)
		while Game.mover.step(w[1]) and get_signal_emit_count(Events, "map_change_requested") == 0:
			pass
		var out: Array = get_signal_parameters(Events, "map_change_requested")
		assert_eq(out[0], w[4])
		Game.load_map(out[0], out[1], out[2])
		assert_true(Game.map.is_walkable(out[1]))
		assert_true(Game.mover.step(Dir.opposite(out[2])), "zurück zum Tor")
		var back: Array = get_signal_parameters(Events, "map_change_requested")
		assert_eq(back, ["town_1", w[0], Dir.opposite(w[1])])
		clear_signal_watcher()


## Stand aus Etappe 1: Beide Tore haben nur „Verschlossen“ gemeldet.
func test_old_save_gets_the_new_gates() -> void:
	var data: Dictionary = JSON.parse_string(JSON.stringify(Game.save_data()))
	var state: Dictionary = data["maps"]["town_1"]
	for list: Array in [state["entities"], state["base"]["entities"]]:
		for i in range(list.size() - 1, -1, -1):
			if list[i]["id"] in ["exit_pass", "exit_moor"]:
				list.remove_at(i)
			elif list[i]["id"] in ["gate_north", "gate_moor"]:
				list[i]["props"] = {"mechanism": true, "text": "Verschlossen."}
	Game.load_data(data)
	for w: Array in WAYS:
		_hear(w[2], w[3])
		_use(w[0], w[1])
		assert_eq(Game.map.get_edge(w[0], w[1]), DungeonMap.Edge.DOOR_OPEN, w[4])
	assert_false(Game.map.get_entity("exit_pass").is_empty())
	assert_false(Game.map.get_entity("exit_moor").is_empty())


## Kein Weg am Wächter vorbei, auch nicht über das Wasser; und er bleibt stehen.
func test_guardians_block_the_only_way_and_stand_still() -> void:
	for spec: Array in [["pass_1", "trolls_pass"], ["moor_1", "choker_moor"]]:
		var m := MapLoader.load_map(spec[0])
		var e := m.get_entity(spec[1])
		assert_eq(e["props"]["move"], "static")
		assert_true(e["props"]["blocks"])
		var at := Vector2i(int(e["x"]), int(e["y"]))
		var open := 0
		for d in 4:
			open += 0 if m.is_solid(at + Dir.vec(d)) else 1
		assert_eq(open, 2, "%s: genau davor und dahinter offen" % spec[0])


func test_fleeing_works_most_of_the_time() -> void:
	for level: int in [1, 5]:
		_level_up(level)
		for group: String in GROUPS:
			assert_false(bool(CombatData.group(group).get("no_flee", false)))
			var foes: Array = []
			for m: Dictionary in CombatData.group(group)["monsters"]:
				for i in int(m["count"]):
					foes.append(CombatUnit.from_monster(CombatData.monster(m["id"]), str(i), "g"))
			var party: Array = Party.members.map(
				func(c: Character) -> CombatUnit: return CombatUnit.from_character(c)
			)
			assert_gte(CombatRules.flee_chance(party, foes, false), 70, group)


## Gute Ausrüstung angenommen: um Velmor herum (Stufe 7) keine Chance, später schon.
func test_far_too_strong_before_velmor_but_not_forever() -> void:
	for group: String in GROUPS:
		assert_eq(_wins(group, 7, 6), 0, "Stufe 7 " + group)
		assert_gte(_wins(group, 14, 6), 4, "Stufe 14 " + group)
