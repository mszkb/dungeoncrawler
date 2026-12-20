extends Node
## Erzeugt Vergleichs-Screenshots (SPIKE #5, Stil-Guide #8).
## Aufruf (braucht echtes Rendering, z. B. unter Xvfb):
##   xvfb-run -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 \
##       res://tools/screenshot.tscn -- --out=docs/images
## Ohne --out landen die Bilder in user://screenshots.

const VIEW_SIZE := Vector2i(320, 200)
const SHOTS := [
	# [Name, Karte, Biom, x, y, facing]
	["corridor", "test_16", "cellar", 1, 1, Dir.E],
	["junction", "test_16", "cellar", 1, 7, Dir.N],
	["door_grate", "test_16", "cellar", 14, 3, Dir.N],
	["long_view", "test_16", "cellar", 1, 5, Dir.S],
	["monster", "test_16", "cellar", 14, 9, Dir.W],
	["barrel", "test_16", "cellar", 3, 5, Dir.N],
]
const BIOME_SHOTS := ["forest", "cellar", "vault"]

var out_dir := "user://screenshots"


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.substr(6)
	if (
		not out_dir.begins_with("res://")
		and not out_dir.begins_with("user://")
		and not out_dir.is_absolute_path()
	):
		out_dir = ProjectSettings.globalize_path("res://").path_join(out_dir)
	DirAccess.make_dir_recursive_absolute(out_dir)
	await _run()
	get_tree().quit()


func _run() -> void:
	var view := DungeonView.new()
	view.follow_game = false
	view.size = VIEW_SIZE
	add_child(view)
	# Slice-Prototyp in eigenem Offscreen-Viewport
	var slice_vp := SubViewport.new()
	slice_vp.size = VIEW_SIZE
	slice_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	slice_vp.canvas_item_default_texture_filter = (
		Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	)
	add_child(slice_vp)
	var slice := SliceView.new()
	slice.size = VIEW_SIZE
	slice_vp.add_child(slice)
	await get_tree().process_frame

	for shot in SHOTS:
		var m := MapLoader.load_map(shot[1])
		m.biome = shot[2]
		view.set_map(m)
		slice.set_map(m)
		var p := Vector2i(shot[3], shot[4])
		view.set_view(p, shot[5])
		slice.set_view(p, shot[5])
		await _settle()
		_save(view.get_viewport_texture().get_image(), "spike_3d_%s.png" % shot[0])
		_save(slice_vp.get_texture().get_image(), "spike_slices_%s.png" % shot[0])

	for biome in BIOME_SHOTS:
		var m2 := MapLoader.load_map("test_16")
		m2.biome = biome
		view.set_map(m2)
		view.set_view(Vector2i(1, 5), Dir.S)
		await _settle()
		_save(view.get_viewport_texture().get_image(), "biome_%s.png" % biome)
		view.palette_enabled = true
		await _settle()
		_save(_grab(Rect2i(Vector2i.ZERO, VIEW_SIZE)), "biome_%s_palette.png" % biome)
		view.palette_enabled = false


func _settle() -> void:
	for i in 4:
		await RenderingServer.frame_post_draw


func _grab(rect: Rect2i) -> Image:
	return get_viewport().get_texture().get_image().get_region(rect)


func _save(img: Image, file: String) -> void:
	# 2x vergrößert (Nearest) für bessere Sichtbarkeit in Issues/Doku
	img.resize(img.get_width() * 2, img.get_height() * 2, Image.INTERPOLATE_NEAREST)
	var path := out_dir.path_join(file)
	img.save_png(path)
	print("saved ", path)
