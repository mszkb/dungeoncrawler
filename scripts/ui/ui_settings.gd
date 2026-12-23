class_name UiSettings
extends RefCounted
## Spieler-Optionen (#21, #23): Lautstärke, Palette, Fenster, Text, Kontrast,
## Sprache, Tastenbelegung. Gespeichert in user://settings.cfg (nicht im Savegame).

const PATH := "user://settings.cfg"
const DEFAULTS := {
	"vol_master": 1.0,
	"vol_music": 0.8,
	"vol_sfx": 0.8,
	"vol_ambient": 0.8,
	"vol_ui": 0.8,
	"vol_atmo": 0.8,
	"palette": false,
	"window_scale": 2,
	"fullscreen": false,
	"high_contrast": false,
	"large_text": false,
	"enemy_anim": true,
	"open_traces": false,
	"text_speed": 60.0,
	"locale": "de",
}
const BUSES := {
	"vol_master": &"Master",
	"vol_music": &"Music",
	"vol_sfx": &"SFX",
	"vol_ambient": &"Ambient",
	"vol_ui": &"UI",
	"vol_atmo": &"Atmo",
}
## Neu belegbare Actions -> Anzeigename.
const REBINDABLE := {
	"move_forward": "Vorwärts",
	"move_back": "Rückwärts",
	"strafe_left": "Seitlich links",
	"strafe_right": "Seitlich rechts",
	"turn_left": "Drehen links",
	"turn_right": "Drehen rechts",
	"interact": "Benutzen",
	"toggle_automap": "Karte",
	"open_inventory": "Inventar",
	"open_character": "Charakter",
	"open_spellbook": "Zauberbuch",
	"rest": "Rasten",
	"toggle_torch": "Fackel an/aus",
	"quick_save": "Schnellspeichern",
	"quick_load": "Schnellladen",
}
const LOCALES := {"de": "Deutsch", "en": "English (vorbereitet)"}

static var path := PATH
static var values: Dictionary = DEFAULTS.duplicate()
## Action -> Array[int] physische Keycodes (nur geänderte Actions).
static var keybinds: Dictionary = {}
static var _loaded := false


static func get_value(key: String) -> Variant:
	_ensure_loaded()
	return values.get(key, DEFAULTS.get(key))


static func set_value(key: String, value: Variant, apply_now := true) -> void:
	_ensure_loaded()
	values[key] = value
	if apply_now:
		apply_one(key)


static func reset_to_defaults() -> void:
	values = DEFAULTS.duplicate()
	keybinds.clear()
	InputMap.load_from_project_settings()
	_loaded = true


static func _ensure_loaded() -> void:
	if not _loaded:
		load_settings()


static func load_settings() -> void:
	_loaded = true
	values = DEFAULTS.duplicate()
	keybinds.clear()
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	for key in DEFAULTS:
		values[key] = cfg.get_value("options", key, DEFAULTS[key])
	if cfg.has_section("keys"):
		for action in cfg.get_section_keys("keys"):
			keybinds[action] = cfg.get_value("keys", action, [])


static func save_settings() -> Error:
	var cfg := ConfigFile.new()
	for key in values:
		cfg.set_value("options", key, values[key])
	for action in keybinds:
		cfg.set_value("keys", action, keybinds[action])
	return cfg.save(path)


## Alle Optionen anwenden (beim Start und nach dem Laden).
static func apply_all() -> void:
	_ensure_loaded()
	for key in values:
		apply_one(key)
	apply_keybinds()


static func apply_one(key: String) -> void:
	var v: Variant = values.get(key)
	if BUSES.has(key):
		var audio := UiData.autoload("Audio")
		if audio and audio.has_method("set_bus_volume"):
			audio.set_bus_volume(BUSES[key], float(v))
		return
	match key:
		"palette":
			var tree := Engine.get_main_loop() as SceneTree
			var view := DungeonView.find_in(tree) if tree else null
			if view:
				view.palette_enabled = bool(v)
		"window_scale", "fullscreen":
			_apply_window()
		"high_contrast":
			var theme := ThemeDB.get_project_theme()
			if theme:
				UiThemeBuilder.apply(theme, bool(v))
			else:
				UiPalette.high_contrast = bool(v)
			var t := Engine.get_main_loop() as SceneTree
			if t:
				t.call_group(&"ui_redraw", "queue_redraw")
		"locale":
			TranslationServer.set_locale(str(v))
		"large_text":
			var t2 := Engine.get_main_loop() as SceneTree
			if t2:
				t2.call_group(&"ui_text_size", "apply_text_size")


static func _apply_window() -> void:
	if DisplayServer.get_name() == "headless" or OS.has_feature("web"):
		return
	if bool(values.get("fullscreen", false)):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var s := clampi(int(values.get("window_scale", 2)), 1, 8)
	var base := Vector2i(
		ProjectSettings.get_setting("display/window/size/viewport_width", 640),
		ProjectSettings.get_setting("display/window/size/viewport_height", 360)
	)
	DisplayServer.window_set_size(base * s)


# --- Tastenbelegung -------------------------------------------------------------------


## Ersetzt die Tastatur-Belegung einer Action durch eine Taste (Gamepad bleibt).
static func rebind(action: String, physical_keycode: int) -> void:
	_ensure_loaded()
	keybinds[action] = [physical_keycode]
	_apply_keybind(action)


static func apply_keybinds() -> void:
	for action in keybinds:
		_apply_keybind(action)


static func _apply_keybind(action: String) -> void:
	if not InputMap.has_action(action):
		return
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			InputMap.action_erase_event(action, ev)
	for code: int in keybinds[action]:
		var ev := InputEventKey.new()
		ev.physical_keycode = code as Key
		InputMap.action_add_event(action, ev)


## Schriftgröße der Fließtexte (Log, Textboxen): Basisgröße bzw. anderthalbfach.
static func text_size() -> int:
	var s := UiThemeBuilder.base_size()
	return s * 3 / 2 if bool(get_value("large_text")) else s
