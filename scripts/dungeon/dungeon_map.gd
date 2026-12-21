class_name DungeonMap
extends RefCounted
## Laufzeit-Datenmodell einer Dungeon-Ebene.
##
## - Zellen (Tiles) haben einen Typ (Fels, Boden, Treppe ...).
## - Wände liegen auf den KANTEN zwischen Zellen (Wizardry-Stil, "dünne Wände").
##   Eine Felszelle (CELL_SOLID) wirkt nach außen automatisch wie vier Wände
##   (Grimrock-Stil, "Blockwände"). Beides lässt sich mischen.
## - Entities (Truhen, Hebel, NPCs, Spawns, Trigger ...) sind Dictionaries.
##
## Dateiformat & Laden: siehe MapLoader und docs/map-format.md.

## WATER_DEEP: blockiert ohne Freischaltung (Party.can_traverse("water"), #81);
## WATER_SHALLOW: begehbare Furt.
enum Cell {
	SOLID = 0,
	FLOOR = 1,
	STAIRS_UP = 2,
	STAIRS_DOWN = 3,
	PIT = 4,
	WATER_DEEP = 5,
	WATER_SHALLOW = 6,
}
enum Edge { OPEN = 0, WALL = 1, DOOR = 2, DOOR_OPEN = 3, SECRET = 4, GRATE = 5 }

var id: String = ""
var display_name: String = ""
var biome: String = "cellar"
var width: int = 0
var height: int = 0
var start_pos: Vector2i = Vector2i.ZERO
var start_facing: int = Dir.N
var meta: Dictionary = {}

## Zelltypen, row-major: cells[y * width + x]
var cells: PackedByteArray = PackedByteArray()
## Horizontale Kanten: Nordkante von (x, y) = h_edges[y * width + x], y in 0..height
var h_edges: PackedByteArray = PackedByteArray()
## Vertikale Kanten: Westkante von (x, y) = v_edges[y * (width + 1) + x], x in 0..width
var v_edges: PackedByteArray = PackedByteArray()
## Besuchte Zellen (Automap). 0 = unbekannt, 1 = gesehen, 2 = betreten.
var explored: PackedByteArray = PackedByteArray()
## Entities: Array[Dictionary] mit mind. "id", "type", "x", "y".
var entities: Array[Dictionary] = []


func _init(w: int = 0, h: int = 0) -> void:
	resize(w, h)


func resize(w: int, h: int) -> void:
	width = maxi(w, 0)
	height = maxi(h, 0)
	cells = PackedByteArray()
	cells.resize(width * height)
	cells.fill(Cell.FLOOR)
	h_edges = PackedByteArray()
	h_edges.resize(width * (height + 1))
	h_edges.fill(Edge.OPEN)
	v_edges = PackedByteArray()
	v_edges.resize((width + 1) * height)
	v_edges.fill(Edge.OPEN)
	explored = PackedByteArray()
	explored.resize(width * height)
	explored.fill(0)


# --- Zellen ---------------------------------------------------------------------


func in_bounds(p: Vector2i) -> bool:
	return p.x >= 0 and p.y >= 0 and p.x < width and p.y < height


func get_cell(p: Vector2i) -> int:
	if not in_bounds(p):
		return Cell.SOLID
	return cells[p.y * width + p.x]


func set_cell(p: Vector2i, cell_type: int) -> void:
	if in_bounds(p):
		cells[p.y * width + p.x] = cell_type


func is_solid(p: Vector2i) -> bool:
	return get_cell(p) == Cell.SOLID


## Kann die Party grundsätzlich auf diesem Feld stehen (ohne Entities)? Tiefes Wasser
## zählt nicht (Wegsuche, Validator, Gegner); der Mover lässt es mit Freischaltung zu.
func is_walkable(p: Vector2i) -> bool:
	var c := get_cell(p)
	return c != Cell.SOLID and c != Cell.WATER_DEEP


func is_deep_water(p: Vector2i) -> bool:
	return get_cell(p) == Cell.WATER_DEEP


func is_water(p: Vector2i) -> bool:
	var c := get_cell(p)
	return c == Cell.WATER_DEEP or c == Cell.WATER_SHALLOW


# --- Kanten -----------------------------------------------------------------------


## Index in h_edges/v_edges für Kante (p, dir). Gibt [is_horizontal, index] zurück,
## index = -1 wenn außerhalb.
func _edge_slot(p: Vector2i, dir: int) -> Array:
	match dir:
		Dir.N:
			if p.x < 0 or p.x >= width or p.y < 0 or p.y > height:
				return [true, -1]
			return [true, p.y * width + p.x]
		Dir.S:
			if p.x < 0 or p.x >= width or p.y + 1 < 0 or p.y + 1 > height:
				return [true, -1]
			return [true, (p.y + 1) * width + p.x]
		Dir.W:
			if p.y < 0 or p.y >= height or p.x < 0 or p.x > width:
				return [false, -1]
			return [false, p.y * (width + 1) + p.x]
		Dir.E:
			if p.y < 0 or p.y >= height or p.x + 1 < 0 or p.x + 1 > width:
				return [false, -1]
			return [false, p.y * (width + 1) + p.x + 1]
	return [true, -1]


## Roher Kantenwert (ohne Berücksichtigung von Felszellen).
func get_edge(p: Vector2i, dir: int) -> int:
	var slot := _edge_slot(p, dir)
	if slot[1] < 0:
		return Edge.WALL
	return h_edges[slot[1]] if slot[0] else v_edges[slot[1]]


func set_edge(p: Vector2i, dir: int, edge: int) -> void:
	var slot := _edge_slot(p, dir)
	if slot[1] < 0:
		return
	if slot[0]:
		h_edges[slot[1]] = edge
	else:
		v_edges[slot[1]] = edge


## Was sieht man an Seite `dir` der Zelle `p`? Berücksichtigt Felszellen:
## eine offene Kante zu einer Felszelle wird als Wand dargestellt.
## SECRET wird als WALL gemeldet (sieht aus wie Wand).
func get_face(p: Vector2i, dir: int) -> int:
	var e := get_edge(p, dir)
	if e == Edge.SECRET:
		return Edge.WALL
	if e == Edge.OPEN and is_solid(p + Dir.vec(dir)):
		return Edge.WALL
	return e


func edge_blocks_movement(p: Vector2i, dir: int) -> bool:
	var e := get_edge(p, dir)
	if e == Edge.OPEN or e == Edge.DOOR_OPEN:
		return not is_walkable(p + Dir.vec(dir))
	return true


func edge_blocks_sight(p: Vector2i, dir: int) -> bool:
	var e := get_edge(p, dir)
	if e == Edge.OPEN or e == Edge.DOOR_OPEN or e == Edge.GRATE:
		return is_solid(p + Dir.vec(dir))
	return true


static func is_door(edge: int) -> bool:
	return edge == Edge.DOOR or edge == Edge.DOOR_OPEN


# --- Entities -------------------------------------------------------------------------


func get_entity(entity_id: String) -> Dictionary:
	for e in entities:
		if e.get("id", "") == entity_id:
			return e
	return {}


func get_entities_at(p: Vector2i) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for e in entities:
		if int(e.get("x", -1)) == p.x and int(e.get("y", -1)) == p.y:
			result.append(e)
	return result


func get_entities_of_type(entity_type: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for e in entities:
		if e.get("type", "") == entity_type:
			result.append(e)
	return result


func add_entity(entity: Dictionary) -> void:
	if not entity.has("id") or str(entity["id"]).is_empty():
		entity["id"] = "%s_%d" % [entity.get("type", "entity"), entities.size()]
	entities.append(entity)


func remove_entity(entity_id: String) -> bool:
	for i in entities.size():
		if entities[i].get("id", "") == entity_id:
			entities.remove_at(i)
			return true
	return false


## Blockiert eine Entity auf diesem Feld die Bewegung? (props.blocks == true)
func has_blocking_entity(p: Vector2i) -> bool:
	for e in get_entities_at(p):
		if e.get("props", {}).get("blocks", false):
			return true
	return false


# --- Exploration (Automap) ----------------------------------------------------------


func get_explored(p: Vector2i) -> int:
	if not in_bounds(p):
		return 0
	return explored[p.y * width + p.x]


## Setzt den Explorationsstatus, aber nie zurück (gesehen < betreten).
## Gibt true zurück, wenn sich der Wert erhöht hat.
func mark_explored(p: Vector2i, level: int) -> bool:
	if not in_bounds(p):
		return false
	var i := p.y * width + p.x
	if explored[i] >= level:
		return false
	explored[i] = level
	return true


# --- Sichtbarkeit ------------------------------------------------------------------------


## Zellen im Sichtkegel: bis `depth` Felder voraus, seitlich bis `forward + side`.
## Wände, geschlossene Türen und Fels verdecken. Gibt Array[Vector2i] zurück,
## inklusive der eigenen Zelle. Wird für Automap ("gesehen"), Sprite-Culling
## und Gegner-Sichtung genutzt.
func visible_cells(pos: Vector2i, facing: int, depth: int = 5, side: int = 1) -> Array[Vector2i]:
	var visible: Dictionary = {pos: true}
	var frontier: Array[Vector2i] = [pos]
	var right_dir := Dir.turn_right(facing)
	var left_dir := Dir.turn_left(facing)
	# Breitensuche: nur vorwärts oder seitlich, nie zurück, innerhalb des Kegels.
	while not frontier.is_empty():
		var cur: Vector2i = frontier.pop_front()
		for d in [facing, left_dir, right_dir]:
			if edge_blocks_sight(cur, d):
				continue
			var nxt: Vector2i = cur + Dir.vec(d)
			if visible.has(nxt) or not in_bounds(nxt):
				continue
			var rel := _relative(pos, facing, nxt)
			if rel.y < 0 or rel.y > depth or absi(rel.x) > rel.y + side:
				continue
			visible[nxt] = true
			frontier.append(nxt)
	var out: Array[Vector2i] = []
	for k in visible.keys():
		out.append(k)
	return out


## Relativer Offset von `target` aus Sicht (pos, facing): x = rechts, y = vorne.
static func _relative(pos: Vector2i, facing: int, target: Vector2i) -> Vector2i:
	var d := target - pos
	var f := Dir.vec(facing)
	var r := Dir.vec(Dir.turn_right(facing))
	return Vector2i(d.x * r.x + d.y * r.y, d.x * f.x + d.y * f.y)


# --- Kopieren -------------------------------------------------------------------------------


func duplicate_map() -> DungeonMap:
	var m := DungeonMap.new()
	m.id = id
	m.display_name = display_name
	m.biome = biome
	m.width = width
	m.height = height
	m.start_pos = start_pos
	m.start_facing = start_facing
	m.meta = meta.duplicate(true)
	m.cells = cells.duplicate()
	m.h_edges = h_edges.duplicate()
	m.v_edges = v_edges.duplicate()
	m.explored = explored.duplicate()
	for e in entities:
		m.entities.append(e.duplicate(true))
	return m
