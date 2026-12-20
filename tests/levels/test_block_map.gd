extends GutTest
## Konverter Block-Skizze -> Kartenformat (#4).

const SRC := {
	"id": "blk",
	"name": "Block-Test",
	"biome": "cellar",
	"start": {"x": 1, "y": 1, "facing": "E"},
	"legend":
	{
		"L": {"type": "door", "id": "door_x", "cell": "D", "props": {"locked": true}},
		"c": {"type": "chest", "props": {"blocks": true}},
		"l": {"type": "lever", "facing": "N", "props": {"targets": ["door_x"]}},
	},
	"blocks":
	[
		"#######",
		"#.L.#c#",
		"#.#.#.#",
		"#.G...#",
		"#l#####",
	],
	"edges": [[3, 3, "E", "|"]],
}


func test_converts_to_valid_map() -> void:
	var d := BlockMap.convert_source(SRC)
	assert_eq(BlockMap.last_errors.size(), 0, str(BlockMap.last_errors))
	assert_eq(d["width"], 7)
	assert_eq(d["height"], 5)
	assert_eq(d["layout"].size(), 11)
	var m := MapLoader.from_dict(d)
	assert_eq(MapLoader.last_errors.size(), 0, str(MapLoader.last_errors))
	assert_eq(m.get_cell(Vector2i(0, 0)), DungeonMap.Cell.SOLID)
	assert_eq(m.get_cell(Vector2i(2, 1)), DungeonMap.Cell.FLOOR)


func test_door_cell_direction() -> void:
	var m := MapLoader.from_dict(BlockMap.convert_source(SRC))
	# "L" auf (2,1): Gang Ost-West -> Tür auf der Westkante
	assert_eq(m.get_edge(Vector2i(2, 1), Dir.W), DungeonMap.Edge.DOOR)
	assert_eq(m.get_edge(Vector2i(1, 1), Dir.E), DungeonMap.Edge.DOOR)
	assert_eq(m.get_edge(Vector2i(2, 1), Dir.E), DungeonMap.Edge.OPEN)
	# "G" auf (2,3): Gang Ost-West -> Gitter auf der Westkante
	assert_eq(m.get_edge(Vector2i(2, 3), Dir.W), DungeonMap.Edge.GRATE)


func test_legend_entities_get_edge_and_facing() -> void:
	var m := MapLoader.from_dict(BlockMap.convert_source(SRC))
	var door := m.get_entity("door_x")
	assert_eq(int(door["facing"]), Dir.W)
	assert_eq(door["x"], 2)
	var lever := m.get_entity("lever_1_4")
	assert_eq(int(lever["facing"]), Dir.N)
	assert_false(m.get_entity("chest_5_1").is_empty())


func test_extra_edges() -> void:
	var m := MapLoader.from_dict(BlockMap.convert_source(SRC))
	assert_eq(m.get_edge(Vector2i(3, 3), Dir.E), DungeonMap.Edge.WALL)
	assert_eq(m.get_edge(Vector2i(4, 3), Dir.W), DungeonMap.Edge.WALL)


func test_ambiguous_door_reported() -> void:
	var bad := SRC.duplicate(true)
	bad["blocks"][3] = "#.D...#"
	bad["blocks"][2] = "#.....#"
	bad["blocks"][4] = "#l.####"
	BlockMap.convert_source(bad)
	assert_gt(BlockMap.last_errors.size(), 0)


func test_unknown_char_reported() -> void:
	var bad := SRC.duplicate(true)
	bad["blocks"][1] = "#.L.#Z#"
	BlockMap.convert_source(bad)
	assert_gt(BlockMap.last_errors.size(), 0)


func test_numbers_stay_integers() -> void:
	var d := BlockMap.convert_source(JSON.parse_string(JSON.stringify(SRC)))
	var text := BlockMap.to_json(d)
	assert_false(text.contains("1.0"), "ganze Zahlen ohne .0")


## data/maps muss zu tools/maps/src passen (sonst "map_tool.gd -- build" vergessen).
func test_shipped_maps_up_to_date() -> void:
	var src_dir := "res://tools/maps/src/"
	var n := 0
	for f in DirAccess.get_files_at(src_dir):
		if not f.ends_with(".json"):
			continue
		n += 1
		var expected := BlockMap.to_json(BlockMap.convert_file(src_dir + f))
		assert_eq(BlockMap.last_errors.size(), 0, "%s: %s" % [f, BlockMap.last_errors])
		var actual := FileAccess.get_file_as_string(MapLoader.MAP_DIR + f)
		assert_eq(actual, expected, "%s nicht aktuell – map_tool.gd -- build ausführen" % f)
	assert_gte(n, 4)
