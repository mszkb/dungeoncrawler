extends GutTest
## Aufgabenliste (Quests.todo) und unterstrichene Stichwörter (DialogKeywords).

const MockParty := preload("res://tests/dialog/mocks/mock_party.gd")
const BookScene := preload("res://scenes/dialog/journal.tscn")

var _party: RefCounted


func before_each() -> void:
	_reset()
	_party = MockParty.new()
	Dialog.party = _party
	Quests.party = _party


func after_each() -> void:
	Dialog.party = null
	Quests.party = null
	_reset()


func _reset() -> void:
	Game.reset()
	Dialog.reset()
	Quests.reset()
	Research.reset()


# --- Aufgaben ---------------------------------------------------------------------


func test_every_stage_says_what_is_open() -> void:
	for id: String in DialogData.list_ids(DialogData.QUEST_DIR):
		assert_eq(DialogData.validate_quest(Quests.get_quest(id)), [] as Array[String], id)
		Quests.start(id)
		for n in Quests.stage_count(id):
			Quests.set_stage(id, n)
			var todo := Quests.todo(id)
			assert_false(todo.is_empty(), "%s Stufe %d" % [id, n])
			assert_ne(todo, Quests.stage_text(id, n), "%s Stufe %d: eigener Satz" % [id, n])
		Quests.complete(id)
		assert_eq(Quests.todo(id), "", "erledigt")


func test_todo_follows_the_inventory() -> void:
	Quests.start("cellar_ghost")
	assert_eq(Quests.todo("cellar_ghost"), "Den Ring im Keller suchen.")
	_party.inventory.add_item("ulf_ring", 1)
	assert_eq(Quests.todo("cellar_ghost"), "Ulf den Ring bringen.")
	Quests.start("forest_ferryman")
	var search := Quests.todo("forest_ferryman")
	_party.inventory.add_item("note_oda", 1)
	assert_ne(Quests.todo("forest_ferryman"), search, "ein Name lässt sich rufen")
	Game.set_flag("ferry_oda", true)
	Quests.advance("forest_ferryman")
	assert_eq(Quests.todo("forest_ferryman"), search, "gerufen: weitersuchen")


func test_todo_without_own_sentence_uses_the_note() -> void:
	Quests.register_quest({"id": "t_plain", "title": "T", "stages": ["Notiz"]})
	Quests.start("t_plain")
	assert_eq(Quests.todo("t_plain"), "Notiz")
	assert_eq(Quests.todo("gibt_es_nicht"), "")


func test_todo_needs_a_sentence_for_every_case() -> void:
	var quest := {"id": "t", "title": "T", "stages": [{"text": "a", "todo": []}]}
	assert_eq(DialogData.validate_quest(quest).size(), 1)
	quest["stages"][0]["todo"] = [{"if": {"flag": "x"}, "text": "b"}]
	assert_eq(DialogData.validate_quest(quest).size(), 1)


## Gespeichert wird nur die Stufe: Alte Stände bekommen den Satz ohne Umbau.
func test_old_save_gets_the_task_list() -> void:
	Quests.load_data(
		{"states": {"main_names": {"state": "active", "stage": 1, "order": 1}}, "log": []}
	)
	assert_string_contains(Quests.todo("main_names"), "Krummen Krugs")
	var book: Control = BookScene.instantiate()
	add_child_autofree(book)
	book.open()
	assert_eq(book.current_tab(), book.Tab.TASKS, "erstes Register")
	assert_string_contains(book._rows[0]["rich"].text, Quests.todo("main_names"))
	book.close()


# --- Stichwörter ------------------------------------------------------------------


## Texte, die im Buch unterstrichen werden: [[Eintrag, Text]]
func _book_texts() -> Array:
	var out := []
	for id: String in Research.finds:
		var f := Research.get_find(id)
		for key in ["text", "note"]:
			out.append([id, DialogData.localize(f[key])])
	for id: String in DialogData.list_ids(DialogData.QUEST_DIR):
		var q := Quests.get_quest(id)
		for key in ["description", "done_text", "fail_text"]:
			out.append(["quest:" + id, DialogData.localize(q.get(key, ""))])
		for s: Dictionary in q["stages"]:
			out.append(["quest:" + id, DialogData.localize(s["text"])])
			var todos: Array = s["todo"] if s["todo"] is Array else [{"text": s["todo"]}]
			for t: Dictionary in todos:
				out.append(["quest:" + id, DialogData.localize(t["text"])])
	return out


## Jedes unterstrichene Wort in ein echtes Gespräch eingetippt: Eine Figur versteht es.
func test_every_underlined_word_is_understood() -> void:
	var words := {}
	for pair: Array in _book_texts():
		for w in DialogKeywords.words(pair[1], pair[0]):
			words[w] = pair[0]
	assert_gt(words.size(), 30)
	for w: String in words:
		var understood := false
		for id: String in DialogData.list_ids(DialogData.DIALOG_DIR):
			if id == "demo" or not DialogData.load_dialog(id).has("keywords"):
				continue
			Dialog.reset()
			Dialog.start(id)
			understood = Dialog.ask(w)
			Dialog.end()
			if understood:
				break
		assert_true(understood, "%s (%s)" % [w, words[w]])


func test_marks_names_not_everyday_words() -> void:
	assert_eq(
		DialogKeywords.mark("„Lehrling Hemmo Traut.“ Er ging weg."),
		"„Lehrling [u]Hemmo Traut[/u].“ Er ging weg."
	)
	assert_eq(DialogKeywords.words("Wer drei Krüge hebt, kennt den Weg."), [] as Array[String])
	assert_eq(DialogKeywords.words("Im Grauen Jahr"), ["Grauen Jahr"] as Array[String])
	assert_eq(DialogKeywords.words("Velmors Lineal"), [] as Array[String], "nur ganze Wörter")


func test_marks_each_word_once_and_skips_other_meanings() -> void:
	assert_eq(DialogKeywords.words("Velmor. Velmor!"), ["Velmor"] as Array[String])
	assert_eq(DialogKeywords.words("Moos überall", "tower_gate"), [] as Array[String])
	assert_eq(DialogKeywords.words("Moos überall"), ["Moos"] as Array[String])


func test_brackets_stay_text() -> void:
	assert_eq(DialogKeywords.mark("[b]Selene"), "[lb]b][u]Selene[/u]")


func test_book_underlines_finds_and_explains_it() -> void:
	Research.add_find("st_velmor", true)
	Research.add_find("iron_rod", true)
	var book: Control = BookScene.instantiate()
	add_child_autofree(book)
	book.open()
	book.show_tab(book.Tab.FINDS)
	book.select(1)
	assert_string_contains(book._page.get_node("Quote").text, "[u]Velmor[/u]")
	assert_eq(book._hint.text, book.HINT_KEYWORDS)
	book.select(0)
	assert_eq(book._hint.text, book.HINTS[book.Tab.FINDS], "nichts unterstrichen")
	book.close()
