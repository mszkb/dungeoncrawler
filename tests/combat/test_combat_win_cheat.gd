extends GutTest
## Debug-Schalter „Kampf gewinnen“ (#71): nur mit Cheats, Folgen wie bei echtem Sieg.

const UI_SCENE := preload("res://scenes/combat/combat_ui.tscn")


func before_each() -> void:
	DebugTools.force_cheats(1)
	Game.reset()
	Combat.reset()
	Combat.auto_without_ui = false
	Game.mode = Game.Mode.EXPLORE


func after_each() -> void:
	if Combat.in_combat():
		Combat.engine.state = CombatEngine.State.FLED
		Combat.finish()
	Combat.reset()
	Combat.auto_without_ui = true
	DebugTools.force_cheats(-1)
	Game.reset()


func _ui() -> CombatUI:
	var ui: CombatUI = UI_SCENE.instantiate()
	add_child_autofree(ui)
	return ui


func _key() -> InputEventKey:
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_G
	ev.pressed = true
	return ev


func test_win_gives_normal_rewards_and_defeats_entity() -> void:
	watch_signals(Events)
	Combat.start_encounter({"group": "vault_boss", "source": "map", "entity_id": "boss"})
	Combat.win_now()
	assert_false(Combat.in_combat())
	assert_signal_emitted(Events, "combat_ended")
	var result: Dictionary = get_signal_parameters(Events, "combat_ended")[0]
	assert_eq(result["result"], "victory")
	assert_eq(result["entity_id"], "boss")
	assert_gt(int(result["xp"]), 0)


func test_no_effect_without_cheats() -> void:
	DebugTools.force_cheats(0)
	var ui := _ui()
	Combat.start_encounter({"group": "cellar_rats"})
	var cheat := ui.find_child("WinCheat", true, false) as CombatWinCheat
	assert_false(cheat.visible)
	cheat._unhandled_input(_key())
	assert_true(Combat.win_now().is_empty())
	assert_true(Combat.in_combat())
	assert_eq(ui.phase, CombatUI.Phase.INPUT)


func test_key_plays_victory_even_while_targeting() -> void:
	var ui := _ui()
	Combat.start_encounter({"group": "cellar_rats"})
	ui._choose(0)
	assert_eq(ui.phase, CombatUI.Phase.TARGET)
	var cheat := ui.find_child("WinCheat", true, false) as CombatWinCheat
	assert_true(cheat.visible)
	cheat._unhandled_input(_key())
	assert_eq(ui.phase, CombatUI.Phase.PLAYBACK)
	var guard := 0
	while ui.phase == CombatUI.Phase.PLAYBACK and guard < 100:
		ui._process(1.0)
		guard += 1
	assert_eq(ui.phase, CombatUI.Phase.DONE)
	assert_string_contains(ui._result_label.text, "SIEG")
	# Zweiter Druck nach dem Sieg ändert nichts
	cheat._unhandled_input(_key())
	assert_eq(ui.phase, CombatUI.Phase.DONE)
	ui._finish()
	assert_false(Combat.in_combat())
