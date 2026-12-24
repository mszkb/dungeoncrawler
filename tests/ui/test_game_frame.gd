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
	Dialog.end()  # Beobachtung am Startplatz schließen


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
	# Kompass im Balken über der Ansicht (#84)
	var comp := layout.compass.get_global_rect()
	var top: Control = layout.get_node("%TopBar")
	assert_true(top.get_global_rect().encloses(comp), "Kompass im Balken")
	assert_eq(top.get_global_rect(), Rect2(120, 4, 400, 32))
	assert_eq(top.get_global_rect().end.y, view.position.y, "Balken schließt an die Ansicht an")
	assert_eq(comp.get_center().x, view.get_center().x, "Kompass mittig")
	var free := Rect2(right.position.x, layout.bottom.global_position.y, right.size.x, 98)
	assert_true(free.encloses(layout.book_shelf.get_global_rect()), "Bücherregal unten rechts")
	for c: Node in layout.bottom.find_children("*", "Control", true, false):
		if (c as Control).get_child_count() == 0 and not layout.book_shelf.is_ancestor_of(c):
			assert_false((c as Control).get_global_rect().intersects(free), "frei: %s" % c.name)
	# Bedienung in der Mitte (#84): Aktionen links und rechts vom Pfeilkreuz, symmetrisch
	var act := layout.action_bar.get_global_rect()
	var act_r := layout.action_bar_right.get_global_rect()
	var pad := layout.move_pad.get_global_rect()
	assert_true(act.position.x >= view.position.x and act_r.end.x <= view.end.x, "Aktionen")
	assert_true(act.end.x < pad.position.x and pad.end.x < act_r.position.x, "Reihenfolge")
	var mid := view.get_center().x
	assert_almost_eq(pad.get_center().x, mid, 1.0, "Pfeilkreuz mittig")
	assert_almost_eq((act.position.x + act_r.end.x) / 2.0, mid, 1.0, "Aktionen mittig")
	for r: Rect2 in [log_r, act, act_r, pad]:
		assert_true(layout.bottom.get_global_rect().encloses(r), "im unteren Rand")
	assert_false(log_r.intersects(act) or log_r.intersects(pad), "Log über den Tasten")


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
