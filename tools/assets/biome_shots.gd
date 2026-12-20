extends Node
## Biom-Screenshots mit echten Assets (Bereich Grafik & Audio, #11–#14).
## Aufruf (unter Xvfb):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 \
##       res://tools/assets/biome_shots.tscn -- --out=docs/images
## Erzeugt pro Biom vier Ansichten und eine Übersicht assets_biomes.png.

const VIEW_SIZE := Vector2i(320, 200)
const BIOMES := ["forest", "cellar", "vault"]
## [Name, x, y, Blick]
const VIEWS := [
	["corridor", 1, 5, Dir.S],
	["door_grate", 14, 3, Dir.N],
	["monster", 14, 9, Dir.W],
	["deco", 3, 5, Dir.N],
]
const MONSTERS := {
	"forest": ["wolf", "bandit"],
	"cellar": ["skeleton", "rat"],
	"vault": ["golem", "dark_mage"],
}
const DECO := {
	"forest": "res://assets/gfx/deco/forest/campfire.png",
	"cellar": "res://assets/gfx/deco/cellar/barrel.png",
	"vault": "res://assets/gfx/deco/vault/statue.png",
}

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
	await get_tree().process_frame
	var overview := Image.create(
		VIEW_SIZE.x * VIEWS.size(), VIEW_SIZE.y * BIOMES.size(), false, Image.FORMAT_RGBA8
	)
	for bi in BIOMES.size():
		var biome: String = BIOMES[bi]
		var m := MapLoader.load_map("test_16")
		m.biome = biome
		for e in m.entities:
			if e.has("props") and e["props"].has("sprite"):
				e["props"]["sprite"] = DECO[biome]
		view.set_map(m)
		view.clear_actors()
		var mons: Array = MONSTERS[biome]
		view.set_actor("m1", Vector2i(12, 9), load(_monster(biome, mons[0])))
		view.set_actor("m2", Vector2i(10, 9), load(_monster(biome, mons[1])))
		for vi in VIEWS.size():
			var v: Array = VIEWS[vi]
			view.set_view(Vector2i(v[1], v[2]), v[3])
			await _settle()
			var img := view.get_viewport_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			overview.blit_rect(img, Rect2i(Vector2i.ZERO, VIEW_SIZE), Vector2i(vi, bi) * VIEW_SIZE)
			if vi == 0:
				_save(img, "assets_%s.png" % biome)
	_save(overview, "assets_biomes.png")


func _monster(biome: String, id: String) -> String:
	return "res://assets/gfx/monsters/%s/%s.png" % [biome, id]


func _settle() -> void:
	for i in 4:
		await RenderingServer.frame_post_draw


func _save(img: Image, file: String) -> void:
	var copy := img.duplicate() as Image
	copy.resize(copy.get_width() * 2, copy.get_height() * 2, Image.INTERPOLATE_NEAREST)
	var path := out_dir.path_join(file)
	copy.save_png(path)
	print("saved ", path)
