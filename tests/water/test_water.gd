extends GutTest
## Wasser-Grundgerüst (#81, ADR 0003): Zellen, Blockade, Freischaltung, Tags, Validator,
## Automap/Renderer.

const MAP := {
	"id": "water_test",
	"width": 5,
	"height": 3,
	"layout":
	[
		"+-+-+-+-+-+",
		"|. ~ ; . .|",
		"+ + + + + +",
		"|. ~ ~ ~ .|",
		"+ + + + + +",
		"|. . . ~ .|",
		"+-+-+-+-+-+",
	],
	"start": {"x": 0, "y": 0, "facing": "E"},
}

var map: DungeonMap
var mover: GridMover


func before_each() -> void:
	map = MapLoader.from_dict(MAP)
	mover = GridMover.new(map)
	mover.traverse_check = func(_kind: String) -> bool: return false
	mover.place(Vector2i(0, 0), Dir.E)


func after_each() -> void:
	Game.flags.erase("traverse_water")


func test_cells_parse_and_roundtrip() -> void:
	assert_eq(map.get_cell(Vector2i(1, 0)), DungeonMap.Cell.WATER_DEEP)
	assert_eq(map.get_cell(Vector2i(2, 0)), DungeonMap.Cell.WATER_SHALLOW)
	assert_eq(MapLoader.to_dict(map)["layout"][1], "|. ~ ; . .|")


func test_deep_water_not_walkable_shallow_is() -> void:
	assert_false(map.is_walkable(Vector2i(1, 0)))
	assert_true(map.is_deep_water(Vector2i(1, 0)))
	assert_true(map.is_walkable(Vector2i(2, 0)))
	assert_true(map.is_water(Vector2i(2, 0)))
	assert_false(map.is_water(Vector2i(0, 0)))
	assert_false(map.is_solid(Vector2i(1, 0)), "Wasser ist offen (Bäume nur am Ufer)")


func test_mover_blocks_deep_water_with_reason() -> void:
	assert_eq(mover.block_reason(Dir.E), "water")
	watch_signals(mover)
	assert_false(mover.perform(GridMover.Action.FORWARD))
	assert_eq(mover.pos, Vector2i(0, 0))
	assert_signal_emitted_with_parameters(mover, "bumped", [Vector2i(0, 0), Dir.E, "water"])


func test_mover_crosses_with_traverse() -> void:
	mover.traverse_check = func(kind: String) -> bool: return kind == "water"
	assert_eq(mover.block_reason(Dir.E), "")
	assert_true(mover.perform(GridMover.Action.FORWARD))
	assert_eq(mover.pos, Vector2i(1, 0))


func test_shallow_ford_walkable() -> void:
	mover.place(Vector2i(3, 0), Dir.W)
	assert_true(mover.perform(GridMover.Action.FORWARD))
	assert_eq(mover.pos, Vector2i(2, 0))


func test_party_can_traverse_flag_and_skill() -> void:
	assert_false(Party.can_traverse("water"))
	Game.set_flag("traverse_water", true)
	assert_true(Party.can_traverse("water"))
	Game.flags.erase("traverse_water")
	if Party.members.is_empty():
		return
	var c: Character = Party.members[0]
	c.skills["swim"] = 1
	assert_true(Party.can_traverse("water"))
	c.skills.erase("swim")
	assert_false(Party.can_traverse("water"))


func test_bump_text_water() -> void:
	assert_string_contains(UiMessageLog.bump_text(Vector2i.ZERO, Dir.E, "water"), "Wasser")


func test_local_tags() -> void:
	var old_map: DungeonMap = Game.map
	var old_pos: Vector2i = Game.mover.pos
	Game.map = map
	Game.mover.map = map
	Game.mover.place(Vector2i(2, 0), Dir.E)
	var tags := World.local_tags()
	assert_true(tags.has("terrain:shallow"))
	assert_true(tags.has("terrain:water"))
	Game.mover.place(Vector2i(0, 2), Dir.E)
	assert_eq(World.local_tags(), PackedStringArray(["terrain:water"]), "Ufer, kein Flachwasser")
	Game.map = old_map
	Game.mover.map = old_map
	Game.mover.place(old_pos, Dir.N)


func test_validator_island_chest() -> void:
	var d := MAP.duplicate(true)
	d["layout"][3] = "|. ~ . ~ .|"
	d["layout"][1] = "|. ~ ~ ~ .|"
	d["layout"][5] = "|. ~ ~ ~ .|"
	d["entities"] = [{"id": "c1", "type": "chest", "x": 2, "y": 1, "props": {}}]
	var m := MapLoader.from_dict(d)
	var r := MapValidator.check(m)
	assert_eq(r["warnings"].size(), 1, "Insel-Truhe ohne Markierung -> Warnung")
	d["entities"][0]["props"] = {"requires_traverse": "water"}
	r = MapValidator.check(MapLoader.from_dict(d))
	assert_eq(r["warnings"].size(), 0, "markiert und per Boot erreichbar")


func test_forest_demo_has_water_and_ford() -> void:
	var m := MapLoader.load_map("forest_1")
	var deep := 0
	var shallow := 0
	for y in m.height:
		for x in m.width:
			var c := m.get_cell(Vector2i(x, y))
			deep += int(c == DungeonMap.Cell.WATER_DEEP)
			shallow += int(c == DungeonMap.Cell.WATER_SHALLOW)
	assert_gt(deep, 5)
	assert_gt(shallow, 0)


func test_renderer_builds_water_materials() -> void:
	var view := DungeonView.new()
	view.follow_game = false
	view.size = Vector2(320, 200)
	add_child_autofree(view)
	await wait_process_frames(1)
	var m := MapLoader.from_dict(MAP)
	m.biome = "forest"
	view.set_map(m)
	view.set_view(Vector2i(0, 0), Dir.E)
	var shaders := []
	for mi in view.find_child("Geometry", true, false).get_children():
		if mi is MeshInstance3D and not mi.is_queued_for_deletion():
			var mat := (mi as MeshInstance3D).material_override as ShaderMaterial
			if mat and mat.shader.resource_path.ends_with("water.gdshader"):
				shaders.append(mat)
	assert_eq(shaders.size(), 2, "tief + flach")
	for mat: ShaderMaterial in shaders:
		assert_not_null(mat.get_shader_parameter("water_tex"))


func test_boat_item_unlocks_water() -> void:
	assert_true(ItemDB.get_item("boat").get("traverse", []).has("water"))
	assert_false(Party.can_traverse("water"))
	Party.inventory.add_item("boat", 1)
	assert_true(Party.can_traverse("water"))
	Party.inventory.remove_item("boat", 1)
	assert_false(Party.can_traverse("water"))


func test_audio_water_level_by_distance() -> void:
	assert_eq(Audio.water_level_at(map, Vector2i(0, 0)), 1.0, "angrenzend")
	var big := (
		MapLoader
		. from_dict(
			{
				"id": "w2",
				"width": 6,
				"height": 1,
				"layout": ["+-+-+-+-+-+-+", "|~ . . . . .|", "+-+-+-+-+-+-+"],
				"start": {"x": 5, "y": 0, "facing": "W"},
			}
		)
	)
	assert_eq(Audio.water_level_at(big, Vector2i(2, 0)), 0.6)
	assert_eq(Audio.water_level_at(big, Vector2i(3, 0)), 0.3)
	assert_eq(Audio.water_level_at(big, Vector2i(5, 0)), 0.0)


func test_forest_shore_and_water_clutter() -> void:
	var view := DungeonView.new()
	view.follow_game = false
	view.size = Vector2(320, 200)
	add_child_autofree(view)
	await wait_process_frames(1)
	var m := MapLoader.load_map("forest_1")
	view.set_map(m)
	view.set_view(Vector2i(20, 15), Dir.S)
	var t := BiomeTheme.load_biome("forest")
	var shore_mesh := false
	for mi in view.find_child("Geometry", true, false).get_children():
		if mi is MeshInstance3D and not mi.is_queued_for_deletion():
			var mat := (mi as MeshInstance3D).material_override as ShaderMaterial
			if mat and mat.get_shader_parameter("albedo_tex") == t.shore_edge:
				shore_mesh = true
	assert_true(shore_mesh, "Uferstreifen gebaut")
	var reeds := 0
	for c in view.find_child("OpenSprites", true, false).get_children():
		if c.name.begins_with("WaterClutter_"):
			reeds += 1
			var p := Vector2i(floori(c.position.x), floori(c.position.z))
			assert_true(m.is_water(p), "Wasser-Clutter steht im Wasser: %s" % p)
	assert_gt(reeds, 3)
