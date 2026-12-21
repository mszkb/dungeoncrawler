extends GutTest
## Kampf-UI (#38) headless: Einblenden, Befehlsmenü, Abspielen, Abschluss.

const UI_SCENE := preload("res://scenes/combat/combat_ui.tscn")

var ui: CombatUI


func before_each() -> void:
	Game.reset()
	Combat.reset()
	Combat.auto_without_ui = false
	Game.mode = Game.Mode.EXPLORE
	ui = UI_SCENE.instantiate()
	add_child_autofree(ui)


func after_each() -> void:
	if Combat.in_combat():
		Combat.engine.state = CombatEngine.State.FLED
		Combat.finish()
	Combat.reset()
	Combat.auto_without_ui = true
	Game.reset()


func test_hidden_until_combat() -> void:
	assert_false(ui.visible)
	assert_eq(ui.phase, CombatUI.Phase.HIDDEN)


func test_combat_started_shows_ui_and_menu() -> void:
	Combat.start_encounter({"group": "cellar_rats", "source": "map", "entity_id": "x"})
	assert_true(ui.visible)
	assert_eq(Combat.presenter, ui)
	assert_eq(ui.phase, CombatUI.Phase.INPUT)
	assert_eq(ui._menu_items.size(), 6)
	assert_eq(ui._enemy_nodes.size(), Combat.engine.enemies.size())
	assert_eq(ui._party_nodes.size(), Combat.engine.party.size())


func test_backdrop_lies_behind_enemies() -> void:
	var dim := ui.get_node("Backdrop") as ColorRect
	assert_lt(dim.get_index(), ui._enemy_layer.get_index())
	assert_eq(dim.get_rect(), ui.view_rect)
	assert_eq(dim.mouse_filter, Control.MOUSE_FILTER_IGNORE)


func test_attack_targeting_and_playback() -> void:
	Combat.start_encounter({"group": "cellar_rats"})
	var first: CombatUnit = ui._actor
	ui._choose(0)
	assert_eq(ui.phase, CombatUI.Phase.TARGET)
	assert_false(ui._targets.is_empty())
	ui._commit(ui._pending_cmd.duplicate())
	assert_eq(Combat.engine.get_command(first.id)["action"], "attack")
	# Rest verteidigt sich
	var guard := 0
	while ui.phase == CombatUI.Phase.INPUT and guard < 10:
		ui._choose(1)
		guard += 1
	assert_eq(ui.phase, CombatUI.Phase.PLAYBACK)
	assert_false(ui._events.is_empty())
	_drain()
	assert_true(ui.phase in [CombatUI.Phase.INPUT, CombatUI.Phase.DONE])


func test_back_clears_previous_command() -> void:
	Combat.start_encounter({"group": "cellar_rats"})
	var first: CombatUnit = ui._actor
	ui._choose(1)
	assert_ne(ui._actor, first)
	ui._back()
	assert_eq(ui._actor, first)
	assert_true(Combat.engine.get_command(first.id).is_empty())


func test_auto_mode_runs_to_end_and_finish_hides() -> void:
	Combat.start_encounter({"group": "cellar_rats"})
	ui.toggle_auto()
	assert_true(Combat.auto_mode)
	var guard := 0
	while ui.phase != CombatUI.Phase.DONE and guard < 2000:
		ui._process(1.0)
		guard += 1
	assert_eq(ui.phase, CombatUI.Phase.DONE)
	ui._finish()
	assert_false(Combat.in_combat())
	assert_false(ui.visible)
	assert_null(Combat.presenter)


func _drain() -> void:
	var guard := 0
	while ui.phase == CombatUI.Phase.PLAYBACK and guard < 500:
		ui._process(1.0)
		guard += 1
