extends GutTest
## Gemeinsamer Spielrahmen (UiGameFrame): liegt oben, blockiert keine Maus, folgt dem
## Modus des unteren Rands; die unteren Spalten fluchten mit Party und Ansicht.

var layout: GameLayout


func before_each() -> void:
	UiData.force_mocks = true
	Game.reset()
	UiData.reset_mocks()
	var main: Node = load("res://scenes/main/main.tscn").instantiate()
	add_child_autofree(main)
	await wait_process_frames(2)
	layout = main.get_node("GameLayout")


func after_each() -> void:
	Game.mode = Game.Mode.EXPLORE
	UiData.force_mocks = false
	UiData.reset_mocks()


func test_frame_on_top_without_mouse() -> void:
	var frame := layout.game_frame
	assert_eq(frame.get_index(), layout.get_child_count() - 1, "über allen Bereichen")
	assert_eq(frame.mouse_filter, Control.MOUSE_FILTER_IGNORE)


func test_frame_follows_bottom_mode() -> void:
	assert_eq(layout.game_frame.mode, UiBottomBar.Mode.CONTROLS)
	layout.bottom.push_text(&"t")
	assert_eq(layout.game_frame.mode, UiBottomBar.Mode.TEXT)
	layout.bottom.pop_text(&"t")
	Game.mode = Game.Mode.COMBAT
	assert_eq(layout.game_frame.mode, UiBottomBar.Mode.COMBAT)


func test_bottom_columns_align_with_top() -> void:
	var left := layout.party_bar.left_rect
	var right := layout.party_bar.right_rect
	var view := layout.dungeon_view.get_global_rect()
	var map := layout.mini_map.get_global_rect()
	assert_eq([map.position.x, map.end.x], [left.position.x, left.end.x], "Karte = Spalte links")
	var log_r := layout.message_log.get_global_rect()
	assert_true(log_r.position.x >= view.position.x and log_r.end.x <= view.end.x, "Log")
	var act := layout.action_bar.get_global_rect()
	assert_true(act.position.x >= right.position.x and act.end.x <= right.end.x, "Aktionen")
	assert_true(layout.bottom.get_global_rect().encloses(act), "Aktionen im unteren Rand")


func test_windows_use_ground_without_own_frame() -> void:
	for screen_name: String in ["inventory", "pause"]:
		layout.screens.open(screen_name, 0 if screen_name == "inventory" else null)
		var s := layout.screens.get_screen(screen_name)
		assert_eq((s.get_node("Ground") as Panel).theme_type_variation, &"FrameGround")
		for child in s.get_children():
			if child is PanelContainer:
				assert_eq(child.theme_type_variation, &"FrameInset", screen_name)
		layout.screens.close_all()


func test_combat_hides_slot_bars() -> void:
	Game.mode = Game.Mode.COMBAT
	assert_false(layout.party_bar.slots[0].bars_visible)
	Game.mode = Game.Mode.EXPLORE
	assert_true(layout.party_bar.slots[0].bars_visible)
