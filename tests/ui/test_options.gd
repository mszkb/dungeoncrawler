extends GutTest
## Optionen & Einstellungen (#21, #23), Credits, Bestätigungsdialog, Typewriter.

const TEST_PATH := "user://test_settings_ui.cfg"


func before_each() -> void:
	UiSettings.path = TEST_PATH
	UiSettings.reset_to_defaults()


func after_each() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	UiSettings.path = UiSettings.PATH
	UiSettings.reset_to_defaults()
	UiSettings.apply_all()


func test_settings_roundtrip() -> void:
	UiSettings.set_value("vol_music", 0.25)
	UiSettings.set_value("text_speed", 0.0)
	UiSettings.rebind("open_inventory", KEY_J)
	assert_eq(UiSettings.save_settings(), OK)
	UiSettings.reset_to_defaults()
	assert_eq(UiSettings.get_value("vol_music"), 0.8)
	UiSettings.load_settings()
	assert_eq(UiSettings.get_value("vol_music"), 0.25)
	assert_eq(UiSettings.get_value("text_speed"), 0.0)
	UiSettings.apply_keybinds()
	assert_eq(UiInputHints.key_for(&"open_inventory"), "J")


func test_volume_applies_to_bus() -> void:
	UiSettings.set_value("vol_sfx", 0.5)
	var idx := AudioServer.get_bus_index(&"SFX")
	if idx < 0:
		pass_test("kein SFX-Bus")
		return
	assert_almost_eq(AudioServer.get_bus_volume_db(idx), linear_to_db(0.5), 0.01)


func test_high_contrast_changes_palette() -> void:
	UiSettings.set_value("high_contrast", true)
	assert_true(UiPalette.high_contrast)
	assert_eq(UiPalette.text(), Color.WHITE)
	UiSettings.set_value("high_contrast", false)
	assert_false(UiPalette.high_contrast)


func test_text_size_option() -> void:
	var base := UiThemeBuilder.base_size()
	assert_eq(UiSettings.text_size(), base)
	UiSettings.set_value("large_text", true)
	assert_eq(UiSettings.text_size(), base * 3 / 2)


func test_options_screen_rebind() -> void:
	var host := UiScreenHost.new()
	add_child_autofree(host)
	var scr: UiOptionsScreen = host.open("options")
	scr.start_rebind("interact")
	assert_eq(scr.rebinding, "interact")
	scr.finish_rebind(KEY_G)
	assert_eq(scr.rebinding, "")
	assert_eq(UiInputHints.key_for(&"interact"), "G")
	scr.close()
	assert_true(FileAccess.file_exists(TEST_PATH), "Schließen speichert")


func test_credits_markdown() -> void:
	var bb := UiCreditsScreen.markdown_to_bbcode(
		"# Titel\n| A | B |\n|---|---|\n| x [y](http://z) | **fett** |\n- Punkt"
	)
	assert_string_contains(bb, "Titel[/color]")
	assert_string_contains(bb, "x y · [b]fett[/b]")
	assert_false(bb.contains("---"))
	assert_string_contains(bb, "• Punkt")
	assert_string_contains(UiCreditsScreen.load_credits(), "Credits")


func test_confirm_dialog() -> void:
	var dlg := UiConfirm.ask(self, "Sicher?")
	assert_true(Game.is_input_blocked())
	var result := [null]
	dlg.answered.connect(func(yes: bool) -> void: result[0] = yes)
	(dlg.find_child("Yes", true, false) as Button).pressed.emit()
	assert_eq(result[0], true)
	assert_false(Game.is_input_blocked())


func test_typewriter() -> void:
	var tw := UiTypewriter.new()
	tw.chars_per_second = 10.0
	add_child_autofree(tw)
	tw.show_text("Hallo Welt")
	assert_false(tw.is_typing_done())
	tw._process(0.5)
	assert_eq(tw.visible_characters, 5)
	watch_signals(tw)
	tw.skip()
	assert_true(tw.is_typing_done())
	assert_signal_emitted(tw, "typing_finished")
	tw.chars_per_second = 0.0
	tw.show_text("Sofort")
	assert_true(tw.is_typing_done())


func test_tooltip_builds_panel() -> void:
	var c := UiTooltip.build("[b]Titel[/b]\nZeile")
	autofree(c)
	assert_true(c is PanelContainer)
	assert_true(c.get_child(0) is RichTextLabel)
