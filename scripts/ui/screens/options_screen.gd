class_name UiOptionsScreen
extends UiScreen
## Optionen (#21, #23): Audio (Busse), Anzeige (Palette, Skalierung, Vollbild),
## Text & Barrierefreiheit (Kontrast, große Schrift, Textgeschwindigkeit, Sprache),
## Tastenbelegung. Speichert beim Schließen nach user://settings.cfg.

const VOLUMES := {
	"vol_master": "Gesamt",
	"vol_music": "Musik",
	"vol_sfx": "Effekte",
	"vol_ambient": "Umgebung",
	"vol_ui": "Oberfläche",
}

## Action, die gerade neu belegt wird ("" = keine)
var rebinding := ""

var _tabs: TabContainer
var _key_buttons: Dictionary = {}
var _controls: Dictionary = {}


func build() -> void:
	var root := make_window("Optionen", Rect2(40, 14, 400, 242))
	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_tabs)
	_build_audio()
	_build_display()
	_build_text()
	_build_keys()
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(hb)
	hb.add_child(UiWidgets.button("Standard", _reset_defaults, "Alle Optionen zurücksetzen"))
	hb.add_child(UiWidgets.button("Schließen", close))


func _page(title: String) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.name = title
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tabs.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 4)
	sc.add_child(vb)
	return vb


func _row(parent: Control, label: String) -> HBoxContainer:
	var hb := HBoxContainer.new()
	parent.add_child(hb)
	var l := UiWidgets.label(label)
	l.custom_minimum_size = Vector2(110, 0)
	hb.add_child(l)
	return hb


func _build_audio() -> void:
	var page := _page("Audio")
	for key: String in VOLUMES:
		var hb := _row(page, VOLUMES[key])
		var s := HSlider.new()
		s.min_value = 0.0
		s.max_value = 1.0
		s.step = 0.05
		s.custom_minimum_size = Vector2(160, 10)
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		s.value_changed.connect(func(v: float) -> void: UiSettings.set_value(key, v))
		hb.add_child(s)
		_controls[key] = s


func _build_display() -> void:
	var page := _page("Anzeige")
	_check(page, "palette", "Paletten-Filter", "Gleicht Fremd-Assets an die Palette an")
	var hb := _row(page, "Fenstergröße")
	var ob := OptionButton.new()
	for f in [1, 2, 3, 4]:
		ob.add_item("%d× (%d×%d)" % [f, 480 * f, 270 * f], f)
	ob.item_selected.connect(
		func(idx: int) -> void: UiSettings.set_value("window_scale", ob.get_item_id(idx))
	)
	hb.add_child(ob)
	_controls["window_scale"] = ob
	_check(page, "fullscreen", "Vollbild", "")


func _build_text() -> void:
	var page := _page("Text")
	_check(page, "high_contrast", "Hoher Kontrast", "Schwarz/Weiß-Oberfläche")
	_check(page, "large_text", "Große Schrift", "Log und Textboxen doppelt so groß")
	var hb := _row(page, "Textgeschwindigkeit")
	var s := HSlider.new()
	s.min_value = 0
	s.max_value = 120
	s.step = 10
	s.custom_minimum_size = Vector2(120, 10)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.tooltip_text = "0 = sofort"
	s.value_changed.connect(func(v: float) -> void: UiSettings.set_value("text_speed", v))
	hb.add_child(s)
	_controls["text_speed"] = s
	var hb2 := _row(page, "Sprache")
	var ob := OptionButton.new()
	var i := 0
	for loc: String in UiSettings.LOCALES:
		ob.add_item(UiSettings.LOCALES[loc], i)
		ob.set_item_metadata(i, loc)
		i += 1
	ob.item_selected.connect(
		func(idx: int) -> void: UiSettings.set_value("locale", ob.get_item_metadata(idx))
	)
	hb2.add_child(ob)
	_controls["locale"] = ob


func _check(parent: Control, key: String, text: String, tip: String) -> void:
	var cb := CheckBox.new()
	cb.text = text
	cb.tooltip_text = tip
	cb.toggled.connect(
		func(on: bool) -> void:
			UiSettings.set_value(key, on)
			if key == "large_text":
				_apply_text_size()
	)
	parent.add_child(cb)
	_controls[key] = cb


func _build_keys() -> void:
	var page := _page("Tasten")
	var grid := GridContainer.new()
	grid.columns = 2
	page.add_child(grid)
	for action: String in UiSettings.REBINDABLE:
		var l := UiWidgets.label(UiSettings.REBINDABLE[action])
		l.custom_minimum_size = Vector2(120, 0)
		grid.add_child(l)
		var b := UiWidgets.button("", start_rebind.bind(action))
		b.custom_minimum_size = Vector2(80, 12)
		b.name = "Key_%s" % action
		grid.add_child(b)
		_key_buttons[action] = b


func refresh() -> void:
	for key: String in VOLUMES:
		(_controls[key] as HSlider).set_value_no_signal(float(UiSettings.get_value(key)))
	for key in ["palette", "fullscreen", "high_contrast", "large_text"]:
		(_controls[key] as CheckBox).set_pressed_no_signal(bool(UiSettings.get_value(key)))
	var ws := _controls["window_scale"] as OptionButton
	ws.select(ws.get_item_index(int(UiSettings.get_value("window_scale"))))
	(_controls["text_speed"] as HSlider).set_value_no_signal(
		float(UiSettings.get_value("text_speed"))
	)
	var lo := _controls["locale"] as OptionButton
	for idx in lo.item_count:
		if lo.get_item_metadata(idx) == UiSettings.get_value("locale"):
			lo.select(idx)
	_refresh_keys()


func _refresh_keys() -> void:
	for action: String in _key_buttons:
		var b: Button = _key_buttons[action]
		b.text = "…" if action == rebinding else UiInputHints.key_for(action)


func start_rebind(action: String) -> void:
	rebinding = action
	_refresh_keys()


func _input(event: InputEvent) -> void:
	if rebinding.is_empty() or not is_open:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode != KEY_ESCAPE:
			finish_rebind(event.physical_keycode)
		else:
			rebinding = ""
			_refresh_keys()
		get_viewport().set_input_as_handled()


func finish_rebind(physical_keycode: int) -> void:
	if rebinding.is_empty():
		return
	UiSettings.rebind(rebinding, physical_keycode)
	rebinding = ""
	_refresh_keys()


func _reset_defaults() -> void:
	UiSettings.reset_to_defaults()
	UiSettings.apply_all()
	_apply_text_size()
	refresh()


func _apply_text_size() -> void:
	for log_node in get_tree().get_nodes_in_group(&"ui_text_size"):
		if log_node.has_method("apply_text_size"):
			log_node.call("apply_text_size")


func close() -> void:
	if not is_open:
		return
	rebinding = ""
	UiSettings.save_settings()
	super.close()
