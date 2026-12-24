extends Node
## UI-Screenshots für Doku/Review (Bereich UI). Braucht echtes Rendering:
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 \
##       res://scenes/ui/dev/ui_screenshots.tscn -- --out=docs/images
## Optional: --only=layout,inventory  --party6 (volle Gruppe)  --contrast (hoher Kontrast)

const SCALE := 2

var out_dir := "user://screenshots"
var only: PackedStringArray = []
## Optional Wetter/Uhrzeit für die Aufnahmen (#76/#77/#78)
var weather := ""
var hour := -1.0
var main: Node
var layout: GameLayout

## Gegnergruppe für das Kampfbild (z. B. --group=forest_ogre)
var group := "forest_wolves"
## Bildfolge der Kampfanimation (mit `--fixed-fps 20` vor der Szene), z. B. --anim=120
var anim_frames := 0
var party6 := false
var contrast := false


func _ready() -> void:
	DebugTools.force_cheats(0)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.substr(6)
		elif arg.begins_with("--only="):
			only = arg.substr(7).split(",")
		elif arg.begins_with("--weather="):
			weather = arg.substr(10)
		elif arg.begins_with("--group="):
			group = arg.substr(8)
		elif arg.begins_with("--anim="):
			anim_frames = int(arg.substr(7))
		elif arg.begins_with("--hour="):
			hour = float(arg.substr(7))
		elif arg == "--party6":
			party6 = true
		elif arg == "--contrast":
			contrast = true
	if (
		out_dir.is_relative_path()
		and not out_dir.begins_with("res://")
		and not out_dir.begins_with("user://")
	):
		out_dir = ProjectSettings.globalize_path("res://").path_join(out_dir)
	DirAccess.make_dir_recursive_absolute(out_dir)
	# Mocks nur, falls die echten Autoloads fehlen (UiData entscheidet selbst)
	await _run()
	get_tree().quit()


func _run() -> void:
	main = load("res://scenes/main/main.tscn").instantiate()
	add_child(main)
	await _settle()
	layout = main.get_node("GameLayout")
	_flavor().set_process(false)  # Beobachtungen nur in _record_scene
	Dialog.end()
	if hour >= 0.0:
		World.set_time_of_day(hour)
	if not weather.is_empty():
		World.set_weather(weather, 10000)
	var dbg := main.get_node_or_null("DebugOverlay") as CanvasLayer
	if dbg:
		dbg.visible = false
	if contrast:
		UiSettings.set_value("high_contrast", true, true)
	_decorate_party()
	layout.party_bar.refresh()
	Game.mover.place(Vector2i(3, 21), Dir.N)  # im sicheren Lager, sonst beginnt ein Kampf
	Game.mover.perform(GridMover.Action.FORWARD)
	Game.mover.perform(GridMover.Action.FORWARD)
	# etwas erkunden für die Automap
	for a in [0, 0, 4, 0, 0, 0, 5, 0, 0, 5, 0, 0, 0]:
		Game.mover.perform(a)
	UiAutomapNotes.get_instance().set_note(Game.map.id, Vector2i(1, 5), "Fass mit Pfeilen")
	Events.log_message("Spielstand geladen.", "system")
	Events.log_message("12 Gold", "loot")
	Events.log_message("Eine Ratte greift an! Brann trifft für 4 Schaden.", "combat")
	Events.log_message("Ilsa ist vergiftet.", "warning")
	await _shot("layout")
	for spec: Array in [
		["inventory", 0],
		["character", 0],
		["level_up", 0],
		["automap", null],
		["idle", null],
		["pause", null],
		["options", null],
		["save_slots", null],
		["credits", null],
		["spellbook", null],
		["game_over", null],
	]:
		if not _wanted(spec[0]):
			continue
		if layout.screens.get_screen(spec[0]) == null:
			continue
		layout.screens.open(spec[0], spec[1])
		await _shot(spec[0])
		layout.screens.close_all()
	if _wanted("offline_report"):
		layout.show_offline_report(UiData.idle().compute_offline(3 * 3600 + 25 * 60))
		layout.screens.get_screen("offline_report").get("_text").skip()
		await _shot("offline_report")
		layout.screens.close_all()
	# Text-Modus des unteren Rands (#72): Dialog mit Antworten und Flavor-Text
	if _wanted("dialog") and layout.dialog_box:
		Dialog.start("demo", "")
		layout.dialog_box.call("_finish_typing")
		await _shot("dialog")
		layout.open_pause()
		await _shot("dialog_pause")
		layout.screens.close_all()
		Dialog.end()
	# Längster Text plus viele Antworten: Text wächst, Antworten scrollen (#84)
	if _wanted("dialog_long") and layout.dialog_box:
		var choices: Array = []
		for i in 5:
			choices.append({"text": "Antwort Nummer %d, etwas länger formuliert" % (i + 1)})
		var text := "Der Weg ist lang und dunkel, und wer ihn geht, geht ihn allein. ".repeat(5)
		layout.bottom.push_text(&"shot")
		var node := {"speaker": "Sprecher", "text": text, "choices": choices, "can_ask": true}
		layout.dialog_box.call("show_node", node)
		layout.dialog_box.call("_finish_typing")
		await _shot("dialog_long")
		layout.dialog_box.call("close")
		layout.bottom.pop_text(&"shot")
	if _wanted("flavor") and layout.dialog_box:
		layout.bottom.show_flavor("Hier ruht Alrik, der Müller.\nEr grub zu tief.", "Grabstein")
		layout.dialog_box.call("_finish_typing")
		await _shot("flavor")
		Dialog.end()
	if _wanted("news"):
		await _record_news()
	if _wanted("journal") and layout.journal:
		await _record_book()
	if _wanted("start"):  # Spielanfang ohne Erzähler, danach der gelesene Aushang
		main.start_game()
		World.set_time_of_day(15.0)
		await _shot("start")
		Game.mover.perform(GridMover.Action.FORWARD)
		Game.mover.perform(GridMover.Action.TURN_RIGHT)
		Events.interact_requested.emit(Game.mover.front_cell(), Dir.E)
		layout.dialog_box.call("_finish_typing")
		await _shot("start_notice")
	if _wanted("inn"):
		await _record_inn()
	if _wanted("tower"):
		await _record_tower()
	if _wanted("scene"):
		await _record_scene()
	if _wanted("contrast"):
		UiSettings.set_value("high_contrast", true, true)
		await _shot("contrast")
		UiSettings.set_value("high_contrast", false, true)
	# Normale Bilder ohne Cheat-Schalter, „combat_cheat“ zeigt ihn
	if _wanted("combat"):
		# Echter Kampf, falls Kampf + Kampf-UI vorhanden, sonst nur der HUD-Modus
		if layout.combat_ui and UiData.autoload("Combat").has_method("start_encounter"):
			Events.encounter_triggered.emit({"group": group, "source": "map"})
			for i in 30:
				await get_tree().process_frame
		else:
			Game.mode = Game.Mode.COMBAT
		await _shot("combat")
		if only.has("combat_cheat"):
			DebugTools.force_cheats(1)
			var cheat := layout.combat_ui.find_child("WinCheat", true, false) as CombatWinCheat
			cheat.refresh()
			await _shot("combat_cheat")
		if anim_frames > 0:
			await _record_combat()
		var combat := UiData.autoload("Combat")
		if combat and combat.has_method("in_combat") and combat.call("in_combat"):
			combat.call("finish")
		Game.mode = Game.Mode.EXPLORE
	if _wanted("title") and main.has_method("show_title"):
		main.call("show_title")
		await _shot("title")
		if _wanted("party_setup"):
			main.call("begin_new_game")
			await _shot("party_setup")


## Bildfolge: erst Ruhe, dann verteidigt sich die Gruppe jede Runde und die Gegner greifen an.
## Forscherbuch mit Funden aus allen Gebieten, einer offenen und einer gestrichenen Deutung.
## Spielstart: Gästebuch, Zimmer, Schwelle im Wald.
func _record_inn() -> void:
	main.call("begin_new_game")
	await _shot("inn_creation")
	main.creation_scene.confirm()
	await get_tree().create_timer(1.0).timeout  # Einblenden aus Schwarz
	await _shot("inn_start")
	_put(Vector2i(3, 3), Dir.N)
	Events.interact_requested.emit(Game.mover.front_cell(), Dir.N)
	layout.dialog_box.call("_finish_typing")
	await _shot("inn_note")
	layout.dialog_box.call("confirm")
	_put(Vector2i(3, 4), Dir.E)
	Events.interact_requested.emit(Game.mover.front_cell(), Dir.E)
	layout.dialog_box.call("_finish_typing")
	await _shot("inn_book")
	layout.dialog_box.call("confirm")
	_put(Vector2i(3, 3), Dir.S)
	await _shot("inn_door")
	_put(Vector2i(4, 2), Dir.N)
	await _shot("inn_chalk")
	Events.map_change_requested.emit("forest_1", Vector2i(3, 20), Dir.N)
	await get_tree().create_timer(0.5).timeout
	await _shot("inn_outside")
	_put(Vector2i(3, 20), Dir.S)
	await _shot("inn_threshold")


## Erster Turm: Weg vom Lager, Tor am Tag, erste Nacht, Innenraum, Rückweg.
func _record_tower() -> void:
	main.start_game()
	_put(Vector2i(11, 21), Dir.N)
	await _shot("tower_path")
	_put(Vector2i(9, 22), Dir.N)
	await _shot("tower_far")
	_put(Vector2i(9, 20), Dir.N)
	await _shot("tower_day")
	_put(Vector2i(9, 18), Dir.N)
	Events.interact_requested.emit(Game.mover.front_cell(), Dir.N)
	layout.dialog_box.call("_finish_typing")
	await _shot("tower_gate")
	layout.dialog_box.call("confirm")
	Party.inventory.add_item("iron_ruler", 1)
	Events.interact_requested.emit(Game.mover.front_cell(), Dir.N)
	World.set_weather("clear", 10000)  # der Sprung in die Nacht würfelt neues Wetter
	layout.dialog_box.call("_finish_typing")
	await _shot("tower_open")
	layout.dialog_box.call("confirm")
	_put(Vector2i(9, 20), Dir.N)
	await _shot("tower_night")
	Events.map_change_requested.emit("tower_1", Vector2i(4, 5), Dir.N)
	await get_tree().create_timer(0.5).timeout
	await _shot("tower_inside")
	_put(Vector2i(1, 3), Dir.W)
	await _shot("tower_window")
	_put(Vector2i(7, 3), Dir.E)
	await _shot("tower_marks")
	Events.map_change_requested.emit("forest_1", Vector2i(10, 20), Dir.E)
	await get_tree().create_timer(0.5).timeout
	await _shot("tower_way_back")
	for id: String in ["pin_table", "slit_window", "wall_marks", "tower_gate"]:
		Research.add_find(id, true)
	layout.open_journal()
	layout.journal.call("show_tab", 1)
	await _shot("tower_book")
	layout.journal.call("close")


func _flavor() -> SceneFlavor:
	return main.find_child("SceneFlavor", true, false) as SceneFlavor


## Beobachtungen im Wald: Lagerfeuer, Gegner am Tag und in der Nacht, etwas am Weg.
func _record_scene() -> void:
	main.start_game()
	var flavor := _flavor()
	flavor.rng.seed = 7
	await _shot_scene("scene_camp")
	_put(Vector2i(11, 19), Dir.N)
	await _shot_scene("scene_wolf")
	_put(Vector2i(19, 6), Dir.N)
	await _shot_scene("scene_ogre")
	flavor.data["walk_min_steps"] = 0
	flavor.data["walk_chance"] = 1.0
	_put(Vector2i(3, 14), Dir.N)
	await _shot_scene("scene_walk")
	World.release_night()
	World.set_weather("clear", 10000)
	_put(Vector2i(21, 20), Dir.N)
	await _shot_scene("scene_night")
	Game.load_map("cellar_1", Vector2i(18, 18), Dir.S)
	flavor._look()
	await _shot_scene("scene_cellar")
	Game.load_map("vault_1", Vector2i(15, 19), Dir.S)
	flavor._look()
	await _shot_scene("scene_vault")
	for id: String in ["inn_1", "town_1", "crypt_1", "tower_1", "pass_1", "moor_1", "bridge_1"]:
		Game.load_map(id)
		await _shot_scene("scene_" + id)


func _shot_scene(shot: String) -> void:
	while Game.is_input_blocked():  # Kartenwechsel
		await get_tree().process_frame
	_flavor().flush()
	layout.dialog_box.call("_finish_typing")
	await _shot(shot)
	var page := 1
	while Dialog.is_active():
		layout.dialog_box.call("confirm")
		if Dialog.is_active():
			page += 1
			layout.dialog_box.call("_finish_typing")
			if _wanted("scene_pages"):
				await _shot("%s_%d" % [shot, page])


func _put(cell: Vector2i, facing: int) -> void:
	Game.mover.place(cell, facing)
	Events.player_moved.emit(cell, facing)


## Siegel am Buch-Knopf und die markierten Einträge im Buch
func _record_news() -> void:
	Research.reset()
	for id: String in Research.finds.keys().slice(0, 6):
		Research.add_find(id, true)
		Research.mark_read(id)
	for id: String in Research.finds.keys().slice(6, 8):
		Research.add_find(id)
	Quests.start("main_names")
	Research.add_find(Research.finds.keys()[8])
	await get_tree().create_timer(0.3).timeout
	await _shot("news")
	layout.open_journal()
	await _shot("news_book")
	layout.journal.call("close")


func _record_book() -> void:
	Research.reset()
	for id: String in Research.finds:
		if id != "st_grey":
			Research.add_find(id, true)
	for q in ["main_names", "forest_prisoner", "forest_ferryman", "cellar_ghost"]:
		Quests.start(q)
	Quests.set_stage("main_names", 1)
	Quests.set_stage("main_names", 2)
	Quests.complete("forest_prisoner")
	layout.open_journal()
	var book := layout.journal
	book.call("show_tab", 1)
	book.call("select", 11)
	await _shot("journal")
	Research.toggle_laid("grey_year", "well_slab")
	Research.toggle_laid("grey_year", "tablet_112")
	Research.toggle_laid("grey_year", "brew_page")
	Research.choose_reading("grey_year", "fever")
	Research._strike("grey_year", "fever", "brew_page")
	Research.choose_reading("grey_year", "struck")
	book.call("show_tab", 2)
	book.call("select", 14)
	await _shot("journal_question")
	book.call("show_tab", 0)
	book.call("select", 0)
	await _shot("journal_tasks")
	UiSettings.set_value("high_contrast", true, true)
	book.call("show_tab", 2)
	await _shot("journal_contrast")
	UiSettings.set_value("high_contrast", false, true)
	book.call("close")


func _record_combat() -> void:
	var ui := layout.combat_ui as CombatUI
	for i in anim_frames:
		if i >= anim_frames / 6:
			while ui.phase == CombatUI.Phase.INPUT:
				ui._choose(1)
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png(out_dir.path_join("anim_%03d.png" % i))


## Etwas Abwechslung für die Bilder: Schaden, Status, freie Punkte, Lager.
func _decorate_party() -> void:
	if party6:
		for id: String in ["mage", "rogue"]:
			Party.add_member(CharacterGenerator.create("Neu %s" % id, id))
	var members := UiData.members()
	if members.size() >= 2:
		members[0].hp = maxi(1, int(members[0].hp_max * 0.7))
		members[0].attribute_points = 2
		members[1].status["poison"] = {"turns": 3, "power": 2, "source": "spinne"}
	var inv := UiData.inventory()
	for item_id in ["long_sword", "leather_cap", "potion_heal", "potion_mana"]:
		if inv and not UiData.item_data(item_id).is_empty():
			inv.add_item(item_id, 1)
	var idle := UiData.idle()
	if idle and "resources" in idle:
		for r: String in idle.resources:
			idle.resources[r] = float(idle.resources[r]) + 180.0


func _wanted(shot: String) -> bool:
	return only.is_empty() or only.has(shot)


func _settle() -> void:
	for i in 4:
		await RenderingServer.frame_post_draw


func _shot(shot: String) -> void:
	if not _wanted(shot):
		return
	await _settle()
	var img := get_viewport().get_texture().get_image()
	if img.get_width() == 640:
		img.resize(img.get_width() * SCALE, img.get_height() * SCALE, Image.INTERPOLATE_NEAREST)
	var path := out_dir.path_join("ui_%s.png" % shot)
	img.save_png(path)
	print("saved ", path)
