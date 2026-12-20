extends GutTest


func test_turning_wraps() -> void:
	assert_eq(Dir.turn_left(Dir.N), Dir.W)
	assert_eq(Dir.turn_right(Dir.W), Dir.N)
	assert_eq(Dir.opposite(Dir.E), Dir.W)


func test_vectors_y_points_south() -> void:
	assert_eq(Dir.vec(Dir.N), Vector2i(0, -1))
	assert_eq(Dir.vec(Dir.E), Vector2i(1, 0))


func test_parse() -> void:
	assert_eq(Dir.parse("O"), Dir.E)
	assert_eq(Dir.parse("west"), Dir.W)
	assert_eq(Dir.parse(2), Dir.S)
	assert_eq(Dir.parse("??", Dir.S), Dir.S)


func test_relative_to_world() -> void:
	# Blick nach Osten: "vorne" = +x, "rechts" = +y (Süden)
	assert_eq(Dir.relative_to_world(Dir.E, 0, 1), Vector2i(1, 0))
	assert_eq(Dir.relative_to_world(Dir.E, 1, 0), Vector2i(0, 1))
