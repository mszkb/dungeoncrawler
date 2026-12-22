extends GutTest
## Smoke-Test: Hauptszene startet, Karte wird geladen, Bewegung + Tür funktionieren.

var main: Node
var _old_start: Variant


func before_each() -> void:
	# Diese Tests nutzen die Engine-Testkarte, unabhängig von der Spiel-Startkarte.
	_old_start = ProjectSettings.get_setting("game/start_map")
	ProjectSettings.set_setting("game/start_map", "test_16")
	Game.reset()
	main = load("res://scenes/main/main.tscn").instantiate()
	add_child_autofree(main)
	await wait_process_frames(2)


func after_each() -> void:
	ProjectSettings.set_setting("game/start_map", _old_start)


func test_main_loads_start_map() -> void:
	assert_not_null(Game.map)
	assert_eq(Game.map.id, "test_16")
	assert_eq(Game.mode, Game.Mode.EXPLORE)
	assert_eq(Game.mover.pos, Game.map.start_pos)


func test_controller_moves_and_opens_door() -> void:
	var ctrl: PlayerController = main.get_node("PlayerController")
	Game.mover.place(Vector2i(1, 1), Dir.E)
	ctrl.step_interval = 0.0  # Tempo: test_player_controller.gd
	assert_true(ctrl.perform(GridMover.Action.FORWARD))
	assert_true(ctrl.perform(GridMover.Action.FORWARD))
	assert_eq(Game.mover.pos, Vector2i(3, 1))
	# Tür zwischen (3,1) und (4,1)
	assert_false(ctrl.perform(GridMover.Action.FORWARD))
	ctrl.interact()
	assert_eq(Game.map.get_edge(Vector2i(3, 1), Dir.E), DungeonMap.Edge.DOOR_OPEN)
	assert_true(ctrl.perform(GridMover.Action.FORWARD))
	assert_eq(Game.mover.pos, Vector2i(4, 1))


func test_input_block_stops_movement() -> void:
	var ctrl: PlayerController = main.get_node("PlayerController")
	Game.push_input_block("test")
	assert_false(ctrl.perform(GridMover.Action.TURN_LEFT))
	Game.pop_input_block("test")
	assert_true(ctrl.perform(GridMover.Action.TURN_LEFT))


func test_dungeon_view_follows_player() -> void:
	var view: DungeonView = main.get_node("GameLayout/DungeonView")
	Game.mover.place(Vector2i(1, 5), Dir.S)
	Game.mover.perform(GridMover.Action.TURN_LEFT)
	assert_eq(view.view_facing, Dir.E)
	assert_eq(view.map, Game.map)


func test_light_bonus_and_group() -> void:
	var view := DungeonView.find_in(get_tree())
	assert_not_null(view)
	Game.set_light_bonus(2.0)
	var mat: ShaderMaterial = view._materials.values()[0]
	var expected := view.theme_res.light_full + 2.0
	assert_almost_eq(float(mat.get_shader_parameter("light_full")), expected, 0.01)
	Game.set_light_bonus(0.0)


func test_light_sources_do_not_override() -> void:
	Game.set_light_bonus(1.0, "torch")
	Game.set_light_bonus(2.0, "spell")
	assert_eq(Game.light_bonus, 2.0)
	Game.set_light_bonus(0.0, "spell")
	assert_eq(Game.light_bonus, 1.0)
	Game.set_light_bonus(0.0, "torch")
	assert_eq(Game.light_bonus, 0.0)
