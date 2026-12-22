extends GutTest
## Fernsicht im Wald (FarView): Nebel nur bei passendem Wetter, Baum-Umrisse jenseits der
## Sichtweite, die mit jedem Schritt wachsen, sonst nichts in der Ferne.

const POS := Vector2i(9, 11)

var view: DungeonView


func before_each() -> void:
	Game.reset()
	World.reset(5)
	Game.load_map("forest_1", POS, Dir.E)
	World.set_time_of_day(12.0)
	World.set_weather("clear", 10000)
	view = DungeonView.new()
	view.follow_game = false
	view.size = Vector2(400, 250)
	add_child_autofree(view)
	view.set_map(Game.map)
	view.set_biome(BiomeTheme.load_biome("forest"))
	view.set_view(POS, Dir.E)


func after_each() -> void:
	Game.reset()


func _trees() -> Array[Node]:
	var root := view.find_child("FarTrees", true, false)
	return root.get_children() if root else ([] as Array[Node])


func _mist(weather: String) -> float:
	World.set_weather(weather, 10000)
	view.apply_atmosphere()
	return view._far.mist_amount()


func test_mist_follows_weather() -> void:
	assert_eq(_mist("clear"), 0.0, "Sonne: klare Sicht")
	assert_eq(_mist("wind"), 0.0)
	assert_eq(_mist("fog"), 1.0, "Nebelwetter")
	assert_between(_mist("rain"), 0.1, 0.6)
	var mat := view._backdrop.material_override as ShaderMaterial
	assert_almost_eq(float(mat.get_shader_parameter("mist_amount")), _mist("rain"), 0.001)


func test_trees_beyond_sight_grow_with_each_step() -> void:
	assert_gt(_trees().size(), 0, "Umrisse voraus")
	var far := view._far
	var eye := Vector2(POS) + Vector2(0.5, 0.5) - Vector2(DungeonView.EYE_BACK, 0)
	for node: Node3D in _trees():
		var depth := node.position.x - eye.x
		assert_between(depth, view.theme_res.light_radius, view._camera.far, "vor dem Panorama")
	var before := _height_of(Vector2i(17, 10), POS)
	var after := _height_of(Vector2i(17, 10), POS + Vector2i(2, 0))
	assert_gt(before, 0.0)
	assert_gt(after, before, "zwei Schritte näher = größer")
	assert_not_null(far)


## Größe des Umrisses von Baum `cell`, gesehen von `pos` nach Osten (0 = nicht zu sehen).
func _height_of(cell: Vector2i, pos: Vector2i) -> float:
	view._far._cells = [cell]
	view._far.update(pos, Dir.E)
	var nodes := _trees()
	return 0.0 if nodes.is_empty() else ((nodes[0] as MeshInstance3D).mesh as QuadMesh).size.y


func test_no_silhouettes_without_torch() -> void:
	view.follow_game = true
	Game.set_sight_limit(2.0)
	view.set_view(POS, Dir.E)
	assert_eq(_trees().size(), 0, "im Dunkeln nichts zu erkennen")


func test_cellar_has_no_far_view() -> void:
	view.set_biome(BiomeTheme.load_biome("cellar"))
	assert_false(view._backdrop.visible)
	assert_eq(view._far.mist_amount(), 0.0)
