extends GutTest
## Autoload Combat: Start über Events, Modus, combat_ended-Format, Simulation, Savegame.

var _ended: Array = []
var _started: Array = []


func before_each() -> void:
	Game.reset()
	Combat.reset()
	Combat.auto_without_ui = false
	Combat.presenter = null
	Game.mode = Game.Mode.EXPLORE
	_ended.clear()
	_started.clear()
	Events.combat_ended.connect(_on_ended)
	Events.combat_started.connect(_on_started)


func after_each() -> void:
	Events.combat_ended.disconnect(_on_ended)
	Events.combat_started.disconnect(_on_started)
	Combat.reset()
	Combat.auto_without_ui = true
	Game.reset()


func _on_ended(r: Dictionary) -> void:
	_ended.append(r)


func _on_started(e: Dictionary) -> void:
	_started.append(e)


func test_encounter_triggered_starts_combat() -> void:
	Events.encounter_triggered.emit({"group": "cellar_rats", "source": "map", "entity_id": "x"})
	assert_true(Combat.in_combat())
	assert_eq(Game.mode, Game.Mode.COMBAT)
	assert_true(Game.is_input_blocked())
	assert_eq(_started.size(), 1)
	assert_false(_started[0]["enemies"].is_empty())
	assert_false(Combat.start_encounter({"group": "cellar_rats"}), "kein zweiter Kampf parallel")


func test_unknown_group_does_not_start() -> void:
	assert_false(Combat.start_encounter({"group": "does_not_exist"}))
	assert_false(Combat.in_combat())
	assert_eq(Game.mode, Game.Mode.EXPLORE)


func test_full_combat_without_presenter_ends_and_restores_mode() -> void:
	Combat.start_encounter({"group": "cellar_rats", "source": "random", "entity_id": "zone"})
	var guard := 0
	while Combat.in_combat() and guard < 100:
		Combat.resolve_round()
		guard += 1
	assert_false(Combat.in_combat())
	assert_eq(_ended.size(), 1)
	var r: Dictionary = _ended[0]
	assert_true(r["result"] in ["victory", "defeat", "fled"])
	for key in ["result", "xp", "loot", "entity_id"]:
		assert_true(r.has(key))
	assert_eq(r["entity_id"], "zone")
	assert_false(Game.is_input_blocked())
	if r["result"] == "victory":
		assert_eq(Game.mode, Game.Mode.EXPLORE)


func test_presenter_controls_finish() -> void:
	Combat.presenter = self
	Combat.start_encounter({"group": "cellar_rats"})
	var guard := 0
	while not Combat.engine.is_over() and guard < 100:
		Combat.resolve_round()
		guard += 1
	assert_true(Combat.in_combat(), "mit Presenter wartet Combat auf finish()")
	Combat.finish()
	assert_false(Combat.in_combat())
	assert_eq(_ended.size(), 1)


func test_victory_over_map_entity_removes_it() -> void:
	var m := (
		MapLoader
		. from_dict(
			{
				"id": "cmb",
				"biome": "cellar",
				"width": 3,
				"height": 1,
				"layout": ["+-+-+-+", "|. . .|", "+-+-+-+"],
				"start": {"x": 0, "y": 0, "facing": "E"},
				"entities":
				[
					{
						"id": "rat_spawn",
						"type": "monster_spawn",
						"x": 2,
						"y": 0,
						"props": {"group": "cellar_rats"}
					}
				],
			}
		)
	)
	Game.map = m
	Game.mover.map = m
	Game.mover.place(Vector2i(0, 0), Dir.E)
	Combat.director.setup_map(m)
	assert_true(Game.mover.block_reason(Dir.E).is_empty())
	Game.mover.place(Vector2i(1, 0), Dir.E)
	assert_eq(Game.mover.block_reason(Dir.E), "blocker", "Gegner blockiert")
	Combat.start_encounter({"group": "cellar_rats", "source": "map", "entity_id": "rat_spawn"})
	# Sieg erzwingen
	for u in Combat.engine.enemies:
		u.take_damage(9999)
	Combat.engine.set_command(Combat.engine.units_needing_commands()[0].id, {"action": "defend"})
	Combat.resolve_round()
	assert_eq(_ended[0]["result"], "victory")
	assert_true(m.get_entity("rat_spawn").is_empty())
	assert_true(Game.mover.block_reason(Dir.E).is_empty())


func test_simulate_returns_result_without_events() -> void:
	var party := CombatMockCharacter.default_party()
	var r := Combat.simulate(
		{"group": "cellar_rats"}, party, {"seed": 3, "inventory": CombatMockInventory.starter()}
	)
	assert_eq(r["result"], "victory")
	assert_gt(r["xp"], 0)
	assert_eq(r["source"], "idle")
	assert_eq(_started.size(), 0, "Simulation emittiert keine Kampf-Events")
	assert_false(Combat.in_combat())
	assert_eq(party[0].xp, 0, "ohne apply_rewards keine XP")
	var r2 := Combat.simulate("cellar_rats", party, {"seed": 3, "apply_rewards": true})
	assert_eq(r2["result"], "victory")
	assert_gt(party[0].xp, 0)


func test_simulate_is_deterministic() -> void:
	var a := Combat.simulate("forest_wolves", CombatMockCharacter.default_party(), {"seed": 11})
	var b := Combat.simulate("forest_wolves", CombatMockCharacter.default_party(), {"seed": 11})
	assert_eq(a, b)


func test_auto_rules_api() -> void:
	var party := Combat.party_members()
	var mage: Object = party[2]
	assert_eq(Combat.get_auto_rules(mage), CombatData.presets()["mage"]["rules"])
	Combat.set_auto_rules(str(mage.id), "defensive")
	assert_eq(Combat.get_auto_rules(mage), CombatData.presets()["defensive"]["rules"])
	var custom := [{"when": "always", "do": "defend"}]
	Combat.set_auto_rules(str(mage.id), custom)
	assert_eq(Combat.get_auto_rules(mage), custom)
	assert_gte(Combat.list_presets().size(), 6)


func test_save_roundtrip() -> void:
	Combat.set_auto_rules("hero_1", "warrior")
	Combat.director.defeated = {"m1": ["e1"]}
	var data := Combat.save_data()
	Combat.reset()
	Combat.load_data(data)
	assert_eq(Combat.director.defeated, {"m1": ["e1"]})
	assert_eq(Combat.save_data()["auto_rules"], {"hero_1": "warrior"})


func test_revive() -> void:
	var c := CombatMockCharacter.create("x", "X", "warrior", 0, {})
	CombatUnit.from_character(c).take_damage(9999)
	assert_true(Combat.revive(c, 4))
	assert_eq(c.hp, 4)


func test_simulate_batch_aggregates_and_stops_on_defeat() -> void:
	var party := CombatMockCharacter.default_party()
	var rep := Combat.simulate_batch("cellar_random", 3, party, {"seed": 5})
	assert_eq(rep["fights"], rep["results"].size())
	assert_eq(rep["victories"] + rep["defeats"] + rep["fled"], rep["fights"])
	assert_gt(rep["fights"], 0)
	var weak := [CombatMockCharacter.create("w", "W", "warrior", 0, {"con": 1, "str": 1})]
	var rep2 := Combat.simulate_batch("vault_boss_lich", 5, weak, {"seed": 1})
	assert_eq(rep2["defeats"], 1)
	assert_eq(rep2["fights"], 1, "Abbruch nach Niederlage")


func test_simulate_is_fast_enough_for_idle() -> void:
	var t0 := Time.get_ticks_msec()
	for i in 50:
		Combat.simulate("forest_bandits", CombatMockCharacter.default_party(), {"seed": i})
	var ms := Time.get_ticks_msec() - t0
	assert_lt(ms, 5000, "50 Simulationen in %d ms" % ms)
	gut.p("50 Simulationen: %d ms" % ms)
