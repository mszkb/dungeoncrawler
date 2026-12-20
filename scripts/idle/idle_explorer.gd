class_name IdleExplorer
extends RefCounted
## Pfadsuche für die Auto-Erkundung (#59) – reine Logik auf `DungeonMap`.
##
## Begehbar sind nur bereits BETRETENE Zellen (explored == 2) über Kanten, die
## die Bewegung nicht blockieren (offen / offene Tür). Geschlossene Türen,
## Gitter, Fels und blockierende Entities sind tabu.

const ENTERED := 2


## Anteil betretener begehbarer Zellen (0..1).
static func entered_ratio(map: DungeonMap) -> float:
	if map == null:
		return 0.0
	var walkable := 0
	var entered := 0
	for y in map.height:
		for x in map.width:
			var p := Vector2i(x, y)
			if not map.is_walkable(p):
				continue
			walkable += 1
			if map.get_explored(p) >= ENTERED:
				entered += 1
	return float(entered) / float(walkable) if walkable > 0 else 0.0


## Darf die Auto-Erkundung von `from` in Richtung `dir` gehen?
static func can_traverse(map: DungeonMap, from: Vector2i, dir: int) -> bool:
	var to := from + Dir.vec(dir)
	if not map.in_bounds(to) or map.get_explored(to) < ENTERED:
		return false
	if map.edge_blocks_movement(from, dir):
		return false
	if map.get_cell(to) == DungeonMap.Cell.PIT:
		return false
	return not map.has_blocking_entity(to)


## Breitensuche: Abstände/Vorgänger aller erreichbaren Zellen ab `start`.
## Ergebnis: {cell: previous_cell}; start zeigt auf sich selbst.
static func reachable(map: DungeonMap, start: Vector2i) -> Dictionary:
	var prev := {start: start}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var cur: Vector2i = queue.pop_front()
		for d in 4:
			if not can_traverse(map, cur, d):
				continue
			var nxt: Vector2i = cur + Dir.vec(d)
			if prev.has(nxt):
				continue
			prev[nxt] = cur
			queue.append(nxt)
	return prev


## Kürzester Weg (ohne Startzelle, mit Ziel). [] wenn unerreichbar oder from == to.
static func find_path(map: DungeonMap, from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var prev := reachable(map, from)
	return _walk_back(prev, from, to)


static func _walk_back(prev: Dictionary, from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	if not prev.has(to) or from == to:
		return path
	var cur := to
	while cur != from:
		path.push_front(cur)
		cur = prev[cur]
	return path


## Rundgang: besucht alle erreichbaren betretenen Zellen (gierig: nächstes
## unbesuchtes Feld) und kehrt zum Start zurück. Liefert die Zellfolge ohne Start.
static func plan_route(map: DungeonMap, start: Vector2i) -> Array[Vector2i]:
	var route: Array[Vector2i] = []
	if map == null:
		return route
	var todo := reachable(map, start)
	var visited := {start: true}
	var cur := start
	while visited.size() < todo.size():
		var prev := reachable(map, cur)
		var best := Vector2i(-1, -1)
		var best_len := 1 << 30
		# Deterministisch: BFS-Reihenfolge ist fest, kürzester Weg gewinnt.
		for cell: Vector2i in prev:
			if visited.has(cell):
				continue
			var n := _walk_back(prev, cur, cell).size()
			if n < best_len:
				best_len = n
				best = cell
		if best == Vector2i(-1, -1):
			break
		for c in _walk_back(prev, cur, best):
			route.append(c)
			visited[c] = true
		cur = best
	route.append_array(find_path(map, cur, start))
	return route


## Aktionen (GridMover.Action), um vom Blick `facing` aus ein Nachbarfeld zu betreten.
static func actions_to_neighbor(facing: int, from: Vector2i, to: Vector2i) -> Array[int]:
	var actions: Array[int] = []
	var delta := to - from
	var dir := Dir.VECTORS.find(delta)
	if dir < 0:
		return actions
	if dir == Dir.turn_right(facing):
		actions.append(GridMover.Action.TURN_RIGHT)
	elif dir == Dir.turn_left(facing):
		actions.append(GridMover.Action.TURN_LEFT)
	elif dir == Dir.opposite(facing):
		actions.append(GridMover.Action.TURN_RIGHT)
		actions.append(GridMover.Action.TURN_RIGHT)
	actions.append(GridMover.Action.FORWARD)
	return actions
