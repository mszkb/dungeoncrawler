extends GutTest
## Interaktive Objekte (#55): Türen/Schlüssel, Hebel, Gitter, Platten, Sequenzen,
## Truhen, Fallen, Geheimtüren, Illusionen, Teleporter, Gegenstände, Savegame.

const MockParty := preload("res://tests/levels/mocks/mock_party.gd")
const MockCharacter := preload("res://tests/levels/mocks/mock_character.gd")

const MAP := {
	"id": "obj_test",
	"biome": "cellar",
	"width": 6,
	"height": 3,
	"start": {"x": 0, "y": 0, "facing": "E"},
	"layout":
	[
		"+-+-+-+-+-+-+",
		"|. .D. .S. .|",
		"+ +-+G+-+-+ +",
		"|. . . . . .|",
		"+ +-+-+-+-+ +",
		"|. .S. . . .|",
		"+-+-+-+-+-+-+",
	],
	"entities":
	[
		{
			"id": "door_a",
			"type": "door",
			"x": 1,
			"y": 0,
			"facing": "E",
			"props": {"locked": true, "key": "test_key"}
		},
		{"id": "gate_a", "type": "gate", "x": 2, "y": 0, "facing": "S"},
		{
			"id": "lever_a",
			"type": "lever",
			"x": 0,
			"y": 1,
			"facing": "W",
			"props":
			{"targets": ["gate_a"], "wall_sprite": "res://a.png", "sprite_on": "res://b.png"}
		},
		{"id": "secret_a", "type": "secret", "x": 3, "y": 0, "facing": "E", "props": {}},
		{"id": "illusion_a", "type": "illusion", "x": 1, "y": 2, "facing": "E"},
		{
			"id": "trap_a",
			"type": "trap",
			"x": 4,
			"y": 1,
			"props": {"kind": "spikes", "damage": 3, "hidden": true}
		},
		{
			"id": "tele_a",
			"type": "teleporter",
			"x": 5,
			"y": 1,
			"props": {"target_x": 0, "target_y": 2, "target_facing": "N"}
		},
		{"id": "item_a", "type": "item", "x": 3, "y": 2, "props": {"item": "herb"}},
		{
			"id": "plate_a",
			"type": "plate",
			"x": 4,
			"y": 2,
			"props": {"targets": ["flag:plate_down"], "once": true}
		},
		{
			"id": "chest_a",
			"type": "chest",
			"x": 5,
			"y": 2,
			"props":
			{"blocks": true, "loot": ["gold:10", "test_key"], "trap": {"kind": "gas", "damage": 2}}
		},
	],
}

var objs: DungeonObjects
var party: RefCounted
var hero: RefCounted
var rogue: RefCounted


func before_each() -> void:
	Game.reset()
	Game.mode = Game.Mode.EXPLORE
	var m := MapLoader.from_dict(MAP.duplicate(true))
	assert_eq(MapLoader.last_errors.size(), 0, str(MapLoader.last_errors))
	Game.map = m
	Game.mover.map = m
	Game.mover.place(Vector2i(0, 0), Dir.E)
	objs = DungeonObjects.new()
	add_child_autofree(objs)
	objs.ambience.fade_enabled = false
	party = MockParty.new()
	hero = MockCharacter.new("Hilda", "warrior", 0)
	rogue = MockCharacter.new("Rufus", "rogue", 1)
	party.members = [hero, rogue]
	objs.party.party_override = party
	Game.rng.seed = 1


func after_each() -> void:
	Game.reset()


func _face(pos: Vector2i, facing: int) -> void:
	Game.mover.place(pos, facing)


func _interact() -> void:
	Events.interact_requested.emit(Game.mover.front_cell(), Game.mover.facing)


func _step_onto(pos: Vector2i) -> void:
	# wie GridMover: Position setzen, dann Signale wie bei einem Schritt
	Game.mover.pos = pos
	Events.player_moved.emit(pos, Game.mover.facing)
	Events.cell_entered.emit(pos)


func test_locked_door_needs_key() -> void:
	_face(Vector2i(1, 0), Dir.E)
	_interact()
	assert_eq(Game.map.get_edge(Vector2i(1, 0), Dir.E), DungeonMap.Edge.DOOR)
	assert_string_contains(objs.last_messages[-1], "verschlossen")
	party.inventory.add_item("test_key")
	_interact()
	assert_eq(Game.map.get_edge(Vector2i(1, 0), Dir.E), DungeonMap.Edge.DOOR_OPEN)
	assert_false(Game.map.get_entity("door_a")["props"]["locked"])
	# schließen
	_interact()
	assert_eq(Game.map.get_edge(Vector2i(1, 0), Dir.E), DungeonMap.Edge.DOOR)


func test_door_key_from_fallback_inventory() -> void:
	objs.party.party_override = null  # Party-Autoload ist (noch) ein Stub
	objs.party.add_item("test_key")
	assert_true(objs.party.has_item("test_key"))
	_face(Vector2i(1, 0), Dir.E)
	_interact()
	assert_eq(Game.map.get_edge(Vector2i(1, 0), Dir.E), DungeonMap.Edge.DOOR_OPEN)


func test_multi_key_door() -> void:
	Game.map.get_entity("door_a")["props"]["key"] = ["a", "b"]
	party.inventory.add_item("a")
	_face(Vector2i(1, 0), Dir.E)
	_interact()
	assert_eq(Game.map.get_edge(Vector2i(1, 0), Dir.E), DungeonMap.Edge.DOOR)
	assert_string_contains(objs.last_messages[-1], "1 Schlüssel")
	party.inventory.add_item("b")
	_interact()
	assert_eq(Game.map.get_edge(Vector2i(1, 0), Dir.E), DungeonMap.Edge.DOOR_OPEN)


func test_lever_toggles_gate_and_sprite() -> void:
	watch_signals(Events)
	_face(Vector2i(0, 1), Dir.W)
	_interact()
	assert_eq(Game.map.get_edge(Vector2i(2, 0), Dir.S), DungeonMap.Edge.OPEN)
	assert_signal_emitted(Events, "edge_changed")
	assert_signal_emitted_with_parameters(Events, "entity_changed", ["lever_a"], 0)
	var lever := Game.map.get_entity("lever_a")
	assert_eq(lever["props"]["wall_sprite"], "res://b.png")
	_interact()
	assert_eq(Game.map.get_edge(Vector2i(2, 0), Dir.S), DungeonMap.Edge.GRATE)
	assert_eq(lever["props"]["wall_sprite"], "res://a.png")


func test_once_lever() -> void:
	Game.map.get_entity("lever_a")["props"]["once"] = true
	_face(Vector2i(0, 1), Dir.W)
	_interact()
	_interact()
	assert_eq(Game.map.get_edge(Vector2i(2, 0), Dir.S), DungeonMap.Edge.OPEN)


func test_grate_cannot_be_opened_by_hand() -> void:
	_face(Vector2i(2, 1), Dir.N)
	_interact()
	assert_eq(Game.map.get_edge(Vector2i(2, 1), Dir.N), DungeonMap.Edge.GRATE)
	assert_string_contains(objs.last_messages[-1], "Gitter")


func test_search_reveals_secret_door() -> void:
	_face(Vector2i(3, 0), Dir.E)
	assert_false(Game.mover.can_step(Dir.E))
	_interact()
	assert_eq(Game.map.get_edge(Vector2i(3, 0), Dir.E), DungeonMap.Edge.OPEN)
	assert_true(Game.mover.can_step(Dir.E))


func test_switch_only_secret_not_searchable() -> void:
	Game.map.get_entity("secret_a")["props"]["reveal"] = "switch"
	_face(Vector2i(3, 0), Dir.E)
	_interact()
	assert_eq(Game.map.get_edge(Vector2i(3, 0), Dir.E), DungeonMap.Edge.SECRET)
	objs.apply_target("secret_a", "open")
	assert_eq(Game.map.get_edge(Vector2i(3, 0), Dir.E), DungeonMap.Edge.OPEN)


func test_wall_button_reveals_secret() -> void:
	Game.map.get_entity("secret_a")["props"]["reveal"] = "switch"
	Game.map.add_entity(
		{
			"id": "btn",
			"type": "secret",
			"x": 2,
			"y": 0,
			"facing": Dir.N,
			"props": {"edge": [3, 0, "E"], "reveal": "button"}
		}
	)
	_face(Vector2i(2, 0), Dir.N)
	_interact()
	assert_eq(Game.map.get_edge(Vector2i(3, 0), Dir.E), DungeonMap.Edge.OPEN)


func test_illusion_wall_walk_through() -> void:
	_face(Vector2i(1, 2), Dir.E)
	assert_false(Game.mover.step(Dir.E))
	assert_eq(Game.mover.pos, Vector2i(2, 2))
	assert_eq(Game.map.get_edge(Vector2i(1, 2), Dir.E), DungeonMap.Edge.OPEN)


func test_chest_gives_loot_and_springs_trap() -> void:
	_face(Vector2i(4, 2), Dir.E)
	_interact()
	assert_eq(party.gold, 10)
	assert_eq(party.inventory.count("test_key"), 1)
	assert_lt(hero.hp, 20, "Gasfalle trifft die Party")
	assert_true(hero.status.has("poison"))
	var chest := Game.map.get_entity("chest_a")
	assert_true(chest["props"]["opened"])
	_interact()
	assert_eq(party.gold, 10, "kein doppelter Loot")


func test_locked_chest_lockpick_by_rogue() -> void:
	var chest := Game.map.get_entity("chest_a")
	chest["props"]["locked"] = true
	chest["props"]["difficulty"] = -20  # garantiert
	_face(Vector2i(4, 2), Dir.E)
	_interact()
	assert_true(chest["props"].get("opened", false))
	assert_string_contains("\n".join(objs.last_messages), "Rufus knackt")


func test_hidden_trap_triggers_once() -> void:
	_step_onto(Vector2i(4, 1))
	assert_eq(hero.hp, 17)
	assert_eq(rogue.hp, 20, "Dornen treffen die vordere Reihe")
	var trap := Game.map.get_entity("trap_a")
	assert_false(trap["props"]["hidden"])
	_step_onto(Vector2i(4, 1))
	assert_eq(hero.hp, 17)


func test_disarm_visible_trap() -> void:
	var trap := Game.map.get_entity("trap_a")
	trap["props"]["hidden"] = false
	trap["props"]["difficulty"] = -20
	_face(Vector2i(4, 0), Dir.S)
	# Kante (4,0)S ist Wand -> von der Seite aus (3,1) Richtung Osten
	_face(Vector2i(3, 1), Dir.E)
	_interact()
	assert_false(trap["props"]["armed"])
	_step_onto(Vector2i(4, 1))
	assert_eq(hero.hp, 20)


func test_disarm_without_skill() -> void:
	party.members = [hero]
	var trap := Game.map.get_entity("trap_a")
	trap["props"]["hidden"] = false
	assert_false(objs.try_disarm(trap))
	assert_string_contains(objs.last_messages[-1], "Niemand")


func test_perception_detects_hidden_trap() -> void:
	rogue.skills = {"perception": 50}
	_face(Vector2i(2, 1), Dir.E)
	Events.player_moved.emit(Game.mover.pos, Game.mover.facing)
	assert_false(Game.map.get_entity("trap_a")["props"]["hidden"])


func test_teleporter_requests_map_change() -> void:
	watch_signals(Events)
	_step_onto(Vector2i(5, 1))
	assert_signal_emitted_with_parameters(
		Events, "map_change_requested", ["obj_test", Vector2i(0, 2), Dir.N]
	)
	# Game.load_map läuft deferred – abwarten, damit es nicht in den nächsten Test fällt
	await wait_process_frames(2)
	assert_eq(Game.mover.pos, Vector2i(0, 2))


func test_inactive_teleporter_and_activation() -> void:
	watch_signals(Events)
	Game.map.get_entity("tele_a")["props"]["active"] = false
	_step_onto(Vector2i(5, 1))
	assert_signal_not_emitted(Events, "map_change_requested")
	objs.apply_target("tele_a", "toggle")
	_step_onto(Vector2i(5, 1))
	assert_signal_emitted(Events, "map_change_requested")
	await wait_process_frames(2)


func test_item_pickup_on_step() -> void:
	watch_signals(Events)
	_step_onto(Vector2i(3, 2))
	assert_eq(party.inventory.count("herb"), 1)
	assert_true(Game.map.get_entity("item_a").is_empty())
	assert_signal_emitted_with_parameters(Events, "item_picked_up", ["herb", 1])


func test_plate_sets_flag_once() -> void:
	_step_onto(Vector2i(4, 2))
	assert_true(Game.get_flag("plate_down"))
	Game.set_flag("plate_down", false)
	_step_onto(Vector2i(3, 2))
	_step_onto(Vector2i(4, 2))
	assert_false(Game.get_flag("plate_down"))


func test_momentary_plate_releases() -> void:
	var plate := Game.map.get_entity("plate_a")
	plate["props"] = {"targets": ["gate_a"], "momentary": true}
	_step_onto(Vector2i(4, 2))
	assert_eq(Game.map.get_edge(Vector2i(2, 0), Dir.S), DungeonMap.Edge.OPEN)
	_step_onto(Vector2i(3, 2))
	assert_eq(Game.map.get_edge(Vector2i(2, 0), Dir.S), DungeonMap.Edge.GRATE)


func test_sequence_order() -> void:
	var m := Game.map
	for i in 3:
		m.add_entity(
			{
				"id": "s%d" % i,
				"type": "switch",
				"x": 5,
				"y": 0,
				"facing": Dir.N,
				"props": {"sequence": "seq"}
			}
		)
	m.add_entity(
		{
			"id": "seq",
			"type": "sequence",
			"x": 5,
			"y": 0,
			"props": {"order": ["s1", "s2", "s0"], "targets": ["gate_a"]}
		}
	)
	objs.activate_switch(m.get_entity("s1"))
	objs.activate_switch(m.get_entity("s0"))  # falsch -> zurückgesetzt
	assert_eq(m.get_entity("seq")["props"]["progress"], [])
	objs.activate_switch(m.get_entity("s1"))
	objs.activate_switch(m.get_entity("s2"))
	assert_eq(m.get_edge(Vector2i(2, 0), Dir.S), DungeonMap.Edge.GRATE)
	objs.activate_switch(m.get_entity("s0"))
	assert_eq(m.get_edge(Vector2i(2, 0), Dir.S), DungeonMap.Edge.OPEN)
	assert_true(m.get_entity("seq")["props"]["solved"])


func test_trigger_once_with_dialog_and_flag() -> void:
	watch_signals(Events)
	Game.map.add_entity(
		{
			"id": "tr",
			"type": "trigger",
			"x": 2,
			"y": 1,
			"props": {"text": "Hallo", "set_flag": "met", "dialog": "intro", "speaker": "x"}
		}
	)
	_step_onto(Vector2i(2, 1))
	assert_true(Game.get_flag("met"))
	assert_signal_emitted_with_parameters(Events, "dialog_requested", ["intro", "x"])
	assert_signal_emit_count(Events, "dialog_requested", 1)
	_step_onto(Vector2i(2, 1))
	assert_signal_emit_count(Events, "dialog_requested", 1)


func test_safe_zone() -> void:
	Game.map.add_entity(
		{"id": "sz", "type": "safe_zone", "x": 0, "y": 0, "props": {"w": 2, "h": 1}}
	)
	assert_true(objs.can_rest_here())
	_face(Vector2i(3, 1), Dir.E)
	assert_false(objs.can_rest_here())


func test_map_state_persists_in_savegame() -> void:
	party.inventory.add_item("test_key")
	_face(Vector2i(1, 0), Dir.E)
	_interact()
	_step_onto(Vector2i(3, 2))
	var data: Dictionary = Game.save_data()
	var states: Dictionary = data["maps"]
	assert_true(states.has("obj_test"))
	var ents: Array = states["obj_test"]["entities"]
	assert_false(ents.any(func(e: Dictionary) -> bool: return e["id"] == "item_a"))
	var door: Dictionary = ents.filter(func(e: Dictionary) -> bool: return e["id"] == "door_a")[0]
	assert_false(door["props"]["locked"])


func test_fallback_inventory_save_roundtrip() -> void:
	objs.party.party_override = null
	objs.party.add_item("rusty", 2)
	var d := objs.save_data()
	objs.party.fallback_items.clear()
	objs.load_data(JSON.parse_string(JSON.stringify(d)))
	assert_eq(objs.party.count("rusty"), 2)


## Party mit der echten v1-Schnittstelle (skill_check, pick_up) statt Fallback.
class SkillParty:
	extends RefCounted
	var members: Array = []
	var inventory: RefCounted
	var gold := 0
	var success := true
	var checks: Array = []
	var picked: Array = []

	func skill_check(skill_id: String, difficulty: int, _rng: RandomNumberGenerator) -> Dictionary:
		checks.append([skill_id, difficulty])
		return {"success": success, "character": members[0], "chance": 50}

	func pick_up(item_id: String, n: int) -> void:
		picked.append([item_id, n])


func _skill_party() -> SkillParty:
	var sp := SkillParty.new()
	sp.members = [hero]
	sp.inventory = party.inventory
	objs.party.party_override = sp
	return sp


func test_uses_party_skill_check_for_disarm() -> void:
	var sp := _skill_party()
	var trap := Game.map.get_entity("trap_a")
	trap["props"]["hidden"] = false
	trap["props"]["difficulty"] = 3
	assert_true(objs.try_disarm(trap))
	assert_eq(sp.checks[0], ["disarm_traps", 30])
	assert_false(trap["props"]["armed"])


func test_uses_party_pick_up_for_loot() -> void:
	var sp := _skill_party()
	_face(Vector2i(4, 2), Dir.E)
	_interact()
	assert_eq(sp.picked, [["gold", 10], ["test_key", 1]])


func test_lockpick_via_skill_check() -> void:
	var sp := _skill_party()
	sp.success = false
	var chest := Game.map.get_entity("chest_a")
	chest["props"]["locked"] = true
	_face(Vector2i(4, 2), Dir.E)
	_interact()
	assert_eq(sp.checks[0][0], "pick_locks")
	assert_false(chest["props"].get("opened", false))


func test_stairs_clear_area_flag() -> void:
	Game.map.get_entity("tele_a")["props"]["clears_area"] = true
	_step_onto(Vector2i(5, 1))
	assert_true(Game.get_flag("area_cleared_obj_test"))
	await wait_process_frames(2)


func test_clear_on_flag() -> void:
	Game.map.meta["clear_on_flag"] = "boss_down"
	Game.set_flag("boss_down", true)
	assert_true(Game.get_flag("area_cleared_obj_test"))


func test_levitation_skips_floor_traps_and_plates() -> void:
	var spells := get_node("/root/Spells")
	SpellUtility.levitate({"steps": 50}, spells.get("_state"))
	assert_true(objs.is_levitating())
	_step_onto(Vector2i(4, 1))
	assert_eq(hero.hp, 20, "über die Dornenfalle geschwebt")
	_step_onto(Vector2i(4, 2))
	assert_false(Game.get_flag("plate_down"), "Platte nicht ausgelöst")
	spells.call("clear_party_effects")
