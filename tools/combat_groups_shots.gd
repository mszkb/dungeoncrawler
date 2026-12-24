extends Node
## Gegnergruppen im Kampf aufnehmen (Aufstellung, #80), je Gruppe mit der größten Anzahl.
## Nur mit Rendering:
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 \
##       res://tools/combat_groups_shots.tscn -- --out=/pfad --groups=cellar_rats,pass_trolls
## `--target` zeigt zusätzlich die Zielauswahl.

## Karte, Feld und Blick je Biom.
const PLACES := {
	"forest": ["forest_1", Vector2i(3, 21), Dir.N],
	"cellar": ["cellar_1", Vector2i(8, 12), Dir.N],
	"vault": ["vault_1", Vector2i(14, 13), Dir.N],
	"pass": ["pass_1", Vector2i(4, 9), Dir.N],
	"moor": ["moor_1", Vector2i(5, 6), Dir.S],
}

var out_dir := "user://screenshots"
var groups: PackedStringArray = ["cellar_rats", "forest_bandits", "vault_skeletons", "pass_trolls"]
var show_target := false


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.substr(6)
		elif arg.begins_with("--groups="):
			groups = arg.substr(9).split(",")
		elif arg == "--target":
			show_target = true
	DirAccess.make_dir_recursive_absolute(out_dir)
	await _run()
	get_tree().quit()


func _run() -> void:
	seed(7)
	var main: Node = load("res://scenes/main/main.tscn").instantiate()
	add_child(main)
	await _frames(10)
	var dbg := main.get_node_or_null("DebugOverlay") as CanvasLayer
	if dbg:
		dbg.visible = false
	var ui := (main.get_node("GameLayout") as GameLayout).combat_ui as CombatUI
	for id in groups:
		var data := CombatData.group(id)
		var place: Array = PLACES.get(str(data.get("biome", "forest")), PLACES["forest"])
		Game.load_map(place[0], place[1], place[2])
		await _frames(6)
		Dialog.end()
		var monsters: Array = []
		for m: Dictionary in data["monsters"]:
			var n: Variant = m.get("count", 1)
			monsters.append({"id": m["id"], "count": int(n[1]) if n is Array else int(n)})
		Game.mode = Game.Mode.EXPLORE
		Combat.start_encounter({"group": id, "source": "map", "monsters": monsters})
		await _frames(8)
		await _shot(id)
		if show_target:
			ui._choose(0)
			await _frames(3)
			await _shot(id + "_target")
		ui._hide()
		Combat.reset()
		await _frames(3)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(shot_name + ".png"))
	print("Bild: ", shot_name)
