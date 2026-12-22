extends Node
## Zauber im laufenden Kampf aufnehmen (Zeitpunkt, Größe, Ort der Effekte). Nur mit Rendering:
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --fixed-fps 20 \
##       res://tools/combat_vfx_shots.tscn -- --out=/pfad --group=forest_wolves \
##       --spells=fire_dart,heal,frost_breath --frames=80
## Jede Figur wirkt einen der Zauber, den ihre Klasse kann. Gemeldet wird je Bild die Zahl
## aktiver Effekte.

var out_dir := "user://screenshots"
var group := "forest_wolves"
var spell_ids: PackedStringArray = ["fire_dart", "heal", "frost_breath"]
var frames := 80


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.substr(6)
		elif arg.begins_with("--group="):
			group = arg.substr(8)
		elif arg.begins_with("--spells="):
			spell_ids = arg.substr(9).split(",")
		elif arg.begins_with("--frames="):
			frames = int(arg.substr(9))
	DirAccess.make_dir_recursive_absolute(out_dir)
	await _run()
	get_tree().quit()


func _run() -> void:
	seed(7)
	Combat.rng.seed = 7
	var main: Node = load("res://scenes/main/main.tscn").instantiate()
	add_child(main)
	for i in 10:
		await get_tree().process_frame
	var dbg := main.get_node_or_null("DebugOverlay") as CanvasLayer
	if dbg:
		dbg.visible = false
	Game.mover.place(Vector2i(3, 21), Dir.N)
	for c: Character in Party.members:
		c.level = 12
		c.hp_max = 300
		c.hp = 200
		c.mp_max = 200
		c.mp = 200
		for id in spell_ids:
			Spells.learn_spell(c, id)
	Events.encounter_triggered.emit({"group": group, "source": "map"})
	for i in 30:
		await get_tree().process_frame
	var ui := (main.get_node("GameLayout") as GameLayout).combat_ui as CombatUI
	for e in Combat.engine.enemies:
		e.hp_max = 500
		e.hp = 500
	for i in Combat.engine.party.size():
		var unit: CombatUnit = Combat.engine.party[i]
		for k in spell_ids.size():
			var id := spell_ids[(i + k) % spell_ids.size()]
			var target := Combat.engine.enemies[i % Combat.engine.enemies.size()].id
			if str(Spells.get_spell(id)["target"]) == "ally":
				target = Combat.engine.party[0].id
			var cmd := {"action": "spell", "spell": id, "target": target}
			if Combat.submit_command(unit.id, cmd):
				print(unit.display_name, " -> ", id)
				break
	ui._resolve()
	for i in frames:
		await RenderingServer.frame_post_draw
		var layer := Spells.get_node_or_null("SpellVfxLayer")
		var active := layer.get_child_count() if layer else 0
		print("Bild %d: %d Effekte" % [i, active])
		var img := get_viewport().get_texture().get_image()
		img.save_png(out_dir.path_join("vfx_%03d.png" % i))
