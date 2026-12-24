extends GutTest
## Gewölbetor in den Kanälen: Schlüssel und Losungswort (`password_dialog`, `password_flag`).

const BoxScene := preload("res://scenes/dialog/dialog_box.tscn")
const GATE := "door_crypt"
const FLAG := "vault_gate_open"
const BEFORE := Vector2i(9, 16)

var objs: DungeonObjects
var _old_dir: String


func before_each() -> void:
	_old_dir = SaveSystem.save_dir
	SaveSystem.save_dir = "user://test_saves/"
	DirAccess.make_dir_recursive_absolute(SaveSystem.save_dir)
	_reset()
	objs = DungeonObjects.new()
	add_child_autofree(objs)
	Game.mode = Game.Mode.EXPLORE
	Game.load_map("cellar_2", BEFORE, Dir.S)


func after_each() -> void:
	SaveSystem.delete_save(7)
	SaveSystem.save_dir = _old_dir
	_reset()


func _reset() -> void:
	Dialog.end()
	Game.reset()
	Dialog.reset()
	Quests.reset()
	Research.reset()
	Party.reset()


func _use_gate() -> void:
	Events.interact_requested.emit(BEFORE + Dir.vec(Dir.S), Dir.S)


func _edge() -> int:
	return Game.map.get_edge(BEFORE, Dir.S)


func test_without_key_nothing_is_asked() -> void:
	_use_gate()
	assert_false(Dialog.is_active())
	assert_eq(_edge(), DungeonMap.Edge.DOOR)
	assert_string_contains(objs.last_messages[-1], "Hauptmann der Wache")


func test_key_alone_does_not_open() -> void:
	Party.inventory.add_item("vault_key", 1)
	_use_gate()
	assert_true(Dialog.is_active())
	assert_true(Dialog.choose(0), "zurücktreten")
	assert_false(Dialog.is_active())
	assert_eq(_edge(), DungeonMap.Edge.DOOR)
	assert_true(Game.map.get_entity(GATE)["props"]["locked"])


func test_wrong_word_costs_nothing_and_can_be_repeated() -> void:
	Party.inventory.add_item("vault_key", 1)
	var hp := Party.members.map(func(m: Character) -> int: return m.hp)
	_use_gate()
	for word in ["Bier", "Hopfen", "Seele"]:
		Dialog.ask(word)
		assert_true(Dialog.is_active())
		assert_true(Dialog.current_node()["can_ask"], "gleich noch einmal")
		assert_eq(_edge(), DungeonMap.Edge.DOOR)
	assert_eq(Party.members.map(func(m: Character) -> int: return m.hp), hp)
	assert_true(Dialog.ask("hopfenseele"))
	assert_eq(_edge(), DungeonMap.Edge.DOOR_OPEN)


func test_right_word_opens_for_good() -> void:
	Party.inventory.add_item("vault_key", 1)
	_use_gate()
	assert_true(Dialog.ask(" „Hopfenseele.“ "))
	assert_eq(_edge(), DungeonMap.Edge.DOOR_OPEN)
	assert_eq(Party.inventory.count("vault_key"), 1)
	Dialog.end()
	_use_gate()
	assert_eq(_edge(), DungeonMap.Edge.DOOR, "zugezogen")
	_use_gate()
	assert_false(Dialog.is_active(), "fragt nicht noch einmal")
	assert_eq(_edge(), DungeonMap.Edge.DOOR_OPEN)


func test_field_is_ready_to_type() -> void:
	Party.inventory.add_item("vault_key", 1)
	var box: Control = BoxScene.instantiate()
	box.chars_per_second = 0.0
	add_child_autofree(box)
	_use_gate()
	assert_true(box._ask_edit.has_focus())
	assert_eq(box._ask_edit.placeholder_text, "Losungswort …")
	box._ask_edit.text_submitted.emit("Hopfenseele")
	assert_eq(_edge(), DungeonMap.Edge.DOOR_OPEN)
	assert_false(box._ask_edit.visible)
	Dialog.end()
	Dialog.start("cellar_ghost")
	assert_false(box._ask_edit.has_focus(), "sonst erst anklicken")
	assert_eq(box._ask_edit.placeholder_text, box.ASK_HINT)


## Speichert wie v0.23.0: Die Tür kannte noch kein Losungswort.
func _save_and_load_as_before(gate_open: bool, map_id := "cellar_2") -> void:
	var fields := ["password_dialog", "password_flag", "look"]
	var p: Dictionary = Game.map.get_entity(GATE)["props"]
	if gate_open:
		p["locked"] = false
		Game.set_edge(BEFORE, Dir.S, DungeonMap.Edge.DOOR_OPEN)
	if map_id != "cellar_2":
		Game.load_map(map_id)
	assert_eq(SaveSystem.save_game(7), OK)
	var path := SaveSystem.slot_path(7)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var state: Dictionary = data["sections"]["game"]["maps"]["cellar_2"]
	for list: Array in [state["entities"], state["base"]["entities"]]:
		for e: Dictionary in list:
			if e["id"] == GATE:
				for f: String in fields:
					e["props"].erase(f)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	Game.reset()
	assert_eq(SaveSystem.load_game(7), OK)


func test_old_save_behind_the_gate_is_not_locked_out() -> void:
	Quests.start("main_names")
	Quests.set_stage("main_names", 3)
	_save_and_load_as_before(true, "vault_1")
	assert_true(Game.get_flag(FLAG))
	assert_eq(Quests.todo("main_names"), "Im Gewölbe die Chronistin suchen.")
	Game.load_map("cellar_2", BEFORE, Dir.S)
	assert_eq(_edge(), DungeonMap.Edge.DOOR_OPEN)
	_use_gate()
	_use_gate()
	assert_false(Dialog.is_active())
	assert_eq(_edge(), DungeonMap.Edge.DOOR_OPEN, "zu und wieder auf")


func test_old_save_before_the_gate_gets_the_question() -> void:
	Party.inventory.add_item("vault_key", 1)
	_save_and_load_as_before(false)
	assert_false(Game.get_flag(FLAG))
	_use_gate()
	assert_eq(Dialog.current_node().get("dialog"), "vault_gate")


func test_word_stays_in_the_book_and_task_says_what_is_missing() -> void:
	Quests.start("main_names")
	Quests.set_stage("main_names", 3)
	assert_string_contains(Quests.todo("main_names"), "Losungswort")
	assert_string_contains(Quests.todo("main_names"), "Braumeister")
	Party.inventory.add_item("ulf_ring", 1)
	Quests.start("cellar_ghost")
	Dialog.start("cellar_ghost")
	Dialog.choose(0)
	assert_true(Research.has_find("password"))
	assert_string_contains(Research.get_find("password")["text"], "Hopfenseele")
	assert_string_contains(Quests.todo("main_names"), "Schlüssel und Losungswort")
	Dialog.end()
	Game.set_flag(FLAG)
	assert_string_contains(Quests.todo("main_names"), "Chronistin")


## Wer das Wort vor v0.24.0 erfahren hat, findet es nach dem Laden im Buch.
func test_old_save_gets_the_find() -> void:
	Party.inventory.add_item("ulf_ring", 1)
	Quests.start("cellar_ghost")
	Dialog.start("cellar_ghost")
	Dialog.choose(0)
	Dialog.end()
	Research._found.erase("password")
	SaveSystem.save_game(7)
	Research.reset()
	SaveSystem.load_game(7)
	assert_true(Research.has_find("password"))
