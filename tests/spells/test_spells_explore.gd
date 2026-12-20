extends GutTest

const MockCharacter := preload("res://tests/spells/mocks/mock_character.gd")


func before_each() -> void:
	Game.reset()
	Spells.reset()
	Spells.feedback_enabled = false
	assert_true(Game.load_map("test_16"))
	Game.mode = Game.Mode.EXPLORE


func after_each() -> void:
	Spells.reset()
	Game.reset()


func _mage(level := 7) -> Resource:
	return MockCharacter.make("anna", "mage", level)


func test_light_sets_bonus_and_expires_after_steps() -> void:
	var cleric := MockCharacter.make("bert", "cleric", 1)
	watch_signals(Events)
	var r := Spells.cast(cleric, "light")
	assert_true(r["ok"], r["log"])
	assert_eq(Game.light_bonus, 1.5)
	assert_signal_emitted_with_parameters(Events, "light_bonus_changed", [1.5])
	assert_true(Spells.has_party_effect("light"))
	for i in 119:
		Events.cell_entered.emit(Vector2i(1, 1))
	assert_eq(Spells.party_effect_steps("light"), 1)
	Events.cell_entered.emit(Vector2i(1, 1))
	assert_false(Spells.has_party_effect("light"))
	assert_eq(Game.light_bonus, 0.0)


func test_light_not_castable_in_combat() -> void:
	var cleric := MockCharacter.make("bert", "cleric", 1)
	Game.mode = Game.Mode.COMBAT
	assert_eq(Spells.cast_check(cleric, "light"), "wrong_context")


func test_stronger_light_wins() -> void:
	var mage := _mage()
	var cleric := MockCharacter.make("bert", "cleric", 1)
	Spells.cast(mage, "wisp_light")
	Spells.cast(cleric, "light")
	assert_eq(Game.light_bonus, 2.5)
	assert_eq(Spells.party_effect_steps("light"), 250)


func test_detect_reveals_secret_door_and_hidden_trap() -> void:
	Game.mover.place(Vector2i(8, 7), Dir.S)
	Game.map.add_entity(
		{"id": "trap_x", "type": "trap", "x": 7, "y": 7, "props": {"hidden": true, "damage": 5}}
	)
	assert_eq(Game.map.get_edge(Vector2i(8, 7), Dir.S), DungeonMap.Edge.SECRET)
	watch_signals(Events)
	var r := Spells.cast(_mage(), "detect_secrets")
	assert_true(r["ok"])
	assert_eq(Game.map.get_edge(Vector2i(8, 7), Dir.S), DungeonMap.Edge.DOOR)
	assert_signal_emitted(Events, "edge_changed")
	var trap := Game.map.get_entity("trap_x")
	assert_false(trap["props"]["hidden"])
	assert_true(trap["props"]["detected"])
	assert_signal_emitted_with_parameters(Events, "entity_changed", ["trap_x"])
	assert_eq(r["utility"]["secrets"], 1)
	assert_string_contains(r["log"], "Geheimtür")


func test_detect_respects_radius_and_trap_only() -> void:
	Game.mover.place(Vector2i(1, 1), Dir.E)
	var cleric := MockCharacter.make("bert", "cleric", 1)
	var r := Spells.cast(cleric, "sense_danger")
	assert_true(r["ok"])
	assert_eq(Game.map.get_edge(Vector2i(8, 7), Dir.S), DungeonMap.Edge.SECRET)
	assert_string_contains(r["log"], "Nichts Verborgenes")


func test_return_to_entrance() -> void:
	Game.mover.place(Vector2i(14, 13), Dir.N)
	var cleric := MockCharacter.make("bert", "cleric", 7)
	watch_signals(Events)
	var r := Spells.cast(cleric, "homecoming")
	assert_true(r["ok"])
	assert_signal_emitted_with_parameters(
		Events, "map_change_requested", ["test_16", Vector2i(1, 1), Dir.E]
	)
	await wait_process_frames(2)
	assert_eq(Game.mover.pos, Vector2i(1, 1))


func test_mark_and_recall() -> void:
	var mage := _mage()
	Spells.learn_spell(mage, "mark")
	Spells.learn_spell(mage, "recall")
	var fail := Spells.cast(mage, "recall")
	assert_false(fail["ok"], "ohne Anker")
	Game.mover.place(Vector2i(10, 9), Dir.W)
	assert_true(Spells.cast(mage, "mark")["ok"])
	assert_eq(Spells.get_mark()["x"], 10)
	Game.mover.place(Vector2i(1, 1), Dir.E)
	mage.mp = 20
	assert_true(Spells.cast(mage, "recall")["ok"])
	await wait_process_frames(2)
	assert_eq(Game.mover.pos, Vector2i(10, 9))
	assert_eq(Game.mover.facing, Dir.W)


func test_levitate() -> void:
	assert_false(Spells.is_levitating())
	Spells.cast(_mage(), "levitate")
	assert_true(Spells.is_levitating())
	for i in 40:
		Events.cell_entered.emit(Vector2i(1, 1))
	assert_false(Spells.is_levitating())


func test_effects_survive_save() -> void:
	Spells.cast(_mage(), "levitate")
	var data: Dictionary = JSON.parse_string(JSON.stringify(Spells.save_data()))
	Spells.reset()
	assert_false(Spells.is_levitating())
	Spells.load_data(data)
	assert_true(Spells.is_levitating())
	assert_eq(Spells.party_effect_steps("levitate"), 40)
