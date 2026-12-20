extends Node
## Savegames (Autoload "SaveSystem").
##
## Jeder Bereich registriert sich als Provider mit zwei Methoden:
##     func save_data() -> Dictionary
##     func load_data(data: Dictionary) -> void
## SaveSystem.register_provider("party", self)
##
## Datei: user://saves/slot_<n>.json  (JSON, menschenlesbar)
## Header enthält den Unix-Zeitstempel für Offline-/Idle-Fortschritt.

const SAVE_DIR := "user://saves/"
const VERSION := 1
const AUTOSAVE_SLOT := 0

var save_dir: String = SAVE_DIR
var _providers: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func register_provider(key: String, provider: Object) -> void:
	assert(provider.has_method("save_data") and provider.has_method("load_data"))
	_providers[key] = provider


func unregister_provider(key: String) -> void:
	_providers.erase(key)


func slot_path(slot: int) -> String:
	return save_dir.path_join("slot_%d.json" % slot)


func save_game(slot: int = AUTOSAVE_SLOT) -> Error:
	DirAccess.make_dir_recursive_absolute(save_dir)
	var sections := {}
	for key in _providers.keys():
		var obj: Variant = _providers[key]
		if is_instance_valid(obj):
			sections[key] = (obj as Object).call("save_data")
		else:
			_providers.erase(key)  # freigegebener Provider
	var data := {
		"version": VERSION,
		"timestamp": int(Time.get_unix_time_from_system()),
		"game_version": ProjectSettings.get_setting("application/config/version", "0.0.0"),
		"sections": sections,
	}
	var f := FileAccess.open(slot_path(slot), FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	Events.game_saved.emit(slot)
	return OK


## Liest nur die Datei (ohne Provider zu befüllen). {} wenn nicht vorhanden.
func read_slot(slot: int) -> Dictionary:
	var path := slot_path(slot)
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


func load_game(slot: int = AUTOSAVE_SLOT) -> Error:
	var data := read_slot(slot)
	if data.is_empty():
		return ERR_FILE_NOT_FOUND
	var sections: Dictionary = data.get("sections", {})
	# "game" zuerst (Karte/Position), danach alle anderen Bereiche.
	var keys := _providers.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return a == "game" and b != "game")
	for key in keys:
		if not is_instance_valid(_providers[key]):
			_providers.erase(key)
			continue
		if sections.has(key):
			_providers[key].call("load_data", sections[key])
	Events.game_loaded.emit(slot)
	return OK


func has_save(slot: int = AUTOSAVE_SLOT) -> bool:
	return FileAccess.file_exists(slot_path(slot))


func delete_save(slot: int) -> void:
	if has_save(slot):
		DirAccess.remove_absolute(slot_path(slot))


## Unix-Zeitstempel des Spielstands (0 wenn keiner) – Basis für Offline-Fortschritt.
func get_save_timestamp(slot: int = AUTOSAVE_SLOT) -> int:
	return int(read_slot(slot).get("timestamp", 0))


## Sekunden seit dem letzten Speichern des Slots (0 wenn keiner).
func seconds_since_save(slot: int = AUTOSAVE_SLOT) -> int:
	var ts := get_save_timestamp(slot)
	if ts <= 0:
		return 0
	return maxi(0, int(Time.get_unix_time_from_system()) - ts)
