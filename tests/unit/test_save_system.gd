extends GutTest


class FakeProvider:
	extends RefCounted
	var value := 0

	func save_data() -> Dictionary:
		return {"value": value}

	func load_data(data: Dictionary) -> void:
		value = int(data.get("value", 0))


var _old_dir: String


func before_each() -> void:
	_old_dir = SaveSystem.save_dir
	SaveSystem.save_dir = "user://test_saves/"


func after_each() -> void:
	SaveSystem.delete_save(7)
	SaveSystem.unregister_provider("fake")
	SaveSystem.save_dir = _old_dir


func test_roundtrip_with_provider() -> void:
	var p := FakeProvider.new()
	p.value = 42
	SaveSystem.register_provider("fake", p)
	assert_eq(SaveSystem.save_game(7), OK)
	assert_true(SaveSystem.has_save(7))
	p.value = 0
	assert_eq(SaveSystem.load_game(7), OK)
	assert_eq(p.value, 42)


func test_timestamp_written() -> void:
	SaveSystem.save_game(7)
	var ts := SaveSystem.get_save_timestamp(7)
	assert_almost_eq(ts, int(Time.get_unix_time_from_system()), 5)
	assert_lt(SaveSystem.seconds_since_save(7), 5)


func test_missing_slot() -> void:
	assert_eq(SaveSystem.load_game(99), ERR_FILE_NOT_FOUND)
	assert_eq(SaveSystem.get_save_timestamp(99), 0)


func test_game_state_roundtrip() -> void:
	Game.reset()
	Game.load_map("test_16")
	Game.mover.place(Vector2i(2, 1), Dir.S)
	Game.set_edge(Vector2i(3, 1), Dir.E, DungeonMap.Edge.DOOR_OPEN)
	Game.set_flag("test_flag", 3)
	SaveSystem.save_game(7)
	Game.set_edge(Vector2i(3, 1), Dir.E, DungeonMap.Edge.DOOR)
	Game.mover.place(Vector2i(1, 1), Dir.N)
	Game.flags.clear()
	SaveSystem.load_game(7)
	assert_eq(Game.mover.pos, Vector2i(2, 1))
	assert_eq(Game.mover.facing, Dir.S)
	assert_eq(Game.map.get_edge(Vector2i(3, 1), Dir.E), DungeonMap.Edge.DOOR_OPEN)
	assert_eq(int(Game.get_flag("test_flag")), 3)
	Game.reset()


func test_freed_provider_is_skipped() -> void:
	var n := Node.new()
	n.free()
	SaveSystem._providers["freed"] = n
	assert_eq(SaveSystem.save_game(7), OK)
	assert_false(SaveSystem._providers.has("freed"))
