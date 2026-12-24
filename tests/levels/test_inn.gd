extends GutTest
## Spielstart im Zimmer (docs/story.md): Fundstücke, Weg nach draußen, alte Spielstände.

var objects: DungeonObjects


func before_each() -> void:
	Game.reset()
	Research.reset()
	Party.start_new_party(CharacterGenerator.build_preset("classic"))
	objects = DungeonObjects.new()
	add_child_autofree(objects)
	objects.ambience.fade_enabled = false
	Game.mode = Game.Mode.EXPLORE
	Game.load_map("inn_1")


func after_each() -> void:
	Party.reset()
	Game.reset()
	Research.reset()


func test_room_is_lit_and_safe() -> void:
	assert_false(Survival.is_dark_map(), "keine Fackel im Zimmer")
	assert_true(objects.can_rest_here())


func test_room_is_silent_and_plain() -> void:
	var t := BiomeTheme.load_biome(Game.map.biome)
	assert_eq(t.id, "inn")
	assert_null(t.pillar, "keine Kellersäulen im Zimmer")
	assert_eq(objects.ambience.current_music, "")
	assert_eq(objects.ambience.current_ambient, "")


func test_note_names_the_next_step() -> void:
	Events.interact_requested.emit(Vector2i(3, 2), Dir.N)
	assert_string_contains(objects.last_messages[-1], "Tor im Wald")
	assert_true(Research.has_find("inn_note"))


func test_guestbook_shows_the_real_names() -> void:
	Game.mover.place(Vector2i(3, 4), Dir.E)
	Events.interact_requested.emit(Vector2i(4, 4), Dir.E)
	for c in Party.members:
		assert_string_contains(objects.last_messages[-1], c.display_name)
	assert_false("{" in objects.last_messages[-1])
	assert_true(Research.has_find("inn_guestbook"))


func test_any_bed_is_the_same_find() -> void:
	Events.entity_examined.emit("inn_bed_6")
	assert_true(Research.has_find("inn_beds"))


func test_door_leads_into_the_town() -> void:
	Game.mover.place(Vector2i(3, 4), Dir.S)
	Events.interact_requested.emit(Vector2i(3, 5), Dir.S)
	assert_true(Game.mover.step(Dir.S), "Tür ist nicht verschlossen")
	watch_signals(Events)
	Game.mover.step(Dir.S)
	assert_signal_emitted_with_parameters(
		Events, "map_change_requested", ["town_1", Vector2i(6, 11), Dir.E]
	)


func test_only_a_threshold_is_left_outside() -> void:
	Game.load_map("forest_1", Vector2i(3, 20), Dir.S)
	Events.interact_requested.emit(Vector2i(3, 21), Dir.S)
	assert_true(Research.has_find("threshold"))
	for map_id: String in ["forest_1", "town_1"]:
		Game.load_map(map_id)
		for e: Dictionary in Game.map.entities:
			assert_ne(str(e.get("props", {}).get("target_map", "")), "inn_1", "kein Weg zurück")


func test_home_is_the_town() -> void:
	assert_eq(str(ProjectSettings.get_setting("game/start_map")), "forest_1")
	watch_signals(Events)
	SpellUtility.teleport({"mode": "home"}, {})
	assert_signal_emitted_with_parameters(
		Events, "map_change_requested", ["town_1", Vector2i(-1, -1), -1]
	)
