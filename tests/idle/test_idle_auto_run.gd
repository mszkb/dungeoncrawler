extends GutTest
## Auto-Erkundung (#59) auf test_16: Ablauf, Kämpfe, Abbruch.

const START := Vector2i(1, 1)

var _fights: Array = []


class FakeMember:
	extends RefCounted
	var level := 1
	var hp := 30
	var hp_max := 30

	func is_alive() -> bool:
		return hp > 0


class FakeParty:
	extends RefCounted
	var members: Array = [FakeMember.new(), FakeMember.new()]


func before_each() -> void:
	Idle.enabled = true  # im Spiel zurzeit ausgeblendet
	Game.reset()
	Idle.reset()
	_fights.clear()
	Game.load_map("test_16")
	Game.mode = Game.Mode.EXPLORE
	# Einige Felder "betreten": Korridor (1,1) -> (1,7) und (2..3,1).
	for y in range(1, 8):
		Game.mover.place(Vector2i(1, y), Dir.S)
	Game.mover.place(Vector2i(2, 1), Dir.E)
	Game.mover.place(Vector2i(3, 1), Dir.E)
	Game.mover.place(START, Dir.E)
	Idle.auto_run.combat_simulate = Callable()
	Idle.auto_run.party = null


func after_each() -> void:
	Idle.enabled = bool(Idle.engine.cfg("enabled", true))
	Idle.stop_auto_explore("test")
	Idle.auto_run.combat_simulate = Callable()
	Idle.auto_run.party = null
	Game.reset()
	Idle.reset()


func _run_to_end(limit: int = 500) -> void:
	var n := 0
	while Idle.is_auto_exploring() and n < limit:
		Idle.auto_run.advance()
		n += 1


func _victory(enc: Dictionary, _party: Object) -> Dictionary:
	_fights.append(enc)
	return {"result": "victory", "xp": 7, "loot": ["bone"], "entity_id": ""}


func test_locked_source_refuses() -> void:
	assert_eq(Idle.can_auto_explore(), "locked")
	assert_false(Idle.start_auto_explore())


func test_no_source_without_map() -> void:
	Game.reset()
	assert_eq(Idle.can_auto_explore(), "no_map")


func test_full_run_completes_and_returns() -> void:
	Idle.unlock_source("test_cellar")
	Idle.engine.source_defs["test_cellar"]["encounter_chance"] = 0.0
	assert_eq(Idle.can_auto_explore(), "")
	watch_signals(Idle.auto_run)
	assert_true(Idle.start_auto_explore())
	assert_eq(Game.mode, Game.Mode.IDLE)
	var gold_before: float = Idle.resources["gold"]
	_run_to_end()
	assert_false(Idle.is_auto_exploring())
	assert_eq(Game.mode, Game.Mode.EXPLORE, "Modus wiederhergestellt")
	assert_eq(Game.mover.pos, START, "zurück am Start")
	assert_signal_emitted(Idle.auto_run, "run_finished")
	var summary: Dictionary = get_signal_parameters(Idle.auto_run, "run_finished")[0]
	assert_true(summary["completed"])
	assert_eq(summary["reason"], "completed")
	assert_eq(summary["steps"], 2 * 8, "8 weitere Felder hin und zurück")
	assert_eq(Idle.engine.mastery["test_cellar"], 1)
	assert_gt(Idle.resources["gold"], gold_before)


func test_run_only_on_entered_cells() -> void:
	Idle.unlock_source("test_cellar")
	Idle.engine.source_defs["test_cellar"]["encounter_chance"] = 0.0
	Idle.start_auto_explore()
	var n := 0
	while Idle.is_auto_exploring() and n < 500:
		Idle.auto_run.advance()
		assert_eq(Game.map.get_explored(Game.mover.pos), 2)
		n += 1


func test_input_aborts() -> void:
	Idle.unlock_source("test_cellar")
	Idle.start_auto_explore()
	Idle.auto_run.advance()
	var ev := InputEventKey.new()
	ev.pressed = true
	ev.keycode = KEY_W
	Idle.auto_run._input(ev)
	assert_false(Idle.is_auto_exploring())
	assert_eq(Game.mode, Game.Mode.EXPLORE)


func test_external_encounter_aborts() -> void:
	Idle.unlock_source("test_cellar")
	Idle.start_auto_explore()
	Events.encounter_triggered.emit({"group": "x", "source": "map"})
	assert_false(Idle.is_auto_exploring())


func test_random_fights_use_simulate() -> void:
	Idle.unlock_source("test_cellar")
	Idle.engine.source_defs["test_cellar"]["encounter_chance"] = 1.0
	Idle.auto_run.combat_simulate = _victory
	watch_signals(Idle.auto_run)
	Idle.start_auto_explore()
	var xp_before: float = Idle.resources["xp"]
	_run_to_end()
	var summary: Dictionary = get_signal_parameters(Idle.auto_run, "run_finished")[0]
	assert_true(summary["completed"])
	assert_eq(summary["fights"], summary["steps"])
	assert_eq(_fights[0]["source"], "idle")
	assert_eq(_fights[0]["group"], "cellar_rats")
	assert_eq((summary["loot"] as Array).size(), summary["steps"])
	assert_gt(Idle.resources["xp"], xp_before + 7.0 * summary["steps"] - 0.001)


func test_monster_spawn_triggers_fight_and_defeat_aborts() -> void:
	Game.map.add_entity(
		{"id": "rats", "type": "monster_spawn", "x": 1, "y": 3, "props": {"group": "g1"}}
	)
	Idle.unlock_source("test_cellar")
	Idle.engine.source_defs["test_cellar"]["encounter_chance"] = 0.0
	Idle.auto_run.combat_simulate = func(enc: Dictionary, _p: Object) -> Dictionary:
		_fights.append(enc)
		return {"result": "defeat", "xp": 0, "loot": [], "entity_id": enc.get("entity_id", "")}
	watch_signals(Idle.auto_run)
	Idle.start_auto_explore()
	_run_to_end()
	var summary: Dictionary = get_signal_parameters(Idle.auto_run, "run_finished")[0]
	assert_false(summary["completed"])
	assert_eq(summary["reason"], "defeat")
	assert_eq(_fights.size(), 1)
	assert_eq(_fights[0]["entity_id"], "rats")
	assert_eq(_fights[0]["group"], "g1")
	assert_false(Idle.engine.mastery.has("test_cellar"))


func test_retreat_on_low_hp() -> void:
	var party := FakeParty.new()
	Idle.auto_run.party = party
	Idle.unlock_source("test_cellar")
	Idle.engine.source_defs["test_cellar"]["encounter_chance"] = 1.0
	Idle.auto_run.combat_simulate = func(_e: Dictionary, p: Object) -> Dictionary:
		for m: FakeMember in p.members:
			m.hp = 5
		return {"result": "victory", "xp": 1, "loot": []}
	watch_signals(Idle.auto_run)
	Idle.start_auto_explore()
	_run_to_end()
	var summary: Dictionary = get_signal_parameters(Idle.auto_run, "run_finished")[0]
	assert_eq(summary["reason"], "retreat")


func test_mock_combat_format() -> void:
	var r := IdleCombatMock.simulate({"group": "g", "entity_id": "e1"}, null)
	assert_eq(r["result"], "victory")
	assert_true(r.has("xp") and r.has("loot") and r.has("entity_id"))
	var weak := FakeParty.new()
	for m: FakeMember in weak.members:
		m.hp = 0
	assert_eq(IdleCombatMock.simulate({"power": 10}, weak)["result"], "defeat")
	assert_almost_eq(IdleCombatMock.party_hp_ratio(weak), 0.0, 0.0001)
	assert_almost_eq(IdleCombatMock.party_hp_ratio(null), 1.0, 0.0001)


func test_timed_steps_without_tween() -> void:
	Idle.unlock_source("test_cellar")
	Idle.engine.source_defs["test_cellar"]["encounter_chance"] = 0.0
	Idle.start_auto_explore()
	var pos := Game.mover.pos
	var facing := Game.mover.facing
	Idle.auto_run._process(Idle.auto_run.step_interval * 0.5)
	assert_eq([Game.mover.pos, Game.mover.facing], [pos, facing], "vor Takt keine Aktion")
	Idle.auto_run._process(Idle.auto_run.step_interval * 0.6)
	assert_ne([Game.mover.pos, Game.mover.facing], [pos, facing], "Aktion sofort ausgeführt")
