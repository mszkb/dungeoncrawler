extends GutTest
## Hauptlayout (#17): Aufbau, Party-Leiste, Bewegungs-Buttons, Log, Kompass, Kampfmodus.

var main: Node
var layout: GameLayout


func before_all() -> void:
	UiData.force_mocks = true


func after_all() -> void:
	UiData.force_mocks = false
	UiData.reset_mocks()


func before_each() -> void:
	Game.reset()
	UiData.reset_mocks()
	main = load("res://scenes/main/main.tscn").instantiate()
	add_child_autofree(main)
	await wait_process_frames(2)
	layout = main.get_node("GameLayout")
	Dialog.end()  # Beobachtung am Startplatz schließen


func test_layout_structure() -> void:
	assert_not_null(layout.dungeon_view)
	assert_eq(layout.dungeon_view.size, Vector2(400, 218))
	assert_eq(layout.dungeon_view.position, Vector2(120, 36))
	assert_almost_eq(layout.dungeon_view.fov, DungeonView.fov_for_height(218), 0.01, "Maßstab")
	var rain := layout.weather_overlay.get_global_rect()
	assert_eq(rain, layout.dungeon_view.get_global_rect(), "Wetter nur in der Ansicht")
	assert_eq(layout.move_pad.get_child_count(), 6)
	var buttons := layout.action_bar.get_child_count() + layout.action_bar_right.get_child_count()
	assert_eq(buttons, GameLayout.ACTION_BUTTONS.size())
	assert_eq(layout.shortcuts.get_child_count(), 3, "Karte, Lager, Buch; Basis ausgeblendet")
	assert_true(layout.dungeon_view.get_rect().end.x <= 640)
	assert_eq(layout.bottom.get_rect(), Rect2(4, 258, 632, 98), "unterer Rand")


func test_party_bar_shows_members() -> void:
	var members := UiData.members()
	assert_eq(members.size(), 4)
	var cols := UiPartyBar.split_members(members)
	var shown: Array = []
	for s: UiPartySlot in layout.party_bar.slots:
		if s.character:
			shown.append(s.character)
			assert_eq(s.index, members.find(s.character), "Slot-Index = Party-Index")
	assert_eq(shown.size(), 4, "alle Mitglieder sichtbar")
	# Vorderreihe links (Slots 0–2), Hinterreihe rechts (Slots 3–5)
	for c: Object in cols[0]:
		assert_true(layout.party_bar.slots.find(layout.party_bar.slot_for(c)) < 3)
	for c: Object in cols[1]:
		assert_true(layout.party_bar.slots.find(layout.party_bar.slot_for(c)) >= 3)
	assert_null(layout.party_bar.slots[5].character)
	assert_eq(layout.party_bar.left_column.get_rect().end.x, 116.0)
	assert_eq(layout.party_bar.right_column.position.x, 524.0)


func test_move_buttons_move_party() -> void:
	Game.mover.place(Vector2i(1, 1), Dir.E)
	var fwd: Button = layout.move_pad.get_node("Move%d" % GridMover.Action.FORWARD)
	fwd.pressed.emit()
	assert_eq(Game.mover.pos, Vector2i(2, 1))
	var turn: Button = layout.move_pad.get_node("Move%d" % GridMover.Action.TURN_RIGHT)
	turn.pressed.emit()
	assert_eq(Game.mover.facing, Dir.S)


func test_move_blocked_by_open_screen_block() -> void:
	Game.mover.place(Vector2i(1, 1), Dir.E)
	Game.push_input_block("ui_test")
	assert_false(layout.perform_move(GridMover.Action.FORWARD))
	Game.pop_input_block("ui_test")


func test_log_receives_messages() -> void:
	layout.message_log.clear_log()
	Events.log_message("Hallo [Welt]", "loot")
	assert_eq(layout.message_log.lines.size(), 1)
	assert_string_contains(layout.message_log.get_parsed_text(), "Hallo [Welt]")


func test_log_history_is_capped() -> void:
	for i in UiMessageLog.HISTORY + 10:
		Events.log_message("Zeile %d" % i)
	assert_eq(layout.message_log.lines.size(), UiMessageLog.HISTORY)


func test_compass_caption_fits() -> void:
	var c := layout.compass
	var room := c.size.x - 2 * (UiCompass.PAD + UiCompass.ICON + 2)
	c.time_text = "T100, 23:59"
	for file in DirAccess.get_files_at("res://data/maps"):
		if file.ends_with(".json"):
			c.map_name = MapLoader.load_map(file.get_basename()).display_name
			var font := c.get_theme_default_font()
			var w := font.get_string_size(c.caption(), 0, -1, c.caption_size(room)).x
			assert_true(w <= room, "%s: %d > %d" % [c.caption(), w, room])
	Game.mode = Game.Mode.COMBAT
	assert_true(c.is_visible_in_tree(), "auch im Kampf sichtbar")
	Game.mode = Game.Mode.EXPLORE


func test_compass_follows_facing() -> void:
	var compass: UiCompass = layout.get_node("%Compass")
	Game.mover.turn(Dir.W)
	assert_eq(compass.facing, Dir.W)


## Karte, Lager, Buch und Haus: Bild statt Text, Klick öffnet das Fenster.
func test_shortcuts_open_their_screens() -> void:
	for b: UiShortcutButton in layout.shortcuts.get_children():
		assert_eq(b.text, "", "%s: Bild vorhanden" % b.name)
		assert_false(b.tooltip_text.is_empty(), b.name)
	(layout.shortcuts.get_node("OpenJournal") as Button).pressed.emit()
	assert_true(layout.journal.visible)
	layout.journal.call("close")
	(layout.shortcuts.get_node("ToggleAutomap") as Button).pressed.emit()
	assert_true(layout.screens.any_open())
	layout.screens.close_all()
	Game.mode = Game.Mode.COMBAT
	for b: UiShortcutButton in layout.shortcuts.get_children():
		assert_true(b.disabled, "im Kampf gesperrt")
	Game.mode = Game.Mode.EXPLORE
	Dialog.show_text("Test")
	for b: UiShortcutButton in layout.shortcuts.get_children():
		assert_true(b.disabled, "im Gespräch gesperrt")
	Dialog.end()
	assert_false((layout.shortcuts.get_child(0) as Button).disabled)


func test_base_is_hidden() -> void:
	assert_false(Idle.enabled)
	assert_null(layout.shortcuts.get_node_or_null("OpenIdle"))
	layout.open_idle()
	assert_false(layout.screens.any_open())
	var title := UiTitleMenu.new()
	add_child_autofree(title)
	for b: Button in title.find_children("*", "Button", true, false):
		assert_ne(b.text, "Basis")
	assert_eq(Idle.process_offline_for_slot(1), {}, "kein Bericht nach der Rückkehr")
	assert_false(Idle.is_ticking())


func test_new_entry_lets_the_book_glow() -> void:
	var book: UiShortcutButton = layout.shortcuts.get_node("OpenJournal")
	Research.reset()
	Research.add_find(Research.finds.keys()[0])
	await wait_process_frames(2)
	assert_gt(book.glow, 0.0)
	assert_true((book.get_node("NewsMark") as Control).visible)
	layout.open_journal()
	assert_eq(book.glow, 0.0, "aufgeschlagen: Glimmen weg")
	layout.journal.call("close")
	Research.reset()


func test_combat_mode_swaps_bars() -> void:
	Game.mode = Game.Mode.COMBAT
	assert_false(layout.move_pad.visible)
	assert_eq(layout.combat_bar.visible, layout.combat_ui == null, "nur ohne Kampf-UI")
	assert_true((layout.action_bar.get_child(0) as Button).disabled)
	Game.mode = Game.Mode.EXPLORE
	assert_true(layout.move_pad.visible)
	assert_false((layout.action_bar.get_child(0) as Button).disabled)


func test_rest_uses_party() -> void:
	var c: Object = UiData.members()[0]
	c.hp = 1
	layout.rest()
	assert_eq(c.hp, c.hp_max)


func test_input_hints() -> void:
	assert_eq(UiInputHints.key_for(&"open_inventory"), "I")
	assert_eq(UiInputHints.hint(&"open_inventory", "Inventar"), "[I] Inventar")
	assert_eq(UiInputHints.hint(&"does_not_exist", "X"), "X")
