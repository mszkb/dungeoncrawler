extends GutTest
## Hinweiszeile im Titelmenü (v0.2.1): Benutzen- und Hilfe-Taste aus der InputMap.


func test_tip_lists_interact_and_help_keys() -> void:
	var t := UiTitleMenu.tip_text()
	assert_string_starts_with(t, "Im Spiel:")
	assert_string_contains(t, "= Benutzen")
	assert_string_contains(t, "= Hilfe")
	assert_string_contains(t, "/", "beide Benutzen-Tasten (Leertaste/F)")
	assert_string_contains(t, "F1")


func test_tip_label_in_title_screen() -> void:
	var menu := UiTitleMenu.new()
	add_child_autofree(menu)
	if menu.has_method("build") and menu.get_node_or_null("Tip") == null:
		menu.build()
	var tip: Label = menu.get_node_or_null("Tip")
	assert_not_null(tip)
	assert_eq(tip.text, UiTitleMenu.tip_text())
