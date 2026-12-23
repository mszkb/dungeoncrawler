extends GutTest
## Spielablauf (#21): Titel -> Party-Erstellung (Platzhalter) -> Spiel,
## Pause, Speichern/Laden, Hauptmenü.

const MAIN_SCENE := preload("res://scenes/main/main.tscn")

var main: Node


func before_all() -> void:
	UiData.force_mocks = true
	SaveSystem.save_dir = "user://test_saves_ui_flow/"


func after_all() -> void:
	for slot in UiSaveSlots.SLOT_COUNT:
		SaveSystem.delete_save(slot)
	SaveSystem.save_dir = SaveSystem.SAVE_DIR
	UiData.force_mocks = false
	UiData.reset_mocks()
	get_tree().paused = false


func before_each() -> void:
	Game.reset()
	UiData.reset_mocks()
	main = MAIN_SCENE.instantiate()
	main.force_title = true
	add_child_autofree(main)
	await wait_process_frames(2)


func after_each() -> void:
	get_tree().paused = false


func test_title_shown_first() -> void:
	assert_eq(Game.mode, Game.Mode.MENU)
	assert_false(main.layout.visible)
	assert_true(main.menus.is_open("title"))
	assert_null(Game.map)


func test_new_game_via_character_creation() -> void:
	UiData.force_mocks = false
	main.begin_new_game()
	assert_not_null(main.creation_scene, "Generator #31 wird instanziert")
	assert_false(main.menus.is_open("title"))
	var members := CharacterGenerator.build_preset("classic")
	Party.start_new_party(members)
	main.creation_scene.party_created.emit(members)
	assert_null(main.creation_scene)
	assert_not_null(Game.map)
	assert_true(main.layout.visible)
	assert_eq(UiData.members().size(), members.size())
	assert_true(Game.mode == Game.Mode.EXPLORE or Game.mode == Game.Mode.DIALOG, "ggf. Intro")
	if Dialog.has_method("end") and Dialog.is_active():
		Dialog.end()
	Party.reset()
	UiData.force_mocks = true


func test_character_creation_cancel() -> void:
	main.begin_new_game()
	main.creation_scene.cancelled.emit()
	assert_true(main.menus.is_open("title"))
	assert_eq(Game.mode, Game.Mode.MENU)


func test_new_game_via_placeholder() -> void:
	main.character_creation_path = ""
	main.begin_new_game()
	assert_true(main.menus.is_open("party_setup"), "ohne #31 der Platzhalter")
	var setup: UiPartySetup = main.menus.get_screen("party_setup")
	setup._confirm()
	assert_true(Game.mode == Game.Mode.EXPLORE or Game.mode == Game.Mode.DIALOG, "ggf. Intro")
	if Dialog.is_active():
		Dialog.end()
	assert_eq(Game.mode, Game.Mode.EXPLORE)
	assert_not_null(Game.map)
	assert_eq(Game.map.id, "inn_1", "neues Spiel beginnt im Zimmer")
	assert_true(main.layout.visible)
	assert_false(main.menus.any_open())
	assert_eq(UiData.members().size(), 4)


func test_party_setup_back_returns_to_title() -> void:
	main.character_creation_path = ""
	main.begin_new_game()
	var setup: UiPartySetup = main.menus.get_screen("party_setup")
	setup.close()
	assert_true(main.menus.is_open("title"))
	assert_eq(Game.mode, Game.Mode.MENU)


func test_pause_menu_pauses_tree() -> void:
	main.start_game()
	main.layout.open_pause()
	assert_true(get_tree().paused)
	assert_true(Game.is_input_blocked())
	main.layout.screens.close("pause")
	assert_false(get_tree().paused)
	assert_false(Game.is_input_blocked())


func test_main_menu_from_game() -> void:
	main.start_game()
	main.layout.main_menu_requested.emit()
	assert_eq(Game.mode, Game.Mode.MENU)
	assert_true(main.menus.is_open("title"))


func test_save_and_load_slots() -> void:
	main.start_game()
	Game.mover.place(Vector2i(2, 1), Dir.E)
	var slots: UiSaveSlots = main.layout.screens.open("save_slots", "save")
	assert_eq(slots.mode, "save")
	assert_true(slots.save_to(2))
	assert_true(SaveSystem.has_save(2))
	assert_string_contains(
		UiSaveSlots.describe(2), str(ProjectSettings.get_setting("game/start_map"))
	)
	assert_eq(UiSaveSlots.describe(5), "– leer –")
	# zurück ins Hauptmenü, dann laden
	main.show_title()
	Game.mover.place(Vector2i(1, 1), Dir.N)
	slots = main.menus.open("save_slots", "load")
	assert_true(slots.load_from(2))
	assert_eq(Game.mode, Game.Mode.EXPLORE)
	assert_eq(Game.mover.pos, Vector2i(2, 1))
	assert_true(main.layout.visible)
	assert_false(main.menus.is_open("title"))
	assert_eq(UiTitleMenu.latest_save_slot(), 2)


func test_quick_save_and_load() -> void:
	main.start_game()
	Game.mover.place(Vector2i(3, 1), Dir.W)
	main.layout.quick_save()
	Game.mover.place(Vector2i(1, 1), Dir.N)
	main.layout.quick_load()
	assert_eq(Game.mover.pos, Vector2i(3, 1))
	assert_eq(Game.mover.facing, Dir.W)


func test_embedded_main_skips_title() -> void:
	var m2: Node = MAIN_SCENE.instantiate()
	assert_false(m2.force_title)
	add_child_autofree(m2)
	await wait_process_frames(1)
	Dialog.end()  # Beobachtung am Startplatz schließen
	assert_eq(Game.mode, Game.Mode.EXPLORE)


func test_pause_menu_debug_entries() -> void:
	main.start_game()
	var pause: UiPauseMenu = main.layout.screens.open("pause")
	assert_not_null(pause.find_child("Steuerung", true, false))
	assert_not_null(pause.find_child("Bug melden", true, false))
	var overlay := get_tree().get_first_node_in_group(&"debug_overlay")
	if overlay == null or not overlay.has_method("show_controls"):
		pause.close()
		pass_test("kein Debug-Overlay")
		return
	pause._debug_popup("show_controls")
	assert_false(pause.is_open, "Pause schließt fürs Popup")
	assert_false(get_tree().paused)
	if overlay.has_method("_close_popup"):
		overlay.call("_close_popup")
	Game.pop_input_block("debug_popup")
