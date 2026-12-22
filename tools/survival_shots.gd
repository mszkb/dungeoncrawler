extends Node
## Bilder zu Paket D (docs/survival.md) aus dem echten Spielrahmen:
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 \
##       res://tools/survival_shots.tscn -- --out=docs/images

const CAMPS := [
	# [Name, Karte, Feld, Blick]
	["forest_ruin", "forest_1", Vector2i(12, 6), Dir.W],
	["forest_meadow", "forest_1", Vector2i(20, 13), Dir.W],
	["cellar_corridor", "cellar_1", Vector2i(13, 10), Dir.N],
	["cellar_levers", "cellar_1", Vector2i(20, 17), Dir.W],
	["merchant", "cellar_1", Vector2i(3, 9), Dir.S],
	["sewers", "cellar_2", Vector2i(14, 7), Dir.W],
	["crypt", "crypt_1", Vector2i(8, 6), Dir.E],
	["vault_hub", "vault_1", Vector2i(14, 13), Dir.W],
	["vault_entry", "vault_1", Vector2i(3, 2), Dir.S],
]

var out_dir := "docs/images"
var layout: GameLayout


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
	var main: Node = load("res://scenes/main/main.tscn").instantiate()
	add_child(main)
	await _settle()
	layout = main.get_node("GameLayout")
	(main.get_node("DebugOverlay") as CanvasLayer).visible = false
	Party.members[0].hp = 9
	Game.load_map("cellar_1", Vector2i(12, 1), Dir.S)
	Game.mover.perform(GridMover.Action.FORWARD)
	await _shot("torch")
	Survival.torch_left = 20
	Game.mover.perform(GridMover.Action.BACK)
	Game.mover.perform(GridMover.Action.FORWARD)
	await _shot("torch_low")
	Survival.torch_left = 0
	Survival.torch_lit = false
	Party.inventory.remove_item("torch", Survival.torch_count())
	Game.mover.perform(GridMover.Action.BACK)
	Game.mover.perform(GridMover.Action.FORWARD)
	await _shot("dark")
	Party.inventory.add_item("torch", 3)
	Survival.toggle_torch()
	layout.rest()
	await _shot("rest_cellar")
	layout.screens.close_all()
	Game.load_map("forest_1", Vector2i(8, 3), Dir.S)
	World.set_time_of_day(22.0)
	if not Survival.torch_lit:
		Survival.toggle_torch()
	await _shot("forest_night")
	Party.inventory.remove_item("ration", Survival.food_count() - 1)
	Survival.hunger_minutes = 1100
	Game.mover.place(Vector2i(8, 3), Dir.S)
	Game.mover.perform(GridMover.Action.FORWARD)
	Survival.hunger_minutes = 1100
	Survival.changed.emit()
	layout.rest()
	await _shot("rest_forest")
	layout.screens.close_all()
	Party.inventory.add_item("ration", 7)
	Survival.hunger_minutes = 0
	World.set_time_of_day(12.0)
	Game.set_flag("debug_no_combat", true)
	for spot: Array in CAMPS:
		Game.load_map(spot[1], spot[2], spot[3])
		Events.cell_entered.emit(spot[2])
		await _shot("camp_" + spot[0])
	Game.load_map("vault_1", Vector2i(12, 13), Dir.W)
	Game.mover.perform(GridMover.Action.FORWARD)
	await _shot("camp_enter")
	layout.rest()
	await _shot("camp_rest")
	layout.screens.close_all()
	Game.load_map("cellar_1", Vector2i(2, 3), Dir.E)
	layout.rest()
	await _shot("inn_rest")
	layout.screens.close_all()
	layout.toggle_automap()
	await _shot("automap")


func _settle() -> void:
	for i in 60:  # Kartenblende abwarten
		await RenderingServer.frame_post_draw


func _shot(shot: String) -> void:
	await _settle()
	var img := get_viewport().get_texture().get_image()
	img.resize(img.get_width() * 2, img.get_height() * 2, Image.INTERPOLATE_NEAREST)
	img.save_png(out_dir.path_join("survival_%s.png" % shot))
	print("saved ", shot)
