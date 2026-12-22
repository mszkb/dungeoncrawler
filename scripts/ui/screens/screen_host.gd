class_name UiScreenHost
extends Control
## Verwaltet modale Fenster (UiScreen) nach Namen; instanziert sie bei Bedarf aus
## scenes/ui/<datei>.tscn. Es ist immer höchstens ein Hauptfenster offen;
## Dialoge (Bestätigung, Level-Up ...) dürfen darüber liegen.

signal screen_opened(screen_name: String)
signal screen_closed(screen_name: String)

const SCENES := {
	"inventory": "res://scenes/ui/inventory_screen.tscn",
	"character": "res://scenes/ui/character_screen.tscn",
	"level_up": "res://scenes/ui/level_up_dialog.tscn",
	"automap": "res://scenes/ui/automap_screen.tscn",
	"idle": "res://scenes/ui/idle_screen.tscn",
	"offline_report": "res://scenes/ui/offline_report.tscn",
	"pause": "res://scenes/ui/pause_menu.tscn",
	"options": "res://scenes/ui/options_screen.tscn",
	"save_slots": "res://scenes/ui/save_slots.tscn",
	"credits": "res://scenes/ui/credits_screen.tscn",
	"title": "res://scenes/ui/title_menu.tscn",
	"party_setup": "res://scenes/ui/party_setup.tscn",
	"textbox": "res://scenes/ui/textbox.tscn",
	"spellbook": "res://scenes/ui/spellbook_screen.tscn",
	"game_over": "res://scenes/ui/game_over_screen.tscn",
	"rest": "res://scenes/ui/rest_screen.tscn",
}
## Fenster, die über anderen liegen dürfen (schließen das darunter nicht).
const STACKABLE := [
	"level_up", "offline_report", "options", "save_slots", "credits", "idle", "textbox"
]

## Bereich für die Fenster (#72: Mitte des Spielrahmens); leer = ganzer Bildschirm.
var content_rect := Rect2()

var _screens: Dictionary = {}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS


func get_screen(screen_name: String) -> UiScreen:
	if _screens.has(screen_name) and is_instance_valid(_screens[screen_name]):
		return _screens[screen_name]
	var path: String = SCENES.get(screen_name, "")
	if path.is_empty() or not ResourceLoader.exists(path):
		push_warning("UiScreenHost: unbekanntes Fenster '%s'" % screen_name)
		return null
	var s := (load(path) as PackedScene).instantiate() as UiScreen
	s.name = screen_name.to_pascal_case()
	add_child(s)
	if content_rect.has_area():
		s.fit_to(content_rect)
	s.closed.connect(func() -> void: screen_closed.emit(screen_name))
	_screens[screen_name] = s
	return s


## Öffnet ein Fenster. `arg` wird an `setup(arg)` übergeben (z. B. Charakter-Index).
func open(screen_name: String, arg: Variant = null) -> UiScreen:
	var s := get_screen(screen_name)
	if s == null:
		return null
	if not STACKABLE.has(screen_name):
		for other_name in _screens:
			if other_name != screen_name and not STACKABLE.has(other_name):
				close(other_name)
	if arg != null and s.has_method("setup"):
		s.call("setup", arg)
	move_child(s, get_child_count() - 1)
	s.open()
	screen_opened.emit(screen_name)
	return s


func close(screen_name: String) -> void:
	var s: UiScreen = _screens.get(screen_name)
	if s and is_instance_valid(s) and s.is_open:
		s.close()


func toggle(screen_name: String, arg: Variant = null) -> void:
	if is_open(screen_name):
		close(screen_name)
	else:
		open(screen_name, arg)


func is_open(screen_name: String) -> bool:
	var s: UiScreen = _screens.get(screen_name)
	return s != null and is_instance_valid(s) and s.is_open


func any_open() -> bool:
	for child in get_children():
		if child is UiScreen and child.is_open:
			return true
	return false


func close_all() -> void:
	for child in get_children():
		if child is UiScreen and child.is_open:
			child.close()
