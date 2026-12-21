class_name GridMover
extends RefCounted
## Position + Blickrichtung der Party und die Bewegungsregeln (Wizardry-Stil).
## Reine Logik ohne Nodes -> gut testbar. Bewegung ist sofort (keine Tweens).
##
## Signale werden lokal emittiert; Game leitet sie an den Events-Bus weiter.

signal moved(pos: Vector2i, facing: int)
signal turned(facing: int)
signal bumped(pos: Vector2i, dir: int, reason: String)
signal visited(pos: Vector2i)

enum Action { FORWARD, BACK, STRAFE_LEFT, STRAFE_RIGHT, TURN_LEFT, TURN_RIGHT }

var map: DungeonMap
var pos: Vector2i = Vector2i.ZERO
var facing: int = Dir.N
## Optionaler Zusatz-Check für dynamische Blocker (Gegner, NPCs ...):
## func(cell: Vector2i) -> bool  (true = blockiert)
var blocker_check: Callable = Callable()
## Freischaltung für Terrain (#81): Callable(kind: String) -> bool. Leer = Party.can_traverse.
var traverse_check: Callable = Callable()
## Sichtweite für "gesehen"-Markierung der Automap.
var sight_depth: int = 5
## Debug-Cheat (#71): durch Wände/Blocker laufen (nur innerhalb der Karte).
var noclip: bool = false


func _init(
	p_map: DungeonMap = null, p_pos: Vector2i = Vector2i.ZERO, p_facing: int = Dir.N
) -> void:
	map = p_map
	pos = p_pos
	facing = p_facing


func place(p_pos: Vector2i, p_facing: int) -> void:
	pos = p_pos
	facing = p_facing
	_mark_explored()


## Führt eine Aktion aus. Gibt true zurück, wenn sich Position/Richtung geändert hat.
func perform(action: int) -> bool:
	match action:
		Action.FORWARD:
			return step(facing)
		Action.BACK:
			return step(Dir.opposite(facing))
		Action.STRAFE_LEFT:
			return step(Dir.turn_left(facing))
		Action.STRAFE_RIGHT:
			return step(Dir.turn_right(facing))
		Action.TURN_LEFT:
			turn(Dir.turn_left(facing))
			return true
		Action.TURN_RIGHT:
			turn(Dir.turn_right(facing))
			return true
	return false


func turn(new_facing: int) -> void:
	facing = wrapi(new_facing, 0, 4)
	_mark_explored()
	turned.emit(facing)


## Warum wäre ein Schritt in Richtung `dir` blockiert? "" = frei.
func block_reason(dir: int) -> String:
	if map == null:
		return "no_map"
	var target := pos + Dir.vec(dir)
	if noclip:
		return "" if map.in_bounds(target) else "wall"
	var e := map.get_edge(pos, dir)
	match e:
		DungeonMap.Edge.WALL, DungeonMap.Edge.SECRET:
			return "wall"
		DungeonMap.Edge.DOOR:
			return "door"
		DungeonMap.Edge.GRATE:
			return "grate"
	if map.is_deep_water(target):
		if not can_traverse("water"):
			return "water"
	elif not map.is_walkable(target):
		return "wall"
	if map.has_blocking_entity(target):
		return "blocker"
	if blocker_check.is_valid() and blocker_check.call(target):
		return "blocker"
	return ""


## Darf die Party dieses Terrain betreten (z. B. "water")?
func can_traverse(kind: String) -> bool:
	if traverse_check.is_valid():
		return bool(traverse_check.call(kind))
	var party := Engine.get_main_loop().root.get_node_or_null("Party") as Node
	return party != null and party.has_method("can_traverse") and party.call("can_traverse", kind)


func can_step(dir: int) -> bool:
	return block_reason(dir).is_empty()


## Schritt in absolute Richtung `dir` (Blickrichtung bleibt).
func step(dir: int) -> bool:
	var reason := block_reason(dir)
	if not reason.is_empty():
		bumped.emit(pos, dir, reason)
		return false
	pos += Dir.vec(dir)
	_mark_explored()
	moved.emit(pos, facing)
	return true


## Feld direkt vor der Party.
func front_cell() -> Vector2i:
	return pos + Dir.vec(facing)


func _mark_explored() -> void:
	if map == null:
		return
	for c in map.visible_cells(pos, facing, sight_depth, 1):
		map.mark_explored(c, 1)
	if map.mark_explored(pos, 2):
		visited.emit(pos)
