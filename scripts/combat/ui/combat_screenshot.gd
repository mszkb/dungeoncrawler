extends Node
## Screenshots der Kampf-UI (#38) für docs/images. Braucht echtes Rendering:
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 \
##       res://scenes/combat/combat_screenshot.tscn -- --out=docs/images

const UI_SCENE := preload("res://scenes/combat/combat_ui.tscn")

var out_dir := "user://screenshots"


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.substr(6)
	if not out_dir.is_absolute_path():
		out_dir = ProjectSettings.globalize_path("res://").path_join(out_dir)
	DirAccess.make_dir_recursive_absolute(out_dir)
	await _run()
	get_tree().quit()


func _run() -> void:
	Combat.rng.seed = 4
	var ui: CombatUI = UI_SCENE.instantiate()
	ui.demo_group = "forest_bandits"
	add_child(ui)
	ui._start_standalone()
	await _frames(10)
	await _shot("combat_menu")
	ui._choose(0)
	await _frames(4)
	await _shot("combat_target")
	ui._commit(ui._pending_cmd.duplicate())
	ui._choose(0)
	ui._commit(ui._pending_cmd.duplicate())
	ui._open_menu("spell")
	ui._choose(0)
	ui._commit(ui._pending_cmd.duplicate())
	ui._choose(1)
	await _wait_playback(ui, 3)
	await _shot("combat_playback")
	Combat.auto_mode = true
	var guard := 0
	while ui.phase != CombatUI.Phase.DONE and guard < 3000:
		await get_tree().process_frame
		guard += 1
	await _frames(5)
	await _shot("combat_result")


func _wait_playback(ui: CombatUI, events_played: int) -> void:
	var start := ui._events.size()
	var guard := 0
	while ui._events.size() > maxi(0, start - events_played) and guard < 600:
		await get_tree().process_frame
		guard += 1
	await _frames(6)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(out_dir.path_join(shot_name + ".png"))
	print("Screenshot: ", shot_name)
