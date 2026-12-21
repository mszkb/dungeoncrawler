extends Node
## Wald-Screenshots vorher/nachher (offene Optik, Wizardry-7-Stil). Braucht Rendering:
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 \
##       res://tools/forest_shots.tscn -- --out=docs/images --prefix=forest_w7
## Nimmt die Startkarte im Spielrahmen in vier Blickrichtungen auf (2×) und misst
## die Bildzeit der Ego-Ansicht (Mittel über 120 Frames).

var out_dir := "user://screenshots"
var prefix := "forest"
## Uhrzeit für die Aufnahme (-1 = Startzeit), z. B. --hour=21
var hour := -1.0
## Wetter für die Aufnahme, z. B. --weather=rain
var weather := ""
## Nur diese Richtungen (z. B. --dirs=n)
var dirs := "nesw"
## Standort (z. B. --pos=20,15), leer = Kartenstart
var pos := Vector2i(-1, -1)
## Andere Karte (z. B. --map=cellar_1, mit --pos)
var map_id := ""


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.substr(6)
		elif arg.begins_with("--prefix="):
			prefix = arg.substr(9)
		elif arg.begins_with("--hour="):
			hour = float(arg.substr(7))
		elif arg.begins_with("--weather="):
			weather = arg.substr(10)
		elif arg.begins_with("--dirs="):
			dirs = arg.substr(7)
		elif arg.begins_with("--map="):
			map_id = arg.substr(6)
		elif arg.begins_with("--pos="):
			var xy := arg.substr(6).split(",")
			pos = Vector2i(int(xy[0]), int(xy[1]))
	if out_dir.is_relative_path() and not out_dir.begins_with("res://"):
		out_dir = ProjectSettings.globalize_path("res://").path_join(out_dir)
	DirAccess.make_dir_recursive_absolute(out_dir)
	var main: Node = load("res://scenes/main/main.tscn").instantiate()
	add_child(main)
	await _settle()
	var dbg := main.get_node_or_null("DebugOverlay") as CanvasLayer
	if dbg:
		dbg.visible = false
	if hour >= 0.0:
		World.set_time_of_day(hour)
	if not weather.is_empty():
		World.set_weather(weather, 10000)
	if not map_id.is_empty():
		Game.load_map(map_id, pos, Dir.N)
		await get_tree().create_timer(2.5).timeout  # Überblendung abwarten
	if pos.x >= 0:
		Game.mover.place(pos, Game.mover.facing)
		Game.mover.moved.emit(pos, Game.mover.facing)
	for f in 4:
		if not dirs.contains("nesw"[f]):
			continue
		Game.mover.turn(f)
		await _shot("%s_%s" % [prefix, Dir.NAMES[f].to_lower()])
	# Bildzeit grob messen (Renderer + Spielrahmen)
	var t0 := Time.get_ticks_usec()
	for i in 120:
		await RenderingServer.frame_post_draw
	var ms := (Time.get_ticks_usec() - t0) / 120000.0
	var view := DungeonView.find_in(get_tree())
	var sprites := view.find_child("OpenSprites", true, false) if view else null
	print(
		(
			"FOREST_SHOTS frame_ms=%.2f open_sprites=%d"
			% [ms, sprites.get_child_count() if sprites else 0]
		)
	)
	get_tree().quit()


func _settle() -> void:
	for i in 4:
		await RenderingServer.frame_post_draw


func _shot(shot: String) -> void:
	await _settle()
	var img := get_viewport().get_texture().get_image()
	img.resize(img.get_width() * 2, img.get_height() * 2, Image.INTERPOLATE_NEAREST)
	img.save_png(out_dir.path_join(shot + ".png"))
	print("saved ", shot)
