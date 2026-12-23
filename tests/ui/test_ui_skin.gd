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
	UiSkin._cached = UiSkin.new()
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
	UiPalette.high_contrast = false
	journal.refresh()
	var page := journal.get_node("Panel").get_theme_stylebox("panel") as StyleBoxTexture
	assert_not_null(page, "Forscherbuch: Papierseite statt Fensterrahmen")


func test_combat_panels_use_variations() -> void:
	var host := Control.new()
	add_child_autofree(host)
	var p := CombatUiWidgets.panel(host, Rect2(0, 0, 10, 10), &"CombatPanelSolid")
	assert_eq(p.theme_type_variation, &"CombatPanelSolid")
	assert_false(p.has_theme_stylebox_override("panel"))


func test_dialog_portrait_is_64() -> void:
	assert_eq(load("res://scripts/dialog/dialog_box.gd").get("PORTRAIT_SIZE"), 64)


func test_skin_keeps_fallback_content_margins() -> void:
	var flat := UiThemeBuilder.build(true)
	var skinned := UiThemeBuilder.build(false)
	for v: String in ["WindowFrame", "DialogBox", "CombatPanel", "SlotFrame"]:
		var a := flat.get_stylebox("panel", v)
		var b := skinned.get_stylebox("panel", v)
		assert_eq(b.content_margin_left, a.content_margin_left, v)


func test_active_combat_panel_distinct_with_skin() -> void:
	var t := UiThemeBuilder.build(false)
	var act := t.get_stylebox("panel", "CombatPanelActive")
	var normal := t.get_stylebox("panel", "CombatPanelSolid")
	if act is StyleBoxTexture and normal is StyleBoxTexture:
		var differs := (
			(act as StyleBoxTexture).texture != (normal as StyleBoxTexture).texture
			or (act as StyleBoxTexture).modulate_color != (normal as StyleBoxTexture).modulate_color
		)
		assert_true(differs, "aktive Einheit bleibt erkennbar")
	else:
		assert_ne(act, normal)
