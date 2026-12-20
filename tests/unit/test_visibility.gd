extends GutTest
## Sichtkegel: max. 5 Tiles, Wände/Türen verdecken, Gitter nicht.

const CORRIDOR := {
	"id": "vis",
	"width": 8,
	"height": 3,
	"layout":
	[
		"+-+-+-+-+-+-+-+-+",
		"|. . . . . . . .|",
		"+ +-+-+-+-+-+-+-+",
		"|.D. . . G . . .|",
		"+-+-+-+-+-+-+-+-+",
		"|# # # # # # # #|",
		"+-+-+-+-+-+-+-+-+",
	],
	"start": {"x": 0, "y": 0, "facing": "E"},
}


func test_depth_limited_to_five() -> void:
	var m := MapLoader.from_dict(CORRIDOR)
	var vis := m.visible_cells(Vector2i(0, 0), Dir.E, 5)
	assert_has(vis, Vector2i(5, 0))
	assert_does_not_have(vis, Vector2i(6, 0))


func test_closed_door_blocks_sight() -> void:
	var m := MapLoader.from_dict(CORRIDOR)
	var vis := m.visible_cells(Vector2i(0, 1), Dir.E, 5)
	assert_does_not_have(vis, Vector2i(1, 1))
	m.set_edge(Vector2i(0, 1), Dir.E, DungeonMap.Edge.DOOR_OPEN)
	vis = m.visible_cells(Vector2i(0, 1), Dir.E, 5)
	assert_has(vis, Vector2i(1, 1))


func test_grate_is_transparent() -> void:
	var m := MapLoader.from_dict(CORRIDOR)
	var vis := m.visible_cells(Vector2i(1, 1), Dir.E, 5)
	assert_has(vis, Vector2i(5, 1))


func test_side_view() -> void:
	var m := MapLoader.from_dict(CORRIDOR)
	# Von (0,1) nach Norden: (0,0) sichtbar, dann seitlich nach Osten im Kegel
	var vis := m.visible_cells(Vector2i(0, 1), Dir.N, 5, 1)
	assert_has(vis, Vector2i(0, 0))
	assert_has(vis, Vector2i(1, 0))
	assert_has(vis, Vector2i(2, 0))
	assert_does_not_have(vis, Vector2i(3, 0))
