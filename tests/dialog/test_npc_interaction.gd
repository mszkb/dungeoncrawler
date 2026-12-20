extends GutTest
## NPC-Interaktion (#47): Ansprechen vom Nachbarfeld, bedingte NPCs.

const NPC_DIALOG := {"id": "t_npc", "start": "a", "nodes": {"a": {"text": "Hallo, Fremder."}}}


func before_each() -> void:
	Game.reset()
	Dialog.reset()
	Dialog.clear_cache()
	Dialog.register_dialog(NPC_DIALOG)


func after_each() -> void:
	Dialog.reset()
	Dialog.clear_cache()
	Game.reset()


func _load_test_16() -> void:
	Game.load_map("test_16")
	Game.mode = Game.Mode.EXPLORE


func _add_npc(id: String, cell: Vector2i, props: Dictionary) -> void:
	Game.map.add_entity({"id": id, "type": "npc", "x": cell.x, "y": cell.y, "props": props})


func test_talk_to_npc_in_front() -> void:
	_load_test_16()
	Game.mover.place(Vector2i(1, 1), Dir.E)
	_add_npc("npc_t", Vector2i(2, 1), {"dialog": "t_npc", "blocks": true})
	Events.interact_requested.emit(Game.mover.front_cell(), Game.mover.facing)
	assert_true(Dialog.is_active())
	assert_eq(Dialog.current_speaker_id(), "npc_t")
	assert_eq(Game.mode, Game.Mode.DIALOG)


func test_no_talk_through_closed_door() -> void:
	_load_test_16()
	Game.mover.place(Vector2i(3, 1), Dir.E)
	assert_eq(Game.map.get_edge(Vector2i(3, 1), Dir.E), DungeonMap.Edge.DOOR)
	_add_npc("npc_t", Vector2i(4, 1), {"dialog": "t_npc"})
	Dialog._on_interact(Vector2i(4, 1), Dir.E)
	assert_false(Dialog.is_active())


func test_text_npc_without_dialog_file() -> void:
	_load_test_16()
	Game.mover.place(Vector2i(1, 1), Dir.E)
	_add_npc("npc_t", Vector2i(2, 1), {"text": "Ich sage nur das.", "name": "Bauer"})
	Dialog._on_interact(Vector2i(2, 1), Dir.E)
	assert_eq(Dialog.current_node().text, "Ich sage nur das.")
	assert_eq(Dialog.current_node().speaker, "Bauer")


func test_auto_interact_can_be_disabled() -> void:
	_load_test_16()
	Game.mover.place(Vector2i(1, 1), Dir.E)
	_add_npc("npc_t", Vector2i(2, 1), {"dialog": "t_npc"})
	Dialog.auto_interact = false
	Dialog._on_interact(Vector2i(2, 1), Dir.E)
	Dialog.auto_interact = true
	assert_false(Dialog.is_active())


func test_conditional_npcs_follow_flags() -> void:
	var m := (
		MapLoader
		. from_dict(
			{
				"id": "t_npc_map",
				"biome": "cellar",
				"start": {"x": 0, "y": 0, "facing": "E"},
				"layout": ["+-+-+-+", "|. . .|", "+-+-+-+"],
				"entities":
				[
					{
						"id": "npc_a",
						"type": "npc",
						"x": 1,
						"y": 0,
						"props": {"dialog": "t_npc", "requires_flag": "a_here"}
					},
					{
						"id": "npc_b",
						"type": "npc",
						"x": 2,
						"y": 0,
						"props": {"dialog": "t_npc", "hidden_flag": "b_gone"}
					},
				],
			}
		)
	)
	Game.map_states["t_npc_map"] = m
	watch_signals(Events)
	Game.load_map("t_npc_map")
	assert_true(Game.map.get_entity("npc_a").is_empty(), "npc_a erst mit Flag")
	assert_false(Game.map.get_entity("npc_b").is_empty())
	Game.set_flag("a_here")
	assert_false(Game.map.get_entity("npc_a").is_empty(), "npc_a erscheint")
	assert_signal_emitted_with_parameters(Events, "entity_changed", ["npc_a"])
	Game.set_flag("b_gone")
	assert_true(Game.map.get_entity("npc_b").is_empty(), "npc_b verschwindet")
	assert_true(Dialog.npc_at(Vector2i(2, 0)).is_empty())


func test_remove_entity_effect_removes_speaker() -> void:
	_load_test_16()
	_add_npc("npc_t", Vector2i(2, 1), {"dialog": "t_npc"})
	Dialog.register_dialog(
		{
			"id": "t_leave",
			"start": "a",
			"nodes": {"a": {"text": "Ich gehe.", "effects": [{"remove_entity": true}]}}
		}
	)
	Dialog.start("t_leave", "npc_t")
	assert_true(Game.map.get_entity("npc_t").is_empty())
