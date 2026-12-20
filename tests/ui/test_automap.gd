extends GutTest
## Automap (#20): Sichtbarkeit nach Exploration, Notizen + Savegame, Vollbild-Fenster.

var map: DungeonMap


func before_each() -> void:
	Game.reset()
	UiAutomapNotes.get_instance().clear()
	Game.load_map("test_16")
	map = Game.map


func after_each() -> void:
	UiAutomapNotes.get_instance().clear()
	Game.reset()


func test_only_explored_cells_known() -> void:
	var start := map.start_pos
	assert_true(UiAutomapView.is_known(map, start), "Startfeld betreten")
	assert_eq(map.get_explored(start), 2)
	var far := Vector2i(14, 14)
	assert_eq(map.get_explored(far), 0)
	assert_false(UiAutomapView.is_known(map, far))


func test_notes_roundtrip_via_provider() -> void:
	var notes := UiAutomapNotes.get_instance()
	notes.set_note("test_16", Vector2i(2, 3), "Hebel")
	assert_eq(notes.get_note("test_16", Vector2i(2, 3)), "Hebel")
	var data := notes.save_data()
	notes.clear()
	assert_eq(notes.get_note("test_16", Vector2i(2, 3)), "")
	notes.load_data(data)
	assert_eq(notes.notes_for("test_16")[Vector2i(2, 3)], "Hebel")
	notes.set_note("test_16", Vector2i(2, 3), "  ")
	assert_true(notes.notes_for("test_16").is_empty(), "leere Notiz löscht")


func test_notes_saved_with_game() -> void:
	SaveSystem.save_dir = "user://test_saves_ui/"
	UiAutomapNotes.get_instance().set_note("test_16", Vector2i(1, 1), "Start")
	assert_eq(SaveSystem.save_game(7), OK)
	UiAutomapNotes.get_instance().clear()
	assert_eq(SaveSystem.load_game(7), OK)
	assert_eq(UiAutomapNotes.get_instance().get_note("test_16", Vector2i(1, 1)), "Start")
	SaveSystem.delete_save(7)
	SaveSystem.save_dir = SaveSystem.SAVE_DIR


func test_view_cell_mapping() -> void:
	var v := UiAutomapView.new()
	v.size = Vector2(100, 100)
	v.cell_px = 5
	add_child_autofree(v)
	v.follow_party = true
	v.party_pos = Vector2i(3, 4)
	assert_eq(v.cell_at(Vector2(50, 50)), Vector2i(3, 4), "Party in der Mitte")
	v.follow_party = false
	var o := v.map_origin()
	assert_eq(v.cell_at(o + Vector2(7, 2)), Vector2i(1, 0))


func test_screen_note_editing() -> void:
	var host := UiScreenHost.new()
	add_child_autofree(host)
	var scr: UiAutomapScreen = host.open("automap")
	assert_true(scr.is_open)
	scr._on_cell_clicked(map.start_pos, MOUSE_BUTTON_LEFT)
	assert_eq(scr.note_cell, map.start_pos)
	scr._note_edit.text = "Eingang"
	scr.save_note()
	assert_eq(UiAutomapNotes.get_instance().get_note(map.id, map.start_pos), "Eingang")
	# unerkundete Felder: keine Notiz
	scr.note_cell = Vector2i(-1, -1)
	scr._on_cell_clicked(Vector2i(14, 14), MOUSE_BUTTON_LEFT)
	assert_eq(scr.note_cell, Vector2i(-1, -1))
	scr.set_zoom(99)
	assert_eq(scr.map_view.cell_px, UiAutomapScreen.MAX_PX)
	scr.close()
