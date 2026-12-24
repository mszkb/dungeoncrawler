extends GutTest
## Dialog-UI (#46) und Journal-Ansicht (#47).

const DialogBoxScene := preload("res://scenes/dialog/dialog_box.tscn")
const JournalScene := preload("res://scenes/dialog/journal.tscn")
const MockParty := preload("res://tests/dialog/mocks/mock_party.gd")

const UI_DIALOG := {
	"id": "t_ui",
	"start": "a",
	"speakers": {"s": {"name": "Sprecher", "portrait": "res://gibt/es/nicht.png"}},
	"speaker": "s",
	"nodes":
	{
		"a":
		{
			"text": "Hallo Welt, dies ist ein langer Text.",
			"choices":
			[
				{"text": "Gesperrt", "if": {"gold": 100}, "show_disabled": true, "next": "end"},
				{"text": "Weiter zu B", "next": "b"},
				{"text": "Ende", "next": "end"},
			]
		},
		"b": {"text": "B"},
	},
}

var box: Control


func before_each() -> void:
	Game.reset()
	Game.mode = Game.Mode.EXPLORE
	Dialog.reset()
	Dialog.party = MockParty.new()
	Dialog.register_dialog(UI_DIALOG)
	box = DialogBoxScene.instantiate()
	add_child_autofree(box)


func after_each() -> void:
	Dialog.reset()
	Dialog.party = null
	Game.reset()


func _key(code: Key) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.keycode = code
	ev.pressed = true
	box._input(ev)


func _action(action: StringName) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	box._input(ev)


func test_hidden_until_dialog() -> void:
	assert_false(box.visible)
	Dialog.start("t_ui")
	assert_true(box.visible)
	assert_true(box.is_typing())
	assert_eq(box.choice_texts(), [] as Array[String], "Antworten erst nach dem Text")


func test_typewriter_finishes_over_time() -> void:
	box.chars_per_second = 1000.0
	Dialog.start("t_ui")
	await wait_seconds(0.3)
	assert_false(box.is_typing())
	assert_eq(box.choice_texts().size(), 3)


func test_confirm_skips_typing_then_selects() -> void:
	Dialog.start("t_ui")
	_action(&"ui_accept")
	assert_false(box.is_typing())
	assert_eq(box.choice_texts(), ["1. Gesperrt", "2. Weiter zu B", "3. Ende"] as Array[String])
	assert_eq(box.selected_index(), 1, "erste wählbare Antwort markiert")
	_action(&"ui_accept")
	assert_eq(Dialog.current_node().text, "B")


func test_keyboard_navigation_skips_disabled() -> void:
	Dialog.start("t_ui")
	box.confirm()
	_action(&"ui_down")
	assert_eq(box.selected_index(), 2)
	_action(&"ui_down")
	assert_eq(box.selected_index(), 1, "springt über die gesperrte Antwort")


func test_number_keys_choose() -> void:
	Dialog.start("t_ui")
	box.confirm()
	_key(KEY_1)
	assert_true(Dialog.is_active(), "gesperrte Antwort ignoriert")
	_key(KEY_3)
	assert_false(Dialog.is_active())
	assert_false(box.visible)


func test_auto_choice_has_no_number() -> void:
	Dialog.start("t_ui")
	box.confirm()
	box.select(1)
	box.confirm()
	assert_eq(box.choice_texts(), ["Ende"] as Array[String])


func test_placeholder_portrait() -> void:
	var tex: Texture2D = box.get_portrait("res://gibt/es/nicht.png", "x")
	assert_not_null(tex)
	assert_eq(tex.get_size(), Vector2(64, 64), "Portrait-Fläche 64 px (#80)")
	assert_same(box.get_portrait("res://gibt/es/nicht.png", "x"), tex, "gecacht")


func test_ask_field_only_with_keywords() -> void:
	Dialog.start("t_ui")
	box.confirm()
	assert_false(box.get_node("%AskEdit").visible)
	Dialog.end()
	Dialog.start("demo")
	box.confirm()
	assert_true(box.get_node("%AskEdit").visible)


func test_journal_lists_quests_and_blocks_input() -> void:
	Quests.reset()
	Quests.register_quest({"id": "t_j1", "title": "Nebenaufgabe", "stages": ["S0", "S1"]})
	Quests.register_quest({"id": "t_j2", "title": "Hauptaufgabe", "main": true, "stages": ["H0"]})
	var journal: Control = JournalScene.instantiate()
	journal.handle_toggle_input = false
	add_child_autofree(journal)
	Quests.start("t_j1")
	Quests.start("t_j2")
	Quests.advance("t_j1")
	Research.see_news()  # sonst schlägt das Buch den neuesten Eintrag auf
	journal.show_tab(journal.Tab.TASKS)
	journal.open()
	assert_true(journal.is_open())
	assert_true(Game.is_input_blocked())
	var entry: Dictionary = journal.selected_entry()
	assert_eq(entry.id, "t_j2", "Hauptquest oben")
	journal.select(1)
	var detail: String = journal._page.get_node("Detail").text
	assert_string_contains(detail, "S1")
	assert_string_contains(detail, "[s]S0[/s]")
	assert_string_contains(journal._page.get_node("Todo").text, "S1")
	assert_eq(journal._tabs[0].text, "Aufgaben", "erstes Register")
	Quests.complete("t_j1")
	assert_string_contains(journal._rows[1]["rich"].text, "[s]Nebenaufgabe[/s]")
	assert_null(journal._page.get_node_or_null("Todo"), "erledigt: nichts offen")
	journal.close()
	assert_false(Game.is_input_blocked())
	Quests.reset()
