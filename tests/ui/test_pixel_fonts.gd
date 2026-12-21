extends GutTest
## Lesbarkeit: Jeder Text in den Haupt-Szenen nutzt die Projekt-Pixelfonts
## (Pixelzone ≥ 16 px oder PublicPixel ≥ 8 px), nie den Godot-Standardfont oder
## Pixelzone in halber Größe (Bug v0.2.1: Dialogfenster/Charaktererstellung).

const SCENES := [
	"res://scenes/dialog/dialog_box.tscn",
	"res://scenes/dialog/journal.tscn",
	"res://scenes/party/character_creation.tscn",
	"res://scenes/spells/spell_menu.tscn",
	"res://scenes/combat/combat_ui.tscn",
	"res://scenes/ui/game_layout.tscn",
	"res://scenes/ui/title_menu.tscn",
	"res://scenes/ui/pause_menu.tscn",
	"res://scenes/ui/inventory_screen.tscn",
	"res://scenes/ui/character_screen.tscn",
	"res://scenes/ui/level_up_dialog.tscn",
	"res://scenes/ui/idle_screen.tscn",
	"res://scenes/ui/offline_report.tscn",
	"res://scenes/ui/options_screen.tscn",
	"res://scenes/ui/save_slots.tscn",
	"res://scenes/ui/spellbook_screen.tscn",
	"res://scenes/ui/automap_screen.tscn",
	"res://scenes/ui/game_over_screen.tscn",
	"res://scenes/ui/credits_screen.tscn",
	"res://scenes/ui/textbox.tscn",
]
const MIN_SIZES := {
	"res://assets/fonts/Pixelzone.ttf": 16,
	"res://assets/fonts/PublicPixel.ttf": 8,
}


static func font_path(f: Font) -> String:
	while f is FontVariation and (f as FontVariation).base_font != null:
		f = (f as FontVariation).base_font
	return f.resource_path if f else ""


func _check_controls(root: Node, scene: String, problems: PackedStringArray) -> void:
	for c: Node in [root] + root.find_children("*", "Control", true, false):
		var font_name := ""
		var size_name := ""
		if c is Label or c is Button or c is LineEdit:
			font_name = "font"
			size_name = "font_size"
		elif c is RichTextLabel:
			font_name = "normal_font"
			size_name = "normal_font_size"
		else:
			continue
		var ctrl := c as Control
		var path := font_path(ctrl.get_theme_font(font_name))
		var size := ctrl.get_theme_font_size(size_name)
		if not MIN_SIZES.has(path):
			problems.append(
				"%s %s: Font %s" % [scene, ctrl.get_path(), path if path else "Standard"]
			)
		elif size < int(MIN_SIZES[path]):
			problems.append("%s %s: %s in %d px" % [scene, ctrl.get_path(), path.get_file(), size])


func test_project_theme_uses_pixel_font() -> void:
	assert_true(ResourceLoader.exists(UiThemeBuilder.FONT_PATH))
	assert_eq(UiThemeBuilder.base_size(), 16)


func test_main_scenes_use_readable_pixel_fonts() -> void:
	var problems: PackedStringArray = []
	for scene in SCENES:
		if not ResourceLoader.exists(scene):
			continue
		var node: Node = load(scene).instantiate()
		add_child_autofree(node)
		await wait_process_frames(2)
		if node.has_method("open"):
			node.call("open")
			await wait_process_frames(1)
		_check_controls(node, scene.get_file(), problems)
	assert_eq(problems.size(), 0, "\n".join(problems))
