class_name UiAutomapNotes
extends RefCounted
## Eigene Kartennotizen/Marker pro Karte (#20). SaveSystem-Provider "automap".
## Der Explorationsstand selbst liegt in DungeonMap.explored (speichert Game).

const SAVE_KEY := "automap"

static var instance: UiAutomapNotes

## map_id -> { "x,y": "Text" }
var notes: Dictionary = {}


static func get_instance() -> UiAutomapNotes:
	if instance == null:
		instance = UiAutomapNotes.new()
	SaveSystem.register_provider(SAVE_KEY, instance)
	return instance


static func _key(cell: Vector2i) -> String:
	return "%d,%d" % [cell.x, cell.y]


func set_note(map_id: String, cell: Vector2i, text: String) -> void:
	var m: Dictionary = notes.get(map_id, {})
	if text.strip_edges().is_empty():
		m.erase(_key(cell))
	else:
		m[_key(cell)] = text.strip_edges()
	notes[map_id] = m


func get_note(map_id: String, cell: Vector2i) -> String:
	return str(notes.get(map_id, {}).get(_key(cell), ""))


## Alle Notizen einer Karte als {Vector2i: Text}.
func notes_for(map_id: String) -> Dictionary:
	var out := {}
	var m: Dictionary = notes.get(map_id, {})
	for k: String in m:
		var parts := k.split(",")
		if parts.size() == 2:
			out[Vector2i(int(parts[0]), int(parts[1]))] = m[k]
	return out


func clear() -> void:
	notes.clear()


func save_data() -> Dictionary:
	return {"notes": notes.duplicate(true)}


func load_data(data: Dictionary) -> void:
	notes = data.get("notes", {}).duplicate(true)
