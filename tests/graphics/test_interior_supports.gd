extends GutTest
## Bögen und Säulen in Keller und Gewölbe (InteriorSupports): Lage auf der Karte, nur dort,
## wo nichts versperrt ist, und Texturen im richtigen Format.


## Raum 4×4 links (x 1–4, y 1–4), Gang nach rechts auf y = 2 (x 5–9).
func _map() -> DungeonMap:
	var m := DungeonMap.new(12, 6)
	for y in m.height:
		for x in m.width:
			var open := (x in range(1, 5) and y in range(1, 5)) or (y == 2 and x in range(5, 10))
			m.set_cell(Vector2i(x, y), DungeonMap.Cell.FLOOR if open else DungeonMap.Cell.SOLID)
	return m


func test_arch_at_room_mouth_and_in_corridor() -> void:
	var edges := InteriorSupports.arch_edges(_map(), 3)
	assert_has(edges, [Vector2i(4, 2), Dir.E], "Übergang Raum zu Gang")
	assert_has(edges, [Vector2i(6, 2), Dir.E], "Bogen im Gang")
	assert_eq(edges.size(), 2)


func test_no_arch_on_closed_edges() -> void:
	var m := _map()
	m.set_edge(Vector2i(4, 2), Dir.E, DungeonMap.Edge.DOOR)
	m.set_edge(Vector2i(6, 2), Dir.E, DungeonMap.Edge.SECRET)
	assert_eq(InteriorSupports.arch_edges(m, 3).size(), 0)


func test_pillars_only_where_four_cells_meet() -> void:
	var m := _map()
	var corners := InteriorSupports.pillar_corners(m, 2)
	assert_eq(corners, [Vector2i(2, 2), Vector2i(4, 2), Vector2i(2, 4), Vector2i(4, 4)])
	m.set_edge(Vector2i(1, 1), Dir.E, DungeonMap.Edge.WALL)
	assert_does_not_have(InteriorSupports.pillar_corners(m, 2), Vector2i(2, 2))


func test_interiors_have_arch_and_pillar() -> void:
	for id: String in ["cellar", "vault"]:
		var t := BiomeTheme.load_biome(id)
		assert_not_null(t.arch, id)
		assert_not_null(t.pillar, id)
		assert_eq(t.arch.get_size(), Vector2(128, 128), id)
		assert_eq(t.pillar.get_height(), 128, id)
		var img := t.arch.get_image()
		img.decompress()
		assert_eq(img.get_pixel(64, 100).a, 0.0, "%s: Durchgang offen" % id)
		for y: int in [0, 64, 127]:  # schließt links, rechts und oben an die Wände an
			assert_eq(img.get_pixel(0, y).a, 1.0, "%s links %d" % [id, y])
			assert_eq(img.get_pixel(127, y).a, 1.0, "%s rechts %d" % [id, y])
	assert_null(BiomeTheme.load_biome("forest").arch)
