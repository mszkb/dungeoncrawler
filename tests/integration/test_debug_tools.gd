extends GutTest
## Issue #71: Debug-Overlay, Bug-Info, Cheats.

var main: Node
var _old_start: Variant


func before_each() -> void:
	_old_start = ProjectSettings.get_setting("game/start_map")
	ProjectSettings.set_setting("game/start_map", "test_16")
	Game.reset()
	main = load("res://scenes/main/main.tscn").instantiate()
	add_child_autofree(main)
	await wait_process_frames(2)
	Game.mover.place(Vector2i(6, 13), Dir.S)  # Truhe (Legende "c") bei 6,14


func after_each() -> void:
	ProjectSettings.set_setting("game/start_map", _old_start)
	DebugTools.force_cheats(-1)
	for f in ["debug_god", "debug_no_combat", "debug_noclip"]:
		Game.flags.erase(f)
	Game.mover.noclip = false


func test_build_label_and_info() -> void:
	assert_has(DebugTools.build_info(), "commit")
	assert_string_contains(DebugTools.build_label(), "v")


func test_overlay_shows_position_and_front_entity() -> void:
	var overlay: DebugOverlay = main.get_node("DebugOverlay")
	var t := overlay.overlay_text()
	assert_string_contains(t, "test_16")
	assert_string_contains(t, "x 6")
	assert_string_contains(t, "y 13")
	assert_string_contains(t, "chest")
	assert_string_contains(t, "chest.png")


func test_bug_report_contains_context() -> void:
	Events.log_message("Testmeldung 123", "info")
	var t := DebugTools.bug_report_text()
	for s in ["Version:", "Karte: test_16", "Pos: 6,13", "Blick: S", "chest", "Testmeldung 123"]:
		assert_string_contains(t, s)


func test_bug_report_popup_blocks_input() -> void:
	var overlay: DebugOverlay = main.get_node("DebugOverlay")
	overlay.show_bug_report()
	assert_true(Game.is_input_blocked())
	overlay._close_popup()
	assert_false(Game.is_input_blocked())


func test_controls_text_lists_keys() -> void:
	var t := DebugOverlay.controls_text()
	assert_string_contains(t, "Benutzen")
	assert_string_contains(t, "Bug-Info")


func test_noclip_cheat() -> void:
	Game.mover.place(Vector2i(1, 1), Dir.N)  # Nordwand
	assert_false(Game.mover.can_step(Dir.N))
	Game.mover.place(Vector2i(1, 2), Dir.N)
	Game.set_flag("debug_noclip", true)
	assert_true(Game.mover.noclip)
	assert_true(Game.mover.can_step(Dir.E))  # Fels östlich von (1,2)


func test_god_mode_prevents_damage() -> void:
	if Party.members.is_empty():
		pass_test("keine Party")
		return
	var c: Character = Party.members[0]
	var hp := c.hp
	Game.set_flag("debug_god", true)
	assert_eq(c.take_damage(5), 0)
	assert_eq(c.hp, hp)


func test_no_combat_cheat_suppresses_bump_engage() -> void:
	Game.set_flag("debug_no_combat", true)
	watch_signals(Events)
	Combat._on_player_bumped(Vector2i(11, 9), Dir.E, "blocker")
	assert_signal_not_emitted(Events, "combat_started")


func test_reveal_map() -> void:
	DebugTools.reveal_map()
	assert_eq(Game.map.get_explored(Vector2i(14, 14)), 2)
