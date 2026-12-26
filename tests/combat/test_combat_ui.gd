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


## Zaubereffekte starten erst mit ihrer Meldung und auf dem Ziel, nicht alle beim Berechnen.
func test_spell_effect_waits_for_its_event() -> void:
	var feedback := Spells.feedback_enabled
	Spells.feedback_enabled = true
	Spells.force_vfx = true
	Combat.start_encounter({"group": "cellar_rats"})
	assert_true(Spells.defer_combat_feedback)
	var target: CombatUnit = Combat.engine.enemies[0]
	var caster := CharacterGenerator.create("Ilsa", "mage")
	var before := _vfx_count()
	Spells.cast(caster, "fire_dart", [target], "combat")
	assert_eq(_vfx_count(), before, "beim Berechnen noch kein Effekt")
	var ev := {"spell": "fire_dart", "logged": true, "text": "", "hits": []}
	ev["hits"] = [CombatRules.make_hit(target, "damage", 1)]
	ui._play_event(ev)
	assert_eq(_vfx_count(), before + 1)
	var vfx: Control = Spells.get_node("SpellVfxLayer").get_child(-1)
	var sprite: Control = ui._enemy_nodes[target.id]["sprite"]
	assert_true(vfx.get_rect().has_point(sprite.get_global_rect().get_center()))
	Combat.engine.state = CombatEngine.State.FLED
	Combat.finish()
	assert_false(Spells.defer_combat_feedback, "außerhalb des Kampfs wieder sofort")
	Spells.force_vfx = false
	Spells.feedback_enabled = feedback


func test_vfx_rects_big_for_one_enemy_small_for_party() -> void:
	Combat.start_encounter({"group": "cellar_rats"})
	var foe := {"hits": [{"target": Combat.engine.enemies[0].id}]}
	var rects := CombatUiWidgets.vfx_rects(foe, ui._enemy_nodes, ui._party_nodes)
	assert_eq(rects[0].size, Vector2(128, 128))
	var hits: Array = []
	for u in Combat.engine.party:
		hits.append({"target": u.id})
	rects = CombatUiWidgets.vfx_rects({"hits": hits}, ui._enemy_nodes, ui._party_nodes)
	assert_eq(rects.size(), Combat.engine.party.size())
	assert_eq(rects[0].size, Vector2(64, 64))


func _vfx_count() -> int:
	var layer := Spells.get_node_or_null("SpellVfxLayer")
	return layer.get_child_count() if layer else 0


## Zielwahl (v0.27.1): zeigt, wen der Angriff erreicht, und wählt per Maus.
func _start_with_back_row() -> Array:
	Combat.start_encounter({"group": "vault_skeletons"})
	var front: Array = []
	var back: Array = []
	for e: CombatUnit in Combat.engine.enemies:
		(front if e.row == 0 else back).append(e)
	return [front, back]


func _mouse(event: InputEvent, unit: CombatUnit) -> void:
	ui._enemy_nodes[unit.id]["root"].gui_input.emit(event)


func _click() -> InputEventMouseButton:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	return ev


func test_targeting_marks_reachable_and_selected() -> void:
	var rows := _start_with_back_row()
	assert_false(rows[1].is_empty(), "Gruppe hat eine hintere Reihe")
	ui._choose(0)
	assert_eq(ui.phase, CombatUI.Phase.TARGET)
	var picked := ui._current_target()
	assert_true(ui._target_view.visible)
	assert_eq(ui._target_view._name.text, picked.display_name)
	for e: CombatUnit in Combat.engine.enemies:
		var n: Dictionary = ui._enemy_nodes[e.id]
		assert_eq(n["sprite"].material != null, e == picked, e.display_name)
		var dark: bool = n["sprite"].modulate.v < n["color"].v * 0.6
		assert_eq(dark, e.row > 0, "%s abgedunkelt" % e.display_name)
	var open := ui._menu_items.filter(func(i: Dictionary) -> bool: return i["enabled"])
	assert_eq(open.size(), rows[0].size())
	assert_eq(ui._menu_items.size(), mini(8, Combat.engine.enemies.size()))
	ui._back()
	assert_false(ui._target_view.visible)
	for n: Dictionary in ui._enemy_nodes.values():
		assert_null(n["sprite"].material)
		assert_eq(n["sprite"].modulate, n["color"])
	assert_eq(ui._menu_items[0]["action"], "attack")


func test_hover_selects_and_click_attacks_that_enemy() -> void:
	var rows := _start_with_back_row()
	var actor := ui._actor
	ui._choose(0)
	_mouse(InputEventMouseMotion.new(), rows[1][0])
	assert_true(ui._current_target() in rows[0], "hinten nicht wählbar")
	_mouse(_click(), rows[1][0])
	assert_eq(ui.phase, CombatUI.Phase.TARGET, "Klick nach hinten greift niemanden an")
	assert_string_contains(ui._log_label.text, "zu weit hinten")
	for e: CombatUnit in rows[0]:
		_mouse(InputEventMouseMotion.new(), e)
		assert_eq(ui._current_target(), e)
	_mouse(_click(), rows[0][0])
	assert_eq(str(Combat.engine.get_command(actor.id).get("target", "")), rows[0][0].id)


func test_target_list_can_be_clicked() -> void:
	_start_with_back_row()
	var actor := ui._actor
	ui._choose(0)
	for i in ui._menu_items.size():
		if ui._menu_items[i]["enabled"] and ui._menu_items[i]["id"] != ui._current_target().id:
			var id := str(ui._menu_items[i]["id"])
			ui._on_menu_label_input(_click(), i)
			assert_eq(str(Combat.engine.get_command(actor.id).get("target", "")), id)
			return
	fail_test("kein zweites Ziel in der Liste")


func test_auto_label_reacts_to_real_click() -> void:
	# eigener Viewport: Im Testfenster liegt die GUT-Oberfläche über der Kampf-UI
	var vp := SubViewport.new()
	vp.size = Vector2i(640, 360)
	add_child_autofree(vp)
	ui.reparent(vp)
	Combat.start_encounter({"group": "cellar_rats"})
	await wait_process_frames(2)
	assert_false(Combat.auto_mode)
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = ui._auto_label.get_global_rect().end - Vector2(20, 6)
	ev.global_position = ev.position
	vp.push_input(ev, true)
	assert_true(Combat.auto_mode)
	assert_string_contains(ui._auto_label.text, "AN")
	assert_eq(ui.phase, CombatUI.Phase.PLAYBACK)
