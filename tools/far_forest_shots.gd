extends Node
## Testbilder Wald-Fernsicht: je Ort zwei aufeinanderfolgende Schritte, Tag und Dämmerung.
## Aufruf unter xvfb: godot --rendering-driver opengl3 res://tools/far_forest_shots.tscn --
##     <Zielordner> heute|a|b
const PLACES := {
	"gang": [[Vector2i(6, 12), Vector2i(7, 12)], Dir.E],
	"lichtung": [[Vector2i(9, 11), Vector2i(10, 11)], Dir.E],
	"see": [[Vector2i(21, 21), Vector2i(21, 20)], Dir.N],
	"ufer": [[Vector2i(21, 17), Vector2i(21, 16)], Dir.W],
}


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var view := DungeonView.new()
	view.follow_game = false
	view.size = Vector2i(400, 250)
	add_child(view)
	await get_tree().process_frame
	var m := MapLoader.load_map("forest_1")
	for e: Dictionary in m.entities.duplicate():
		if e["type"] == "monster_spawn":
			m.remove_entity(e["id"])
	for hour: float in [12.0, 19.3]:
		World.set_time_of_day(hour)
		World.set_weather("clear", 10000)
		var t: BiomeTheme = BiomeTheme.load_biome("forest").duplicate()
		if a[1] != "heute":
			_variant(t, a[1])
		view.set_map(m)
		view.set_biome(t)
		view.apply_atmosphere()
		for p: String in PLACES:
			for i in 2:
				view.set_view(PLACES[p][0][i], PLACES[p][1])
				for k in 5:
					await RenderingServer.frame_post_draw
				view.get_viewport_texture().get_image().save_png(
					"%s/f_%s_%s_%s_%d.png" % [a[0], a[1], p, "tag" if hour < 15 else "abend", i]
				)
	get_tree().quit()


func _variant(t: BiomeTheme, v: String) -> void:
	t.backdrop = load("res://assets/gfx/biomes/forest/w7/far_silhouette.png")
	t.backdrop_scale = 1
	t.far_silhouette = true
	t.far_mist = 46
	t.shore_wobble = 0.35
	t.shore_edge = null
	t.shore_corner = null
	t.water_clutter_per_cell = 4
	if v == "b":
		t.far_trees = 4.0
