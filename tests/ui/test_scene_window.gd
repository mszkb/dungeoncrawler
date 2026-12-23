extends GutTest
## Fenster für Beobachtungen: hält an, lässt sich nicht versehentlich wegklicken, stapelt nicht.

var win: UiSceneWindow


func before_each() -> void:
	Game.mode = Game.Mode.EXPLORE
	Combat.auto_mode = false
	win = UiSceneWindow.new()
	win.size = Vector2(640, 360)
	add_child_autofree(win)
	win.set_process(false)


func after_each() -> void:
	win.close()
	Combat.auto_mode = false
	Game.mode = Game.Mode.EXPLORE


func _key(code: Key, echo := false) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = true
	ev.echo = echo
	return ev


func test_opens_centered_and_blocks_walking() -> void:
	Events.scene_text.emit("Ein Zaunpfahl mitten im Wald. Kein Zaun.", false)
	win._process(0.01)
	assert_true(win.visible)
	assert_true(Game.is_input_blocked())
	var mid := win.panel.get_rect().get_center()
	assert_almost_eq(mid.x, win.view_rect.get_center().x, 1.0)
	assert_almost_eq(mid.y, win.view_rect.get_center().y, 1.0)


func test_guard_then_key_closes() -> void:
	win.show_text("Text")
	win._process(0.01)
	win._input(_key(KEY_SPACE))
	assert_true(win.visible, "zu früh: nicht durchklicken")
	win._process(UiSceneWindow.GUARD)
	win._input(_key(KEY_SPACE, true))
	assert_true(win.visible, "gehaltene Taste zählt nicht")
	win._input(_key(KEY_W))
	assert_true(win.visible, "Laufen schließt nicht")
	win._input(_key(KEY_SPACE))
	assert_false(win.visible)
	assert_false(Game.is_input_blocked())


func test_click_closes() -> void:
	win.show_text("Text")
	win._process(0.01)
	win._process(UiSceneWindow.GUARD)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	win._gui_input(click)
	assert_false(win.visible)


func test_same_step_gives_one_window() -> void:
	win.show_text("Eins")
	win.show_text("Zwei", true)
	win._process(0.01)
	assert_eq(win.label.text, "Eins\n\nZwei")
	win._process(UiSceneWindow.GUARD)
	win.dismiss()
	win._process(0.01)
	assert_false(win.visible, "nichts gestapelt")


func test_waits_for_dialog_and_other_windows() -> void:
	Game.mode = Game.Mode.DIALOG
	win.show_text("Text")
	win._process(0.01)
	assert_false(win.visible)
	Game.mode = Game.Mode.EXPLORE
	win._process(0.01)
	assert_true(win.visible)


func test_auto_modes_are_not_stopped() -> void:
	Game.mode = Game.Mode.IDLE
	win.show_text("Text")
	win._process(0.01)
	Game.mode = Game.Mode.EXPLORE
	win._process(0.01)
	assert_false(win.visible)
	Combat.auto_mode = true
	Game.mode = Game.Mode.COMBAT
	win.show_text("Text")
	win._process(0.01)
	assert_false(win.visible)


func test_stays_inside_the_view() -> void:
	var view := win.view_rect
	for mode: int in [Game.Mode.EXPLORE, Game.Mode.COMBAT]:
		Game.mode = mode
		win.show_text("Ein Baum steht auf dem Weg, dahinter eine lange Spur. ".repeat(3), true)
		win._process(0.01)
		assert_true(view.encloses(win.panel.get_rect()), str(win.panel.get_rect()))
		win.close()
