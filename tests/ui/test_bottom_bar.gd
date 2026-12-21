extends GutTest
## Unterer Rand (#72): Moduswechsel Controls <-> Text, Dialog im Text-Modus,
## Flavor-Text beim Benutzen, Rückkehr der Controls nach Dialog/Kampf.

var main: Node
var layout: GameLayout
var bar: UiBottomBar
var modes: Array = []
var _old_start: Variant


func before_all() -> void:
	UiData.force_mocks = true


func after_all() -> void:
	UiData.force_mocks = false
	UiData.reset_mocks()


func before_each() -> void:
	# Engine-Testkarte (Tür zwischen (3,1) und (4,1)), unabhängig von der Startkarte
	_old_start = ProjectSettings.get_setting("game/start_map")
	ProjectSettings.set_setting("game/start_map", "test_16")
	Game.reset()
	UiData.reset_mocks()
	main = load("res://scenes/main/main.tscn").instantiate()
	add_child_autofree(main)
	await wait_process_frames(2)
	layout = main.get_node("GameLayout")
	bar = layout.bottom
	modes.clear()
	bar.mode_changed.connect(func(m: int) -> void: modes.append(m))


func after_each() -> void:
	ProjectSettings.set_setting("game/start_map", _old_start)
	if Dialog.is_active():
		Dialog.end()
	if Combat.in_combat():
		Combat.finish()
	Game.mode = Game.Mode.EXPLORE


func _controls_shown() -> bool:
	return bar.controls.visible and not bar.text_host.visible


func test_starts_in_controls_mode() -> void:
	assert_eq(bar.mode, UiBottomBar.Mode.CONTROLS)
	assert_true(_controls_shown())
	assert_true(layout.move_pad.is_visible_in_tree())


func test_push_pop_with_owners() -> void:
	bar.push_text(&"a")
	bar.push_text(&"b")
	assert_true(bar.is_text_mode())
	assert_false(bar.controls.visible)
	assert_true(bar.text_host.visible)
	bar.pop_text(&"a")
	assert_true(bar.is_text_mode(), "b hält den Text-Modus noch")
	bar.pop_text(&"b")
	assert_false(bar.is_text_mode())
	assert_true(_controls_shown())
	assert_eq(modes, [UiBottomBar.Mode.TEXT, UiBottomBar.Mode.CONTROLS], "je ein Wechsel")


func test_pop_unknown_owner_is_harmless() -> void:
	bar.pop_text(&"nie_gesetzt")
	assert_eq(bar.mode, UiBottomBar.Mode.CONTROLS)
	assert_eq(modes, [])


func test_dialog_switches_to_text_and_back() -> void:
	assert_true(Dialog.show_text("Ein altes Schild.", "Schild"))
	await wait_process_frames(1)
	assert_true(bar.is_text_mode())
	assert_true(layout.dialog_box.visible, "Dialog-Box sichtbar")
	assert_eq(layout.dialog_box.get_parent(), bar.text_host)
	assert_false(layout.move_pad.is_visible_in_tree(), "Pfeilkreuz ausgeblendet")
	Dialog.end()
	await wait_process_frames(1)
	assert_false(bar.is_text_mode())
	assert_true(layout.move_pad.is_visible_in_tree(), "Pfeilkreuz wieder da")
	assert_false(layout.dialog_box.visible)


func test_dialog_box_fits_bottom_area() -> void:
	Dialog.show_text("Test")
	await wait_process_frames(1)
	var box: Control = layout.dialog_box.get_node("%Box")
	var r := box.get_global_rect()
	assert_eq(r, Rect2(4, 258, 632, 98), "Box füllt den unteren Rand")


func test_no_floating_dialog_window() -> void:
	# Kein Dialog-/Textfenster außerhalb des unteren Rands
	Dialog.show_text("Flavor")
	await wait_process_frames(1)
	for n in layout.full_overlay.get_children():
		assert_ne(n, layout.dialog_box)
	assert_false(layout.screens.is_open("textbox"))


func test_flavor_text_uses_text_mode() -> void:
	assert_true(bar.show_flavor("Die Truhe ist leer."))
	assert_true(bar.is_text_mode())
	assert_eq(Game.mode, Game.Mode.DIALOG)
	Dialog.end()
	assert_false(bar.is_text_mode())
	assert_eq(Game.mode, Game.Mode.EXPLORE)


func test_flavor_ignored_outside_explore() -> void:
	Game.mode = Game.Mode.COMBAT
	assert_false(bar.show_flavor("Text"))
	assert_false(bar.is_text_mode())


func test_flavor_event_from_level() -> void:
	Events.flavor_text.emit("Hier ruht niemand.", "")
	assert_true(bar.is_text_mode())
	assert_true(Dialog.is_active())
	Dialog.end()
	assert_true(_controls_shown())


func test_door_opening_stays_in_log() -> void:
	# Routine-Meldungen öffnen keinen Text (sonst würde jede Tür das Laufen unterbrechen)
	var ctrl: PlayerController = main.get_node("PlayerController")
	Game.mover.place(Vector2i(3, 1), Dir.E)
	ctrl.interact()
	assert_eq(Game.map.get_edge(Vector2i(3, 1), Dir.E), DungeonMap.Edge.DOOR_OPEN)
	assert_false(bar.is_text_mode())


func test_controls_return_after_combat() -> void:
	Game.mode = Game.Mode.COMBAT
	Events.combat_started.emit({})
	Game.mode = Game.Mode.EXPLORE
	Events.combat_ended.emit({"result": "victory", "xp": 1})
	await wait_process_frames(1)
	assert_false(bar.is_text_mode())
	assert_true(layout.move_pad.is_visible_in_tree())


func test_dialog_during_reset_clears() -> void:
	bar.push_text(&"x")
	bar.reset_text()
	assert_true(_controls_shown())
