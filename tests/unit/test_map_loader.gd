extends GutTest

const SMALL := {
	"id": "small",
	"width": 3,
	"height": 2,
	"start": {"x": 0, "y": 0, "facing": "E"},
	"legend": {"c": {"type": "chest", "props": {"blocks": true}}},
	"layout":
	[
		"+-+-+-+",
		"|. .Dc|",
		"+ +G+-+",
		"|.S.|#|",
		"+-+-+-+",
	],
	"entities": [{"id": "n1", "type": "npc", "x": 0, "y": 1, "facing": "S"}],
}


func test_load_test_map_16x16() -> void:
	var m := MapLoader.load_map("test_16")
	assert_not_null(m)
	assert_eq(MapLoader.last_errors.size(), 0, str(MapLoader.last_errors))
	assert_eq(m.width, 16)
	assert_eq(m.height, 16)
	assert_eq(m.biome, "cellar")
	assert_true(m.is_walkable(m.start_pos))


func test_parse_edges_and_cells() -> void:
	var m := MapLoader.from_dict(SMALL)
	assert_eq(MapLoader.last_errors.size(), 0, str(MapLoader.last_errors))
	assert_eq(m.get_edge(Vector2i(0, 0), Dir.N), DungeonMap.Edge.WALL)
	assert_eq(m.get_edge(Vector2i(0, 0), Dir.E), DungeonMap.Edge.OPEN)
	assert_eq(m.get_edge(Vector2i(1, 0), Dir.E), DungeonMap.Edge.DOOR)
	# geteilte Kante: Ost von (1,0) == West von (2,0)
	assert_eq(m.get_edge(Vector2i(2, 0), Dir.W), DungeonMap.Edge.DOOR)
	assert_eq(m.get_edge(Vector2i(1, 0), Dir.S), DungeonMap.Edge.GRATE)
	assert_eq(m.get_edge(Vector2i(0, 1), Dir.E), DungeonMap.Edge.SECRET)
	assert_eq(m.get_cell(Vector2i(2, 1)), DungeonMap.Cell.SOLID)
	assert_eq(m.start_facing, Dir.E)


func test_legend_creates_entity() -> void:
	var m := MapLoader.from_dict(SMALL)
	var at := m.get_entities_at(Vector2i(2, 0))
	assert_eq(at.size(), 1)
	assert_eq(at[0]["type"], "chest")
	assert_true(m.has_blocking_entity(Vector2i(2, 0)))
	assert_eq(m.get_entity("n1")["facing"], Dir.S)


func test_faces_and_blocking() -> void:
	var m := MapLoader.from_dict(SMALL)
	# Geheimtür sieht aus wie Wand und blockiert
	assert_eq(m.get_face(Vector2i(0, 1), Dir.E), DungeonMap.Edge.WALL)
	assert_true(m.edge_blocks_movement(Vector2i(0, 1), Dir.E))
	# Gitter: blockiert Bewegung, nicht Sicht
	assert_true(m.edge_blocks_movement(Vector2i(1, 0), Dir.S))
	assert_false(m.edge_blocks_sight(Vector2i(1, 0), Dir.S))
	# offene Kante zu Fels wird als Wand gezeigt
	assert_eq(m.get_face(Vector2i(1, 1), Dir.E), DungeonMap.Edge.WALL)


func test_invalid_chars_reported() -> void:
	var bad := SMALL.duplicate(true)
	bad["layout"][1] = "|. X c|"
	MapLoader.from_dict(bad)
	assert_gt(MapLoader.last_errors.size(), 0)


func test_validate_start_on_solid() -> void:
	var bad := SMALL.duplicate(true)
	bad["start"] = {"x": 2, "y": 1}
	MapLoader.from_dict(bad)
	assert_gt(MapLoader.last_errors.size(), 0)


func test_roundtrip_to_dict() -> void:
	var m := MapLoader.from_dict(SMALL)
	var m2 := MapLoader.from_dict(MapLoader.to_dict(m))
	assert_eq(m2.cells, m.cells)
	assert_eq(m2.h_edges, m.h_edges)
	assert_eq(m2.v_edges, m.v_edges)
	assert_eq(m2.entities.size(), m.entities.size())


func test_all_shipped_maps_valid() -> void:
	for f in DirAccess.get_files_at(MapLoader.MAP_DIR):
		if not f.ends_with(".json"):
			continue
		var m := MapLoader.load_map(MapLoader.MAP_DIR + f)
		assert_not_null(m, f)
		assert_eq(MapLoader.last_errors.size(), 0, "%s: %s" % [f, MapLoader.last_errors])


func test_legend_facing_parsed() -> void:
	var d := SMALL.duplicate(true)
	d["legend"]["c"]["facing"] = "W"
	var m := MapLoader.from_dict(d)
	assert_eq(m.get_entities_at(Vector2i(2, 0))[0]["facing"], Dir.W)
