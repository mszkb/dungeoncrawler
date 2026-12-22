extends Node
## Bilder der Wald-Fernsicht: je Ort zwei aufeinanderfolgende Schritte.
## Aufruf unter xvfb: godot --rendering-driver opengl3 res://tools/far_forest_shots.tscn -- \
##     <Zielordner> <Wetter> <Stunde>

const PLACES := {
	"gang": [[Vector2i(6, 12), Vector2i(7, 12)], Dir.E],
	"lichtung": [[Vector2i(9, 11), Vector2i(10, 11)], Dir.E],
	"see": [[Vector2i(21, 21), Vector2i(21, 20)], Dir.N],
	"ufer": [[Vector2i(21, 17), Vector2i(21, 16)], Dir.W],
}


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var view := DungeonView.new()
	view.follow_game = false
	view.size = Vector2i(400, 250)
	add_child(view)
	await get_tree().process_frame
	var map := MapLoader.load_map("forest_1")
	for e: Dictionary in map.entities.duplicate():
		if e["type"] == "monster_spawn":
			map.remove_entity(e["id"])
	Game.map = map
	World.set_time_of_day(float(args[2]))
	World.set_weather(args[1], 10000)
	view.set_map(map)
	view.set_biome(BiomeTheme.load_biome("forest"))
	view.apply_atmosphere()
	for p: String in PLACES:
		for i in 2:
			view.set_view(PLACES[p][0][i], PLACES[p][1])
			for k in 5:
				await RenderingServer.frame_post_draw
			var file := "n_%s_%s_%s_%d.png" % [args[1], args[2], p, i]
			view.get_viewport_texture().get_image().save_png(args[0].path_join(file))
	get_tree().quit()
