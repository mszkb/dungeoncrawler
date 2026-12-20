extends GutTest
## Pfadsuche der Auto-Erkundung (#59) – reine Logik auf einer kleinen Karte.

# Karte 4x2:   (0,0) (1,0) | (2,0) (3,0)     Wand zwischen 1 und 2 oben
#              (0,1) (1,1)  D(2,1) (3,1)     geschlossene Tür zwischen 1 und 2 unten
var _map: DungeonMap


func before_each() -> void:
	_map = DungeonMap.new(4, 2)
	_map.set_edge(Vector2i(1, 0), Dir.E, DungeonMap.Edge.WALL)
	_map.set_edge(Vector2i(1, 1), Dir.E, DungeonMap.Edge.DOOR)
	for y in 2:
		for x in 4:
			_map.mark_explored(Vector2i(x, y), 2)


func test_closed_door_blocks() -> void:
	assert_false(IdleExplorer.can_traverse(_map, Vector2i(1, 1), Dir.E))
	assert_eq(IdleExplorer.reachable(_map, Vector2i(0, 0)).size(), 4)


func test_open_door_passes() -> void:
	_map.set_edge(Vector2i(1, 1), Dir.E, DungeonMap.Edge.DOOR_OPEN)
	assert_eq(IdleExplorer.reachable(_map, Vector2i(0, 0)).size(), 8)
	var path := IdleExplorer.find_path(_map, Vector2i(0, 0), Vector2i(3, 0))
	assert_eq(path.size(), 5)
	assert_eq(path[-1], Vector2i(3, 0))


func test_only_entered_cells() -> void:
	_map.explored[1 * 4 + 1] = 1  # (1,1) nur gesehen
	assert_false(IdleExplorer.can_traverse(_map, Vector2i(0, 1), Dir.E))
	assert_eq(IdleExplorer.reachable(_map, Vector2i(0, 0)).size(), 3)


func test_blocking_entity_and_pit() -> void:
	_map.add_entity({"id": "c", "type": "chest", "x": 1, "y": 0, "props": {"blocks": true}})
	_map.set_cell(Vector2i(0, 1), DungeonMap.Cell.PIT)
	assert_eq(IdleExplorer.reachable(_map, Vector2i(0, 0)).size(), 1)


func test_route_visits_all_and_returns() -> void:
	var route := IdleExplorer.plan_route(_map, Vector2i(0, 0))
	assert_eq(route[-1], Vector2i(0, 0))
	var seen := {}
	var prev := Vector2i(0, 0)
	for c in route:
		assert_eq((c - prev).abs().x + (c - prev).abs().y, 1, "nur Nachbarschritte")
		seen[c] = true
		prev = c
	assert_eq(seen.size(), 4)


func test_route_is_deterministic() -> void:
	_map.set_edge(Vector2i(1, 1), Dir.E, DungeonMap.Edge.DOOR_OPEN)
	var a := IdleExplorer.plan_route(_map, Vector2i(0, 0))
	var b := IdleExplorer.plan_route(_map, Vector2i(0, 0))
	assert_eq(a, b)


func test_actions_to_neighbor() -> void:
	var p := Vector2i(1, 1)
	assert_eq(
		IdleExplorer.actions_to_neighbor(Dir.N, p, Vector2i(1, 0)), [GridMover.Action.FORWARD]
	)
	assert_eq(
		IdleExplorer.actions_to_neighbor(Dir.N, p, Vector2i(2, 1)),
		[GridMover.Action.TURN_RIGHT, GridMover.Action.FORWARD]
	)
	assert_eq(
		IdleExplorer.actions_to_neighbor(Dir.N, p, Vector2i(0, 1)),
		[GridMover.Action.TURN_LEFT, GridMover.Action.FORWARD]
	)
	assert_eq(IdleExplorer.actions_to_neighbor(Dir.N, p, Vector2i(1, 2)).size(), 3)
	assert_eq(IdleExplorer.actions_to_neighbor(Dir.N, p, Vector2i(3, 3)), [] as Array[int])


func test_entered_ratio() -> void:
	assert_almost_eq(IdleExplorer.entered_ratio(_map), 1.0, 0.0001)
	_map.explored.fill(0)
	assert_almost_eq(IdleExplorer.entered_ratio(_map), 0.0, 0.0001)
	assert_eq(IdleExplorer.entered_ratio(null), 0.0)
