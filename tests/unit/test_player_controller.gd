extends GutTest
## Bewegungstempo (#82): Feldwechsel höchstens alle step_interval Sekunden.

const MAP := {
	"id": "tempo",
	"width": 8,
	"height": 1,
	"layout": ["+-+-+-+-+-+-+-+-+", "|. . . . . . . .|", "+-+-+-+-+-+-+-+-+"],
	"start": {"x": 0, "y": 0, "facing": "E"},
}

var ctrl: PlayerController
var _old_map: DungeonMap
var _old_mover: GridMover
var _old_mode: int


func before_each() -> void:
	_old_map = Game.map
	_old_mover = Game.mover
	_old_mode = Game.mode
	Game.map = MapLoader.from_dict(MAP)
	Game.mover = GridMover.new(Game.map)
	Game.mover.place(Vector2i.ZERO, Dir.E)
	Game.mode = Game.Mode.EXPLORE
	ctrl = PlayerController.new()
	add_child_autofree(ctrl)
	ctrl.set_process(false)  # Zeit nur über _process(delta) im Test


func after_each() -> void:
	Input.action_release(&"move_forward")
	Input.action_release(&"turn_left")
	Game.map = _old_map
	Game.mover = _old_mover
	Game.mode = _old_mode


func _press(action: StringName) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.action_press(action)
	ctrl._unhandled_input(ev)


func test_interval_comes_from_data() -> void:
	assert_almost_eq(MoveRules.step_interval(), 0.25, 0.0001)
	assert_almost_eq(ctrl.step_interval, 0.25, 0.0001)


func test_spamming_moves_once_per_interval() -> void:
	# 1 s lang alle 20 ms drücken: Schritte bei 0, 250, 500 und 750 ms.
	for i in 50:
		ctrl.perform(GridMover.Action.FORWARD)
		ctrl._process(0.02)
	assert_eq(Game.mover.pos.x, 4)


func test_limit_covers_all_step_directions() -> void:
	assert_true(ctrl.perform(GridMover.Action.FORWARD))
	assert_false(ctrl.perform(GridMover.Action.BACK))
	Game.mover.turn(Dir.N)
	assert_false(ctrl.perform(GridMover.Action.STRAFE_RIGHT))
	assert_eq(Game.mover.pos.x, 1)
	ctrl._process(0.25)
	assert_true(ctrl.perform(GridMover.Action.STRAFE_RIGHT))
	assert_eq(Game.mover.pos.x, 2)


func test_turning_is_not_limited() -> void:
	ctrl.perform(GridMover.Action.FORWARD)
	assert_true(ctrl.perform(GridMover.Action.TURN_LEFT))
	assert_true(ctrl.perform(GridMover.Action.TURN_LEFT))
	assert_eq(Game.mover.facing, Dir.W)


func test_bump_does_not_start_cooldown() -> void:
	Game.mover.turn(Dir.N)
	assert_false(ctrl.perform(GridMover.Action.FORWARD))
	Game.mover.turn(Dir.E)
	assert_true(ctrl.perform(GridMover.Action.FORWARD))


func test_held_key_respects_interval() -> void:
	_press(&"move_forward")
	var last := Game.mover.pos.x
	var since := 0.0
	var steps := 1
	for i in 100:
		ctrl._process(0.01)
		since += 0.01
		if Game.mover.pos.x != last:
			assert_gt(since, 0.249, "Abstand zum vorigen Schritt")
			last = Game.mover.pos.x
			since = 0.0
			steps += 1
	assert_between(steps, 4, 5)


func test_press_during_cooldown_steps_once_ready() -> void:
	ctrl.perform(GridMover.Action.FORWARD)
	ctrl._process(0.1)
	_press(&"move_forward")
	assert_eq(Game.mover.pos.x, 1)
	ctrl._process(0.16)
	assert_eq(Game.mover.pos.x, 2)


func test_auto_run_never_faster_than_limit() -> void:
	var run := IdleAutoRun.new()
	run.configure({"step_interval": 0.05})
	assert_almost_eq(run.step_interval, 0.25, 0.0001)
	run.free()
