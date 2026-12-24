extends Node
## Screenshots der Level-Karten (Bereich Levels): Ego-Ansicht an markanten Stellen
## plus Draufsicht. Braucht echtes Rendering:
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 \
##       res://tools/maps/level_screenshots.tscn -- --out=docs/images/levels

const VIEW_SIZE := Vector2i(320, 200)
const MapTool := preload("res://tools/maps/map_tool.gd")
const SHOTS := [
	# [Name, Karte, x, y, Blick]
	["forest_camp", "forest_1", 3, 20, Dir.N],
	["forest_ruin_gate", "forest_1", 14, 4, Dir.E],
	["forest_secret_thicket", "forest_1", 1, 9, Dir.E],
	["forest_graveyard", "forest_1", 5, 10, Dir.N],
	["crypt_hall", "crypt_1", 7, 12, Dir.N],
	["crypt_levers", "crypt_1", 3, 10, Dir.W],
	["crypt_gates", "crypt_1", 2, 10, Dir.N],
	["crypt_ossuary", "crypt_1", 11, 9, Dir.E],
	["crypt_niche", "crypt_1", 13, 10, Dir.S],
	["crypt_warden", "crypt_1", 7, 6, Dir.N],
	["cellar_hall", "cellar_1", 2, 2, Dir.E],
	["cellar_levers", "cellar_1", 19, 15, Dir.E],
	["sewers_dark", "cellar_2", 6, 3, Dir.E],
	["vault_hub", "vault_1", 12, 15, Dir.E],
	["vault_seal_door", "vault_1", 15, 13, Dir.N],
]
const MAPS := [
	"forest_1",
	"crypt_1",
	"cellar_1",
	"cellar_2",
	"vault_1",
	"tower_1",
	"inn_1",
	"town_1",
	"pass_1",
	"moor_1",
	"bridge_1"
]

var out_dir := "user://screenshots/levels"


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.substr(6)
	if not out_dir.begins_with("res://") and not out_dir.begins_with("user://"):
		out_dir = ProjectSettings.globalize_path("res://").path_join(out_dir)
	DirAccess.make_dir_recursive_absolute(out_dir)
	await _run()
	get_tree().quit()


func _run() -> void:
	var view := DungeonView.new()
	view.follow_game = false
	view.size = VIEW_SIZE
	add_child(view)
	await get_tree().process_frame
	for shot in SHOTS:
		var m := MapLoader.load_map(shot[1])
		view.set_map(m)
		view.set_biome(LevelAmbience.themed(m))
		view.set_view(Vector2i(shot[2], shot[3]), shot[4])
		await _settle()
		_save(view.get_viewport_texture().get_image(), "level_%s.png" % shot[0], 2)
	for id in MAPS:
		_save(MapTool.render_image(MapLoader.load_map(id), 8), "map_%s.png" % id, 1)


func _settle() -> void:
	for i in 4:
		await RenderingServer.frame_post_draw


func _save(img: Image, file: String, scale: int) -> void:
	if scale > 1:
		img.resize(img.get_width() * scale, img.get_height() * scale, Image.INTERPOLATE_NEAREST)
	var path := out_dir.path_join(file)
	img.save_png(path)
	print("saved ", path)
