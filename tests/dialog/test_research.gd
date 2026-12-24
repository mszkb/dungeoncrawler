extends GutTest
## Forscherbuch: Funde, Fragen, Deutungen, Durchstreichen, Speicherstände.

const MockParty := preload("res://tests/dialog/mocks/mock_party.gd")
const BookScene := preload("res://scenes/dialog/journal.tscn")
const SAVES := ["0.9.1", "0.9.5", "0.10.1"]

var _old_dir: String
var _log: Array[String] = []


func before_each() -> void:
	_old_dir = SaveSystem.save_dir
	SaveSystem.save_dir = "user://test_saves/"
	DirAccess.make_dir_recursive_absolute(SaveSystem.save_dir)
	Game.reset()
	World.reset()
	Dialog.reset()
	Quests.reset()
	Research.reset()
	var party := MockParty.new()
	party.add_member_of_class("mage")
	Dialog.party = party
	Quests.party = party
	_log.clear()
	Events.message_logged.connect(_on_log)


func after_each() -> void:
	Events.message_logged.disconnect(_on_log)
	SaveSystem.delete_save(7)
	SaveSystem.save_dir = _old_dir
	Dialog.reset()
	Dialog.party = null
	Quests.party = null
	Quests.reset()
	Combat.reset()
	Party.reset()
	Research.reset()
	World.reset()
	Game.reset()


func _on_log(text: String, _category: String) -> void:
	_log.append(text)


func _lay(question: String, ids: Array) -> void:
	for id: String in ids:
		Research.add_find(id)
	for id: String in ids:
		assert_true(Research.toggle_laid(question, id), id)


func _choice_texts() -> Array:
	return Dialog.current_node()["choices"].map(func(c: Dictionary) -> String: return c["text"])


# --- Daten ------------------------------------------------------------------------


func test_finds_point_to_real_things() -> void:
	assert_gt(Research.finds.size(), 25)
	for id: String in Research.finds:
		var f := Research.get_find(id)
		for key in ["title", "place", "text", "note", "image", "tags"]:
			assert_false(str(f.get(key, "")).is_empty(), "%s: %s" % [id, key])
		assert_not_null(FindPlate.texture_of(f), "%s: Bild" % id)
		for t: String in f["tags"]:
			assert_true(FindSlots.KINDS.has(t.get_slice(":", 0)), "%s: %s" % [id, t])
		var sources := 0
		for key in ["entities", "nodes", "items"]:
			sources += int(not f.get(key, []).is_empty())
		assert_eq(sources, 1, "%s: Quelle" % id)
		for i: String in f.get("items", []):
			assert_false(ItemDB.get_item(i).is_empty(), "%s: %s" % [id, i])
		var m := MapLoader.load_map(f["map"])
		for e: String in f.get("entities", []):
			var p: Dictionary = m.get_entity(e)["props"]
			assert_eq(str(p.get("text", p.get("locked_text"))), str(f["text"]), "%s wörtlich" % id)
		for n: String in f.get("nodes", []):
			var parts := n.split(":")
			var node: Dictionary = DialogData.load_dialog(parts[0])["nodes"][parts[1]]
			var said := str(node["text"]).replace("„", "").replace("“", "")
			var noted := str(f["text"])
			for mark in ["„", "“", "‚", "‘"]:
				noted = noted.replace(mark, "")
			assert_eq(noted, said, "%s wörtlich" % id)


func test_questions_are_solvable_and_wrong_readings_fall() -> void:
	for qid: String in Research.questions:
		var q := Research.get_question(qid)
		if q.get("open", false):  # bewusst ohne Antwort
			assert_eq(q["readings"], [], qid)
			continue
		var open := 0
		for r: Dictionary in q["readings"]:
			open += int(not r.has("contradicted_by"))
			for f: String in r.get("contradicted_by", []):
				assert_true(Research.finds.has(f), "%s: %s" % [qid, f])
		assert_eq(open, 1, "%s: genau eine Deutung hält" % qid)
		assert_true(q["readings"][-1].has("contradicted_by"), "%s: richtige nicht zuletzt" % qid)
		for f: String in q["appears"]["finds"]:
			assert_true(Research.finds.has(f), "%s: %s" % [qid, f])


# --- Funde ------------------------------------------------------------------------


func test_reading_a_sign_creates_find_once() -> void:
	Game.load_map("forest_1", Vector2i(16, 1), Dir.E)
	add_child_autofree(DungeonObjects.new())
	Events.interact_requested.emit(Vector2i(17, 1), Dir.E)
	assert_true(Research.has_find("well_slab"))
	assert_has(_log, "Fund: Brunnenplatte")
	_log.clear()
	Events.interact_requested.emit(Vector2i(17, 1), Dir.E)
	assert_does_not_have(_log, "Fund: Brunnenplatte")


func test_notice_is_reachable_and_starts_the_promise() -> void:
	Game.load_map("forest_1")
	add_child_autofree(DungeonObjects.new())
	var e := Game.map.get_entity("sign_notice")
	var at := Vector2i(int(e["x"]), int(e["y"]))
	var near := Game.map.start_pos - at
	assert_lte(absi(near.x) + absi(near.y), 3, "wenige Schritte vom Start")
	Events.interact_requested.emit(at, Dir.N)
	assert_true(Quests.is_active("main_names"))


func test_statement_becomes_find() -> void:
	Dialog.start("forest_ferryman")
	Dialog._goto("death")
	assert_true(Research.has_find("st_death"))


# --- Fragen -----------------------------------------------------------------------


func test_question_appears_after_two_finds() -> void:
	Research.add_find("flood_stone")
	assert_eq(Research.question_ids(), [] as Array[String])
	Research.add_find("well_slab")
	assert_eq(Research.question_ids(), ["grey_year"] as Array[String])
	assert_has(_log, "Neue Frage: Was geschah im Grauen Jahr?")


func test_only_connected_finds_allow_a_reading() -> void:
	_lay("grey_year", ["flood_stone", "well_slab"])
	assert_true(Research.can_interpret("grey_year"))
	Research.add_find("heights")
	Research.toggle_laid("grey_year", "heights")
	assert_false(Research.can_interpret("grey_year"), "Kerben haben damit nichts gemein")
	assert_false(Research.choose_reading("grey_year", "struck"))
	Research.add_find("notice")
	assert_false(Research.toggle_laid("grey_year", "notice"), "höchstens drei")
	Research.toggle_laid("grey_year", "heights")
	assert_true(Research.choose_reading("grey_year", "struck"))


func test_book_never_says_whether_a_reading_is_right() -> void:
	_lay("grey_year", ["flood_stone", "well_slab"])
	_log.clear()
	Research.choose_reading("grey_year", "fever")
	Research.choose_reading("grey_year", "struck")
	assert_eq(_log, [] as Array[String])


func test_new_contradiction_strikes_at_once() -> void:
	_lay("grey_year", ["flood_stone", "well_slab"])
	Research.choose_reading("grey_year", "fever")
	Research.add_find("brew_page")
	assert_eq(Research.reading("grey_year"), "")
	assert_eq(Research.struck("grey_year"), {"fever": "brew_page"})
	assert_has(_log, "Im Buch durchgestrichen: Die Kranken starben.")
	assert_false(Research.choose_reading("grey_year", "fever"), "bleibt gestrichen")


func test_known_contradiction_is_noticed_later() -> void:
	_lay("grey_year", ["flood_stone", "well_slab"])
	Research.choose_reading("grey_year", "river")
	World.advance(Research.RETHINK_MINUTES - 10)
	assert_eq(Research.reading("grey_year"), "river")
	World.advance(20)
	assert_eq(Research.struck("grey_year"), {"river": "flood_stone"})


# --- Antwort der Welt -------------------------------------------------------------


func test_selene_answers_the_reading() -> void:
	Dialog.start("vault_chronicler")
	Dialog._goto("grey")
	assert_eq(Dialog.current_node()["id"], "grey_voice", "ohne Deutung kein Klartext")
	Dialog.end()
	_lay("grey_year", ["flood_stone", "well_slab"])
	Research.choose_reading("grey_year", "fever")
	Dialog.start("vault_chronicler")
	Dialog._goto("menu")
	assert_has(_choice_texts(), "Das Fieber hat die Hundertzwölf geholt.")
	Dialog.end()
	Research.choose_reading("grey_year", "struck")
	Dialog.start("vault_chronicler")
	Dialog._goto("grey")
	assert_eq(Dialog.current_node()["id"], "grey_told")
	Dialog._goto("grey_guilt")
	assert_true(Game.get_flag("knows_grey_year"))


func test_ferryman_and_velmor_answer() -> void:
	_lay("grey_year", ["flood_stone", "well_slab"])
	Research.choose_reading("grey_year", "struck")
	Dialog.start("forest_ferryman")
	Dialog._goto("menu")
	assert_has(_choice_texts(), "Man hat ihre Namen gestrichen. Gestorben ist keiner.")
	Dialog.end()
	_lay("who_strikes", ["st_moos", "letter_abbot"])
	assert_true(Research.choose_reading("who_strikes", "archivist"))
	Dialog.start("vault_boss")
	Dialog._goto("menu")
	assert_has(_choice_texts(), "Bruder Archivar.")


# --- Speicherstände ---------------------------------------------------------------


func test_save_and_load_roundtrip() -> void:
	_lay("grey_year", ["flood_stone", "well_slab"])
	Research.choose_reading("grey_year", "fever")
	Research.add_find("brew_page")
	Research.choose_reading("grey_year", "struck")
	var data: Dictionary = JSON.parse_string(JSON.stringify(Research.save_data()))
	Research.reset()
	Research.load_data(data)
	assert_eq(Research.found_ids(), ["flood_stone", "well_slab", "brew_page"] as Array[String])
	assert_eq(Research.laid("grey_year"), ["flood_stone", "well_slab"] as Array[String])
	assert_eq(Research.reading("grey_year"), "struck")
	assert_eq(Research.struck("grey_year"), {"fever": "brew_page"})
	Research._on_game_loaded(7)
	assert_eq(Research.reading("grey_year"), "struck", "Laden leert das Buch nicht")


func test_unknown_ids_in_a_save_are_ignored() -> void:
	Research.load_data({"found": {"gibt_es_nicht": 1}, "open": {"auch_nicht": {}}})
	assert_eq(Research.found_ids(), [] as Array[String])
	assert_eq(Research.question_ids(), [] as Array[String])


func test_saves_from_before_the_book_load() -> void:
	for version: String in SAVES:
		Research.add_find("heights")  # Rest eines anderen Spiels
		var data: Dictionary = JSON.parse_string(
			FileAccess.get_file_as_string("res://tests/fixtures/save_v%s.json" % version)
		)
		var f := FileAccess.open(SaveSystem.slot_path(7), FileAccess.WRITE)
		f.store_string(JSON.stringify(data))
		f.close()
		assert_eq(SaveSystem.load_game(7), OK, version)
		assert_false(Research.has_find("heights"), "%s: Buch gehört zum Stand" % version)
		for id in Research.found_ids():
			assert_true(
				Dialog.has_seen(Research.get_find(id)["nodes"][0]), "%s: %s" % [version, id]
			)


func test_finds_from_earlier_talks_are_added_silently() -> void:
	Dialog.start("forest_ferryman")
	Dialog._goto("grey")
	Dialog.end()
	Research.reset()
	_log.clear()
	Research._on_game_loaded(7)
	assert_true(Research.has_find("st_list"))
	assert_eq(_log, [] as Array[String])


func test_new_game_starts_with_an_empty_book() -> void:
	var main: Node = load("res://scenes/main/main.tscn").instantiate()
	add_child_autofree(main)
	await wait_process_frames(2)
	Research.add_find("heights")
	Quests.start("forest_herbs")
	main.start_game()
	assert_false(Research.has_find("heights"))
	assert_false(Quests.is_active("forest_herbs"))


# --- Ansicht ----------------------------------------------------------------------


func test_book_pages_fit() -> void:
	var book: Control = BookScene.instantiate()
	add_child_autofree(book)
	for id: String in Research.finds:
		Research.add_find(id, true)
	for q in DialogData.list_ids(DialogData.QUEST_DIR):
		Quests.start(q)
		for n in Quests.stage_count(q):
			Quests.set_stage(q, n)
	assert_gt(Quests.active_quests().size(), 0)
	book.open()
	for tab: int in [book.Tab.TASKS, book.Tab.FINDS]:
		book.show_tab(tab)
		assert_false(book._rows.is_empty())
		for i in book._rows.size():
			book.select(i)
			await wait_process_frames(2)
			var key: String = book._key(book._rows[i])
			var used: Control = book._page
			if tab == book.Tab.TASKS:  # lange Verläufe scrollen, das Offene steht oben
				used = book._page.get_node_or_null("Todo")
				if used == null:
					continue
				assert_lte(used.get_rect().end.y, book.RIGHT.size.y, key)
			assert_lte(used.size.y, book.RIGHT.size.y, key)
	for b: Button in book._tabs:
		var font := b.get_theme_font("font")
		var text := "• " + b.text.trim_prefix("• ")
		var width := font.get_string_size(text, 0, -1, b.get_theme_font_size("font_size")).x
		assert_lte(width + 4.0, b.size.x, text)
	for qid in Research.question_ids():
		for id: String in Research.get_question(qid)["appears"]["finds"].slice(0, 3):
			Research.toggle_laid(qid, id)
		book._question = qid
		book.show_tab(book.Tab.QUESTIONS)
		await wait_process_frames(2)
		assert_lte(book._page.size.y, book.RIGHT.size.y, qid)
	book.close()


func test_book_keys_lay_and_choose() -> void:
	var book: Control = BookScene.instantiate()
	add_child_autofree(book)
	Research.add_find("flood_stone")
	Research.add_find("well_slab")
	book.open()
	book.show_tab(book.Tab.QUESTIONS)
	book.select(1)
	book._activate()
	book.select(2)
	book._activate()
	assert_eq(Research.laid("grey_year").size(), 2)
	book.choose(2)
	assert_eq(Research.reading("grey_year"), "struck")
	book.close()
	assert_false(Game.is_input_blocked())


# --- Neuigkeiten --------------------------------------------------------------------


func test_news_mark_until_book_is_opened() -> void:
	var mark := UiNewsMark.new()
	add_child_autofree(mark)
	assert_false(mark.visible)
	var ids: Array = Research.finds.keys()
	Research.add_find(ids[0], true)
	assert_eq(Research.news_count(), 0, "still nachgetragen ist keine Neuigkeit")
	Research.add_find(ids[1])
	Quests.start("main_names")
	Research.add_find(ids[2])
	assert_eq(mark.count, Research.news_count())
	assert_gte(mark.count, 3)
	assert_true(mark.visible)
	var book: Control = BookScene.instantiate()
	add_child_autofree(book)
	book.open()
	assert_false(mark.visible, "aufgeschlagen: Siegel weg")
	assert_eq(book._selected_row().get("id", ""), ids[2], "neuester Eintrag aufgeschlagen")
	assert_true(Research.is_unread(ids[1]), "nicht angesehen: im Buch weiter markiert")
	assert_true(str(book._tabs[book.Tab.TASKS].text).begins_with("•"))
	book.show_tab(book.Tab.TASKS)
	book.show_tab(book.Tab.FINDS)
	assert_false(str(book._tabs[book.Tab.TASKS].text).begins_with("•"), "gelesen")
	book.close()


func test_news_survive_saving() -> void:
	var ids: Array = Research.finds.keys()
	Research.add_find(ids[0])
	Quests.start("main_names")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(Research.save_data()))
	var n := Research.news_count()
	Research.reset()
	assert_eq(Research.news_count(), 0)
	Research.load_data(saved)
	assert_eq(Research.news_count(), n)
	assert_eq(Research.latest_news(), "quest:main_names")
	assert_true(Research.is_unread("quest:main_names"))
	saved.erase("news")
	Research.load_data(saved)
	assert_eq(Research.news_count(), 0, "ältere Stände: kein Siegel")


## Im Spiel sitzt die Laufsteuerung hinter dem Buch im Baum und bekommt Tasten zuerst.
func test_book_keys_work_next_to_player_controller() -> void:
	var book: Control = BookScene.instantiate()
	add_child_autofree(book)
	add_child_autofree(PlayerController.new())
	book.open()
	var ev := InputEventKey.new()
	ev.keycode = KEY_RIGHT
	ev.physical_keycode = KEY_RIGHT
	ev.pressed = true
	get_viewport().push_input(ev)
	assert_eq(book.current_tab(), book.Tab.FINDS)
	book.close()
