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
	"vol_atmo": "Geräusche",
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
	_build_music()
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


## Eigene Musik (#73): Dateien/Ordner wählen, an/aus, Zufall. Nichts davon im Repo.
func _build_music() -> void:
	var page := _page("Musik")
	var pl := _playlist()
	var on := CheckBox.new()
	on.name = "PlaylistOn"
	on.text = "Eigene Musik statt Spielmusik"
	on.tooltip_text = "Deine Stücke laufen nacheinander auf dem Musik-Bus"
	on.toggled.connect(func(v: bool) -> void: _set_playlist("enabled", v))
	page.add_child(on)
	_controls["playlist_on"] = on
	var sh := CheckBox.new()
	sh.name = "PlaylistShuffle"
	sh.text = "Zufällige Reihenfolge"
	sh.toggled.connect(func(v: bool) -> void: _set_playlist("shuffle", v))
	page.add_child(sh)
	_controls["playlist_shuffle"] = sh
	var hb := HBoxContainer.new()
	page.add_child(hb)
	hb.add_child(UiWidgets.button("Dateien…", _pick_music.bind(false), "Audiodateien wählen"))
	if not OS.has_feature("web"):
		hb.add_child(UiWidgets.button("Ordner…", _pick_music.bind(true), "Ganzen Ordner wählen"))
	hb.add_child(UiWidgets.button("Weiter", func() -> void: _call_playlist("next"), "Nächstes"))
	hb.add_child(
		UiWidgets.button("Leeren", func() -> void: _call_playlist("clear"), "Liste leeren")
	)
	var info := UiWidgets.label("", UiPalette.MUTED)
	info.name = "PlaylistInfo"
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(info)
	_controls["playlist_info"] = info
	var note := UiWidgets.label(
		(
			"Formate: OGG, MP3, WAV. Im Browser gilt die Auswahl bis zum Neuladen."
			if OS.has_feature("web")
			else "Formate: OGG, MP3, WAV. Die Auswahl wird gespeichert."
		),
		UiPalette.MUTED
	)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(note)
	if pl:
		pl.changed.connect(_refresh_music)
		pl.track_started.connect(func(_t: String) -> void: _refresh_music())


func _playlist() -> MusicPlaylist:
	var audio := UiData.autoload("Audio")
	return audio.get("playlist") as MusicPlaylist if audio and "playlist" in audio else null


func _set_playlist(prop: String, value: Variant) -> void:
	var pl := _playlist()
	if pl:
		pl.set(prop, value)
		if not OS.has_feature("web"):
			pl.save_config()
	_refresh_music()


func _call_playlist(method: String) -> void:
	var pl := _playlist()
	if pl:
		pl.call(method)
		if not OS.has_feature("web"):
			pl.save_config()
	_refresh_music()


func _pick_music(folder: bool) -> void:
	var pl := _playlist()
	if pl:
		pl.pick(self, folder)


func _refresh_music() -> void:
	var pl := _playlist()
	if not _controls.has("playlist_info"):
		return
	var info := _controls["playlist_info"] as Label
	if pl == null:
		info.text = "Nicht verfügbar."
		return
	(_controls["playlist_on"] as CheckBox).set_pressed_no_signal(pl.enabled)
	(_controls["playlist_shuffle"] as CheckBox).set_pressed_no_signal(pl.shuffle)
	if pl.tracks.is_empty():
		info.text = "Keine eigenen Stücke gewählt."
	else:
		info.text = (
			"%d Stück(e). Läuft: %s"
			% [pl.tracks.size(), pl.current_title() if pl.is_playing() else "–"]
		)


func _build_display() -> void:
	var page := _page("Anzeige")
	_check(page, "palette", "Paletten-Filter", "Gleicht Fremd-Assets an die Palette an")
	var hb := _row(page, "Fenstergröße")
	var ob := OptionButton.new()
	for f in [1, 2, 3]:
		ob.add_item("%d× (%d×%d)" % [f, 640 * f, 360 * f], f)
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
	_check(page, "enemy_anim", "Gegner bewegen sich im Kampf", "Zucken, Sprung und Aufblitzen")
	_check(page, "open_traces", "Offene Spuren auf der Karte", "Punkte, wo noch ein Fund wartet")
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
	cb.toggled.connect(func(on: bool) -> void: UiSettings.set_value(key, on))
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
	for key in [
		"palette", "fullscreen", "high_contrast", "large_text", "enemy_anim", "open_traces"
	]:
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
	_refresh_music()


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
	refresh()


func close() -> void:
	if not is_open:
		return
	rebinding = ""
	UiSettings.save_settings()
	super.close()
