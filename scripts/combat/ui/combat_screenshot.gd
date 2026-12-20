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
	Combat.director.rng.seed = 4
	var bg := ColorRect.new()
	bg.color = CombatUI.C_DARK
	bg.size = Vector2(480, 270)
	add_child(bg)
	var view: Control = (
		(load("res://scenes/dungeon/dungeon_view.tscn") as PackedScene).instantiate()
	)
	view.position = Vector2(8, 8)
	view.size = Vector2(320, 200)
	add_child(view)
	var ui: CombatUI = UI_SCENE.instantiate()
	add_child(ui)
	Game.mode = Game.Mode.EXPLORE
	Game.load_map("test_16", Vector2i(1, 5), Dir.N)
	# Sichtbarer Gegner (verfolgt die Party) drei Felder voraus.
	(
		Game
		. map
		. add_entity(
			{
				"id": "bandits_demo",
				"type": "monster_spawn",
				"x": 1,
				"y": 2,
				"props": {"group": "forest_bandits", "move": "chase"},
			}
		)
	)
	Combat._sync_map(Game.map, false)
	await _frames(10)
	await _shot("combat_roamer")
	# Ein Schritt: Gegner springt ein Feld heran (ohne Tween) → Kontakt → Kampf.
	Game.mover.perform(GridMover.Action.FORWARD)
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
	var t0 := Time.get_ticks_msec()
	while ui.phase != CombatUI.Phase.DONE and Time.get_ticks_msec() - t0 < 120000:
		await get_tree().process_frame
	await _frames(5)
	await _shot("combat_result")
	ui._finish()
	await _frames(10)
	await _shot("combat_after")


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
