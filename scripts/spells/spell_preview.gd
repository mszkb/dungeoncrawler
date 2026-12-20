extends Node
## Vorschau/Screenshots der Zauber-Effekte (Issue #44) über der echten DungeonView.
## Aufruf (echtes Rendering, z. B. unter Xvfb):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 \
##       res://scenes/spells/spell_preview.tscn -- --out=docs/images
## Ergebnis: spells_vfx_sheet.png (alle Stile, je 3 Frames), spells_menu.png.

const VIEW_RECT := Rect2(80, 8, 320, 200)
const PREVIEW_SPELLS := [
	"fire_dart",
	"fireball",
	"chain_lightning",
	"frost_breath",
	"holy_smite",
	"heal_all",
	"barrier",
	"wisp_light"
]

var out_dir := "user://screenshots"


class PreviewHero:
	extends RefCounted
	var id := ""
	var display_name := ""
	var class_id := ""
	var level := 5
	var hp := 20
	var hp_max := 20
	var mp := 18
	var mp_max := 30
	var attributes := {"int": 14, "wis": 14}
	var status := {}

	func _init(p_id: String, p_name: String, p_class: String) -> void:
		id = p_id
		display_name = p_name
		class_id = p_class

	func is_alive() -> bool:
		return hp > 0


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
	Spells.feedback_enabled = false
	Game.load_map("test_16")
	Game.mover.place(Vector2i(1, 5), Dir.S)
	var view := DungeonView.new()
	view.follow_game = false
	view.position = VIEW_RECT.position
	view.size = VIEW_RECT.size
	add_child(view)
	await get_tree().process_frame
	view.set_map(Game.map)
	view.set_view(Game.mover.pos, Game.mover.facing)
	var cols := 3
	var sheet := Image.create(
		int(VIEW_RECT.size.x) * cols,
		int(VIEW_RECT.size.y) * PREVIEW_SPELLS.size(),
		false,
		Image.FORMAT_RGBA8
	)
	for row in PREVIEW_SPELLS.size():
		var vfx := SpellVfx.new()
		vfx.configure(Spells.get_spell(PREVIEW_SPELLS[row]))
		vfx.autoplay = false
		vfx.position = VIEW_RECT.position
		vfx.size = VIEW_RECT.size
		add_child(vfx)
		var picks := [1, vfx.frame_count / 2, vfx.frame_count - 2]
		for col in cols:
			vfx.set_frame(picks[col])
			var img := await _capture()
			sheet.blit_rect(img, Rect2i(VIEW_RECT), Vector2i(col, row) * Vector2i(VIEW_RECT.size))
		vfx.queue_free()
	sheet.save_png(out_dir.path_join("spells_vfx_sheet.png"))
	await _menu_shot()


func _menu_shot() -> void:
	var mage := PreviewHero.new("anna", "Anna", "mage")
	var cleric := PreviewHero.new("bert", "Bert", "cleric")
	var menu: SpellMenu = load("res://scenes/spells/spell_menu.tscn").instantiate()
	menu.casters = [mage, cleric]
	menu.position = Vector2(60, 40)
	add_child(menu)
	await get_tree().process_frame
	menu.choose(0, "wisp_light")
	var img := await _capture()
	img.save_png(out_dir.path_join("spells_menu.png"))


func _capture() -> Image:
	for i in 3:
		await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()
