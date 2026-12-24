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
	Dialog.end()  # Beobachtung am Startplatz schließen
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
	assert_eq(r, Rect2(120, 206, 400, 150), "Box in der Mitte unten (#84)")
	assert_eq(r.get_center().x, layout.dungeon_view.get_global_rect().get_center().x)


## Alle ausgelieferten Dialogtexte passen ungekürzt in die Box, Antworten bleiben sichtbar.
func test_all_dialog_texts_fit() -> void:
	var box: Control = layout.dialog_box
	bar.push_text(&"t")
	var label: Label = box.get_node("%TextLabel")
	var scroll: Control = box.get_node("%Choices").get_parent()
	var count := 0
	for file in DirAccess.get_files_at("res://data/dialogs"):
		if not file.ends_with(".json"):
			continue
		var data: Variant = JSON.parse_string(
			FileAccess.get_file_as_string("res://data/dialogs/" + file)
		)
		for text: String in _texts(data):
			box.call("show_node", {"speaker": "A", "text": text, "choices": []})
			count += 1
			assert_true(
				label.get_visible_line_count() >= label.get_line_count(), file + ": " + text
			)
			assert_true(scroll.size.y >= 24.0, "Platz für Antworten")
	assert_gt(count, 100)
	box.call("close")
	bar.pop_text(&"t")


## Auch der erste Text nach dem Start (Feld war noch nie sichtbar) steht ganz da.
func test_first_long_text_is_not_cut() -> void:
	var arrive: Array = SceneFlavor.load_data("forest")["arrive"]["forest_1"][0]
	Dialog.show_text(" ".join(PackedStringArray(arrive)))
	await wait_process_frames(2)
	var label: Label = layout.dialog_box.get_node("%TextLabel")
	assert_gt(label.get_line_count(), 4)
	assert_eq(label.get_visible_line_count(), label.get_line_count())


func _ask_node(text: String, count: int) -> Dictionary:
	var choices: Array = []
	for i in count:
		choices.append({"text": "Antwort"})
	return {"speaker": "A", "text": text, "choices": choices, "can_ask": true}


## Kurzer Text, viele Antworten: Sie rücken nach oben und sind alle ganz zu sehen.
func test_answers_use_free_text_space() -> void:
	bar.push_text(&"t")
	var box: Control = layout.dialog_box
	var scroll: Control = box.get_node("%Choices").get_parent()
	box.call("show_node", _ask_node("Was darf es sein?", 6))
	box.call("_finish_typing")
	await wait_process_frames(2)
	assert_gte(scroll.size.y, float(box.call("choices_height")))
	assert_lte(scroll.get_rect().end.y, (box.get_node("%AskEdit") as Control).position.y)


## Passt nicht alles, stehen nur ganze Zeilen da, und die Auswahl scrollt mit.
func test_answers_scroll_in_whole_rows() -> void:
	bar.push_text(&"t")
	var box: Control = layout.dialog_box
	var choices: Control = box.get_node("%Choices")
	var scroll: ScrollContainer = choices.get_parent()
	box.call("show_node", _ask_node("Der Weg ist lang und dunkel. ".repeat(9), 9))
	box.call("_finish_typing")
	await wait_process_frames(2)
	var row := (choices.get_child(0) as Control).size.y
	assert_eq(fmod(scroll.size.y, row), 0.0)
	box.call("move_selection", -1)
	await wait_process_frames(2)
	var last := choices.get_child(8) as Control
	assert_true(scroll.get_global_rect().encloses(last.get_global_rect()))


## Esc im Gespräch: Das Pausemenü hat die ganze Mitte, danach geht das Gespräch weiter.
func test_pause_covers_dialog() -> void:
	Dialog.show_text("Test")
	layout.open_pause()
	assert_false(bar.text_host.visible)
	assert_eq(layout.game_frame.mode, UiBottomBar.Mode.CONTROLS)
	assert_true(Dialog.is_active())
	layout.screens.close_all()
	assert_true(bar.is_text_mode())
	assert_true(layout.dialog_box.is_visible_in_tree())


## Szenentexte passen ganz auf eine Seite, „Weiter“ bleibt sichtbar.
func test_all_scene_texts_fit() -> void:
	var box: Control = layout.dialog_box
	bar.push_text(&"t")
	var label: Label = box.get_node("%TextLabel")
	for biome: String in [
		"forest", "cellar", "vault", "inn", "tower", "town", "pass", "moor", "bridge"
	]:
		var data := SceneFlavor.load_data(biome)
		var pages: PackedStringArray = []
		for paragraphs: Array in data["arrive"].values():
			for p: Array in paragraphs:
				pages.append(" ".join(PackedStringArray(p)))
		for p: Array in data["places"].values():
			pages.append("\n".join(PackedStringArray(p)))
		for lists: Dictionary in data["sight"].values() + [data["walk"]]:
			for list: Array in lists.values():
				for p: Array in list:
					pages.append("\n".join(PackedStringArray(p)))
		for text in pages:
			box.call("show_node", {"speaker": "", "text": text, "choices": []})
			assert_true(label.get_visible_line_count() >= label.get_line_count(), text)
	box.call("close")
	bar.pop_text(&"t")


func _texts(v: Variant) -> Array[String]:
	var out: Array[String] = []
	if v is Dictionary:
		if v.get("text") is String:
			out.append(v["text"])
		for k: Variant in v:
			out.append_array(_texts(v[k]))
	elif v is Array:
		for e: Variant in v:
			out.append_array(_texts(e))
	return out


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


func test_flavor_pages_are_clicked_through() -> void:
	bar.show_flavor("Ein Ast knackt...\n\nDann noch einer.")
	assert_eq(Dialog.current_node()["text"], "Ein Ast knackt...")
	Dialog.choose(0)
	assert_eq(Dialog.current_node()["text"], "Dann noch einer.")
	assert_true(bar.is_text_mode())
	Dialog.choose(0)
	assert_false(Dialog.is_active())
	assert_false(bar.is_text_mode())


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
