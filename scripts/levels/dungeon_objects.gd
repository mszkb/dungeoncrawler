class_name DungeonObjects
extends Node
## Interaktive Dungeon-Objekte (Bereich Levels, #55). M0-Grundversion:
## - Türen vor der Party öffnen/schließen (Taste "interact")
## - Schilder (type "sign") vorlesen
## - Treppen (type "stairs", props.target_*) beim Betreten benutzen
## Wird vom Levels-Bereich erweitert (Schalter, Fallen, Truhen, Geheimtüren ...).


func _ready() -> void:
	Events.interact_requested.connect(_on_interact)
	Events.cell_entered.connect(_on_cell_entered)


func _on_interact(cell: Vector2i, dir: int) -> void:
	var map := Game.map
	var here := Game.mover.pos
	var edge := map.get_edge(here, dir)
	if edge == DungeonMap.Edge.DOOR:
		if _door_locked(here, dir):
			Events.log_message("Die Tür ist verschlossen.", "info")
			return
		Game.set_edge(here, dir, DungeonMap.Edge.DOOR_OPEN)
		Events.log_message("Die Tür öffnet sich.", "info")
		return
	if edge == DungeonMap.Edge.DOOR_OPEN:
		Game.set_edge(here, dir, DungeonMap.Edge.DOOR)
		Events.log_message("Die Tür schließt sich.", "info")
		return
	# Wand-Objekte der eigenen Zelle (facing == dir) und Objekte im Feld davor
	for e in map.get_entities_at(here) + map.get_entities_at(cell):
		if e.get("type") == "sign":
			Events.log_message(str(e.get("props", {}).get("text", "...")), "info")
			return


func _door_locked(cell: Vector2i, dir: int) -> bool:
	for e in Game.map.get_entities_of_type("door"):
		if Vector2i(int(e.get("x", -1)), int(e.get("y", -1))) == cell:
			if int(e.get("facing", -1)) == dir and e.get("props", {}).get("locked", false):
				return true
	return false


func _on_cell_entered(cell: Vector2i) -> void:
	for e in Game.map.get_entities_at(cell):
		if e.get("type") == "stairs":
			var p: Dictionary = e.get("props", {})
			if p.has("target_map"):
				var target := Vector2i(int(p.get("target_x", -1)), int(p.get("target_y", -1)))
				Events.log_message("Ihr nehmt die Treppe.", "info")
				Events.map_change_requested.emit(
					str(p["target_map"]), target, Dir.parse(p.get("target_facing", "N"))
				)
