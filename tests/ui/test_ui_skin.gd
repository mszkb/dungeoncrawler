extends GutTest
## UI-Skins (#80): Theme-Typvarianten statt eigener StyleBoxen, 9-Slice mit Rückfall.

const VARIATIONS := {
	"WindowFrame": "PanelContainer",
	"TitleBar": "PanelContainer",
	"ViewFrame": "Panel",
	"BottomFrame": "Panel",
	"LogFrame": "Panel",
	"DialogBox": "Panel",
	"PortraitFrame": "Panel",
	"SlotFrame": "Panel",
	"CombatPanel": "Panel",
	"CombatPanelSolid": "Panel",
	"CombatPanelActive": "Panel",
}


func after_each() -> void:
	UiSkin.reset_cache()


func test_project_theme_has_variations() -> void:
	var t := load("res://ui/theme.tres") as Theme
	for v: String in VARIATIONS:
		assert_eq(t.get_type_variation_base(v), StringName(VARIATIONS[v]), v)
		assert_true(t.has_stylebox("panel", v), v)


func test_without_skin_textures_flat_fallback() -> void:
	var t := UiThemeBuilder.build(false)
	for v: String in VARIATIONS:
		var sb := t.get_stylebox("panel", v)
		assert_false(sb is StyleBoxTexture, "ohne Textur kein 9-Slice: %s" % v)


func test_skin_texture_becomes_nine_slice() -> void:
	var skin := UiSkin.new()
	skin.dialog_box = PlaceholderTexture2D.new()
	(skin.dialog_box as PlaceholderTexture2D).size = Vector2(24, 24)
	skin.dialog_box_margin = 8
	skin.button_normal = skin.dialog_box
	UiSkin._cached = skin
	var t := UiThemeBuilder.build(false)
	var sb := t.get_stylebox("panel", "DialogBox")
	assert_true(sb is StyleBoxTexture)
	assert_eq((sb as StyleBoxTexture).texture_margin_left, 8.0)
	assert_true(t.get_stylebox("normal", "Button") is StyleBoxTexture)
	# Hoher Kontrast: nie Texturen
	var hc := UiThemeBuilder.build(true)
	assert_false(hc.get_stylebox("panel", "DialogBox") is StyleBoxTexture)
	assert_false(hc.get_stylebox("normal", "Button") is StyleBoxTexture)


func test_scenes_use_variations_not_own_styles() -> void:
	var box := (load("res://scenes/dialog/dialog_box.tscn") as PackedScene).instantiate()
	add_child_autofree(box)
	var panel: Panel = box.get_node("%Box")
	assert_eq(panel.theme_type_variation, &"DialogBox")
	assert_false(panel.has_theme_stylebox_override("panel"), "keine eigene StyleBox mehr")
	assert_eq(box.get_node("Box/PortraitFrame").theme_type_variation, &"PortraitFrame")
	var journal := (load("res://scenes/dialog/journal.tscn") as PackedScene).instantiate()
	add_child_autofree(journal)
	assert_eq(journal.get_node("Panel").theme_type_variation, &"DialogBox")
	assert_false(journal.get_node("Panel").has_theme_stylebox_override("panel"))


func test_combat_panels_use_variations() -> void:
	var host := Control.new()
	add_child_autofree(host)
	var p := CombatUiWidgets.panel(host, Rect2(0, 0, 10, 10), &"CombatPanelSolid")
	assert_eq(p.theme_type_variation, &"CombatPanelSolid")
	assert_false(p.has_theme_stylebox_override("panel"))


func test_dialog_portrait_is_64() -> void:
	assert_eq(load("res://scripts/dialog/dialog_box.gd").get("PORTRAIT_SIZE"), 64)
