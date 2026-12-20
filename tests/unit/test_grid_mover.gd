extends GutTest

const MAP := {
	"id": "mv",
	"width": 4,
	"height": 3,
	"layout":
	[
		"+-+-+-+-+",
		"|. .D. .|",
		"+ +-+ + +",
		"|.G. .|#|",
		"+ + + + +",
		"|. . . .|",
		"+-+-+-+-+",
	],
	"start": {"x": 0, "y": 0, "facing": "E"},
}

var mover: GridMover


func before_each() -> void:
	mover = GridMover.new(MapLoader.from_dict(MAP))
	mover.place(Vector2i(0, 0), Dir.E)


func test_forward_moves_instantly() -> void:
	watch_signals(mover)
	assert_true(mover.perform(GridMover.Action.FORWARD))
	assert_eq(mover.pos, Vector2i(1, 0))
	assert_eq(mover.facing, Dir.E)
	assert_signal_emitted_with_parameters(mover, "moved", [Vector2i(1, 0), Dir.E])


func test_wall_blocks_and_bumps() -> void:
	mover.place(Vector2i(0, 0), Dir.N)
	watch_signals(mover)
	assert_false(mover.perform(GridMover.Action.FORWARD))
	assert_eq(mover.pos, Vector2i(0, 0))
	assert_signal_emitted_with_parameters(mover, "bumped", [Vector2i(0, 0), Dir.N, "wall"])


func test_closed_door_blocks_open_door_passes() -> void:
	mover.place(Vector2i(1, 0), Dir.E)
	assert_eq(mover.block_reason(Dir.E), "door")
	mover.map.set_edge(Vector2i(1, 0), Dir.E, DungeonMap.Edge.DOOR_OPEN)
	assert_true(mover.perform(GridMover.Action.FORWARD))
	assert_eq(mover.pos, Vector2i(2, 0))


func test_grate_blocks() -> void:
	mover.place(Vector2i(0, 1), Dir.E)
	assert_eq(mover.block_reason(Dir.E), "grate")


func test_solid_cell_blocks() -> void:
	mover.place(Vector2i(3, 0), Dir.S)
	assert_eq(mover.block_reason(Dir.S), "wall")


func test_strafe_and_back_keep_facing() -> void:
	mover.place(Vector2i(0, 1), Dir.E)
	assert_true(mover.perform(GridMover.Action.STRAFE_RIGHT))
	assert_eq(mover.pos, Vector2i(0, 2))
	assert_eq(mover.facing, Dir.E)
	assert_true(mover.perform(GridMover.Action.STRAFE_LEFT))
	assert_true(mover.perform(GridMover.Action.BACK) == false)  # Westwand
	assert_eq(mover.facing, Dir.E)


func test_turning() -> void:
	mover.perform(GridMover.Action.TURN_LEFT)
	assert_eq(mover.facing, Dir.N)
	mover.perform(GridMover.Action.TURN_RIGHT)
	mover.perform(GridMover.Action.TURN_RIGHT)
	assert_eq(mover.facing, Dir.S)
	assert_eq(mover.pos, Vector2i(0, 0))


func test_dynamic_blocker_callback() -> void:
	mover.blocker_check = func(c: Vector2i) -> bool: return c == Vector2i(1, 0)
	assert_eq(mover.block_reason(Dir.E), "blocker")


func test_blocking_entity() -> void:
	mover.map.add_entity({"id": "b", "type": "deco", "x": 1, "y": 0, "props": {"blocks": true}})
	assert_false(mover.can_step(Dir.E))


func test_visited_marks_automap() -> void:
	watch_signals(mover)
	mover.perform(GridMover.Action.FORWARD)
	assert_eq(mover.map.get_explored(Vector2i(1, 0)), 2)
	assert_signal_emitted(mover, "visited")
	# gesehen, aber nicht betreten
	mover.place(Vector2i(0, 0), Dir.S)
	assert_eq(mover.map.get_explored(Vector2i(0, 2)), 1)
