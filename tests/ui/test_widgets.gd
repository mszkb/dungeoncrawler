extends GutTest
## Tooltips, Textbox, Eingabe-Hinweise, Barrierefreiheit (#23).

var host: UiScreenHost


func before_each() -> void:
	host = UiScreenHost.new()
	add_child_autofree(host)


func after_each() -> void:
	UiInputHints.prefer_joypad = false
	UiSettings.set_value("large_text", false)
	UiSettings.set_value("high_contrast", false)


func test_textbox_two_step_advance() -> void:
	var box := host.open("textbox") as UiTextbox
	box.get("_text").chars_per_second = 5.0
	box.show_message("Hier ruht der Müller.", "Grabstein")
	assert_true(box.is_open)
	assert_false(box.is_typing_done())
	box.advance()
	assert_true(box.is_typing_done(), "erster Klick zeigt alles")
	assert_true(box.is_open)
	box.advance()
	assert_false(box.is_open, "zweiter Klick schließt")


func test_joypad_hints() -> void:
	var ev := InputEventJoypadButton.new()
	ev.button_index = JOY_BUTTON_Y
	InputMap.action_add_event(&"open_inventory", ev)
	UiInputHints.prefer_joypad = true
	assert_eq(UiInputHints.key_for(&"open_inventory"), "Y")
	UiInputHints.prefer_joypad = false
	assert_eq(UiInputHints.key_for(&"open_inventory"), "I")
	InputMap.action_erase_event(&"open_inventory", ev)


func test_main_switches_hint_device() -> void:
	var main: Node = load("res://scenes/main/main.tscn").instantiate()
	add_child_autofree(main)
	await wait_process_frames(1)
	main._input(InputEventJoypadButton.new())
	assert_true(UiInputHints.prefer_joypad)
	main._input(InputEventKey.new())
	assert_false(UiInputHints.prefer_joypad)
	Game.reset()


func test_large_text_applies_to_groups() -> void:
	var tw := UiTypewriter.new()
	add_child_autofree(tw)
	UiSettings.set_value("large_text", true)
	var base := UiThemeBuilder.base_size()
	assert_eq(tw.get_theme_font_size("normal_font_size"), base * 3 / 2)
	UiSettings.set_value("large_text", false)
	assert_eq(tw.get_theme_font_size("normal_font_size"), base)


func test_status_info_fallback() -> void:
	assert_eq(UiPalette.status_info("poison")[2], "Vergiftet")
	assert_eq(UiPalette.status_info("frost")[1], "F")


func test_icons_generated() -> void:
	var tex := UiIcons.get_icon("up")
	assert_not_null(tex)
	assert_eq(tex.get_size(), Vector2(7, 7))
	assert_null(UiIcons.get_icon("nope"))
	assert_eq(UiIcons.get_icon("up"), tex, "Cache")


func test_pixel_fonts_in_theme() -> void:
	var theme: Theme = load(UiThemeBuilder.THEME_PATH)
	if not ResourceLoader.exists(UiThemeBuilder.FONT_PATH):
		pass_test("Pixel-Font fehlt")
		return
	assert_not_null(theme.default_font)
	assert_eq(theme.default_font_size, UiThemeBuilder.FONT_SIZE)
	assert_not_null(UiThemeBuilder.heading_font())
	var h := UiWidgets.heading("Titel")
	autofree(h)
	assert_eq(h.get_theme_font("font"), UiThemeBuilder.heading_font())


func test_theme_builds_both_variants() -> void:
	UiSkin._cached = UiSkin.new()  # Flat-Boxen prüfen, unabhängig vom echten Skin
	var normal := UiThemeBuilder.build(false)
	UiSkin.reset_cache()
	var contrast := UiThemeBuilder.build(true)
	var a: StyleBoxFlat = normal.get_stylebox("panel", "Panel")
	var b: StyleBoxFlat = contrast.get_stylebox("panel", "Panel")
	assert_ne(a.bg_color, b.bg_color)
	assert_eq(contrast.get_color("font_color", "Label"), Color.WHITE)
	UiPalette.high_contrast = false
