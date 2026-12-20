extends Control
## Screenshots der Dialog-UI und des Journals (#46, #47) für docs/images.
## Aufruf (echtes Rendering, z. B. unter Xvfb):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 \
##       res://scenes/dialog/dev/dialog_screenshot.tscn -- --out=docs/images

const DialogBoxScene := preload("res://scenes/dialog/dialog_box.tscn")
const JournalScene := preload("res://scenes/dialog/journal.tscn")


class DemoParty:
	extends RefCounted
	var gold := 42
	var members: Array = []


var out_dir := "user://screenshots"


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.substr(6)
	if out_dir.is_relative_path():
		out_dir = ProjectSettings.globalize_path("res://").path_join(out_dir)
	DirAccess.make_dir_recursive_absolute(out_dir)
	await _run()
	get_tree().quit()


func _run() -> void:
	var view := DungeonView.new()
	view.follow_game = false
	view.position = Vector2(80, 8)
	view.size = Vector2(320, 200)
	add_child(view)
	var m := MapLoader.load_map("test_16")
	view.set_map(m)
	view.set_view(Vector2i(1, 1), Dir.E)

	Dialog.party = DemoParty.new()
	Quests.party = Dialog.party
	var box := DialogBoxScene.instantiate()
	box.chars_per_second = 0.0
	add_child(box)
	var journal := JournalScene.instantiate()
	journal.handle_toggle_input = false
	add_child(journal)

	Game.mode = Game.Mode.EXPLORE
	Dialog.start("demo")
	await _shot("dialog_box")
	Dialog.choose(0)  # Shop
	await _shot("dialog_shop")
	Dialog.end()
	Game.reset()
	Game.mode = Game.Mode.EXPLORE
	Dialog.start("forest_hermit", "npc_forest_hermit")
	await _shot("dialog_hermit")
	Dialog.end()

	Quests.start("main_names")
	Quests.advance("main_names")
	Quests.start("forest_herbs")
	Quests.start("forest_prisoner")
	Quests.complete("forest_prisoner")
	journal.open()
	await _shot("journal")
	journal.close()


func _shot(shot_name: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := out_dir.path_join("%s.png" % shot_name)
	img.save_png(path)
	print("Screenshot: ", path, " ", img.get_size())
