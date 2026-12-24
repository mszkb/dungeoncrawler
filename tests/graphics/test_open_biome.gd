extends GutTest
## Offene Optik (Wald im Wizardry-7-Stil): Bäume als Billboards statt Wandwürfel,
## Bodenvarianten, Panorama. Strikt additiv: Biome ohne die Felder bleiben unverändert.

var view: DungeonView


func before_each() -> void:
	view = DungeonView.new()
	view.follow_game = false
	view.size = Vector2(400, 250)
	add_child_autofree(view)
	await wait_process_frames(1)


func _show(biome: String) -> DungeonMap:
	var m := MapLoader.load_map("test_16")
	m.biome = biome
	view.set_map(m)
	view.set_view(Vector2i(1, 1), Dir.E)
	return m


func _open_sprites() -> Node:
	return view.find_child("OpenSprites", true, false)


func _backdrop() -> MeshInstance3D:
	return view.find_child("Backdrop", true, false) as MeshInstance3D


func _wall_faces() -> int:
	# Anzahl Dreiecke aller Geometrie-Meshes (Wände + Böden)
	var n := 0
	for mi in view.find_child("Geometry", true, false).get_children():
		if mi is MeshInstance3D and not mi.is_queued_for_deletion():
			n += (mi as MeshInstance3D).mesh.get_faces().size()
	return n


func test_forest_uses_open_look_cellar_not() -> void:
	assert_true(BiomeTheme.load_biome("forest").uses_wall_sprites())
	for b in ["cellar", "vault"]:
		var t := BiomeTheme.load_biome(b)
		assert_false(t.uses_wall_sprites(), b)
		assert_null(t.backdrop, b)
		assert_eq(t.floor_for(Vector2i(1, 1)), t.floor_tex, "%s: eigener Boden als Basis" % b)


func test_cellar_has_no_open_sprites_or_backdrop() -> void:
	_show("cellar")
	await wait_process_frames(1)
	for node in _open_sprites().get_children():  # nur Säulen (InteriorSupports), keine Bäume
		assert_string_starts_with(node.name, "Pillar_")
	assert_false(_backdrop().visible)


func test_forest_places_trees_on_solid_edge_cells() -> void:
	var m := _show("forest")
	await wait_process_frames(1)
	var cells := view.open_edge_cells()
	assert_gt(cells.size(), 0)
	for c in cells:
		assert_true(m.is_solid(c), "Bäume nur auf massiven Zellen: %s" % c)
	var trees := 0
	for n in _open_sprites().get_children():
		if str(n.name).begins_with("Tree_"):
			trees += 1
	assert_between(trees, cells.size(), cells.size() * 2, "1–2 Bäume pro Randzelle")
	assert_true(_backdrop().visible, "Panorama im Wald")


func test_forest_has_fewer_wall_faces_than_cubes() -> void:
	_show("cellar")
	await wait_process_frames(1)
	var cubes := _wall_faces()
	_show("forest")
	await wait_process_frames(1)
	# Keine Wandflächen zu massiven Zellen mehr, dafür Boden unter den Bäumen
	assert_ne(_wall_faces(), cubes)


func test_open_layout_is_deterministic() -> void:
	_show("forest")
	await wait_process_frames(1)
	var first: Array = []
	for n: Node3D in _open_sprites().get_children():
		first.append([str(n.name), n.position])
	view.rebuild()
	await wait_process_frames(1)
	var second: Array = []
	for n: Node3D in _open_sprites().get_children():
		if not n.is_queued_for_deletion():
			second.append([str(n.name), n.position])
	assert_eq(second, first, "gleiche Bäume an gleicher Stelle nach rebuild")


func test_trees_face_camera_and_stand_on_ground() -> void:
	_show("forest")
	await wait_process_frames(1)
	view.set_view(Vector2i(1, 1), Dir.S)
	for n: Node3D in _open_sprites().get_children():
		assert_almost_eq(n.rotation.y, -Dir.S * PI / 2.0, 0.001)
		assert_eq(n.position.y, 0.0, "Anker unten")
		var q := (n as MeshInstance3D).mesh as QuadMesh
		assert_almost_eq(q.center_offset.y, q.size.y * 0.5, 0.001)


func test_backdrop_offset_follows_facing() -> void:
	_show("forest")
	var mat := _backdrop().material_override as ShaderMaterial
	for f in 4:
		view.set_view(Vector2i(1, 1), f)
		assert_eq(mat.get_shader_parameter("offset"), float(f))


func test_floor_variants_replace_floor_tex() -> void:
	var t := BiomeTheme.load_biome("forest")
	for x in 8:
		assert_true(t.floor_variants.has(t.floor_for(Vector2i(x, 3))))
	var c := BiomeTheme.load_biome("cellar")
	assert_eq(c.floor_for(Vector2i(2, 2)), c.floor_tex)


func test_forest_floor_blends_without_grid() -> void:
	var t := BiomeTheme.load_biome("forest")
	assert_true(t.uses_floor_blend(), "Wald: Basis + weiche Flecken")
	# Alle normalen Felder nutzen dieselbe Basis -> ein Material, kein Wechsel pro Zelle
	for x in 6:
		assert_eq(t.floor_for(Vector2i(x, x * 2)), t.floor_variants[0])
	_show("forest")
	await wait_process_frames(1)
	var blend := 0
	for mi in view.find_child("Geometry", true, false).get_children():
		var mat := (mi as MeshInstance3D).material_override as ShaderMaterial
		if mat and mat.shader.resource_path.ends_with("open_floor.gdshader"):
			blend += 1
			assert_lt(mat.get_shader_parameter("coverage").z, 0.15, "Herbstlaub sparsam")
	assert_eq(blend, 1, "genau ein überblendetes Bodenmaterial")


func test_forest_deco_on_open_cells() -> void:
	var m := _show("forest")
	await wait_process_frames(1)
	var deco := 0
	for n: Node3D in _open_sprites().get_children():
		if str(n.name).begins_with("Deco_"):
			deco += 1
			var c := Vector2i(floori(n.position.x), floori(n.position.z))
			assert_false(m.is_solid(c), "Deko steht auf offenem Feld")
	assert_gt(deco, 0)


func _clutter_nodes() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for n: Node3D in _open_sprites().get_children():
		if str(n.name).begins_with("Clutter_"):
			out.append(n)
	return out


func test_forest_clutter_on_free_open_cells() -> void:
	var m := _show("forest")
	await wait_process_frames(1)
	var occupied := {}
	for e in m.entities:
		occupied[Vector2i(int(e.get("x", -1)), int(e.get("y", -1)))] = true
	var nodes := _clutter_nodes()
	assert_gt(nodes.size(), 0)
	var t := BiomeTheme.load_biome("forest")
	for n in nodes:
		var c := Vector2i(floori(n.position.x), floori(n.position.z))
		assert_false(m.is_solid(c), "Clutter nur auf offenen Feldern")
		assert_false(occupied.has(c), "Felder mit Objekten bleiben frei: %s" % c)
		var q := (n as MeshInstance3D).mesh as QuadMesh
		assert_almost_eq(q.size.x, t.clutter_size, 0.001)


func test_clutter_hidden_in_party_cell() -> void:
	_show("forest")
	await wait_process_frames(1)
	var cell := Vector2i(-1, -1)
	for n in _clutter_nodes():
		cell = Vector2i(floori(n.position.x), floori(n.position.z))
		break
	view.set_view(cell, Dir.N)
	for n in _clutter_nodes():
		var c := Vector2i(floori(n.position.x), floori(n.position.z))
		assert_eq(n.visible, c != cell, "nur in der Party-Zelle unsichtbar")


func test_cellar_has_no_clutter() -> void:
	_show("cellar")
	await wait_process_frames(1)
	assert_eq(_clutter_nodes().size(), 0)


func test_day_night_only_in_forest() -> void:
	assert_true(BiomeTheme.load_biome("forest").day_night)
	assert_false(BiomeTheme.load_biome("cellar").day_night)
	assert_false(BiomeTheme.load_biome("vault").day_night)


func test_night_darkens_forest_not_cellar() -> void:
	_show("forest")
	await wait_process_frames(1)
	World.set_time_of_day(12.0)
	view.apply_atmosphere()
	var mat := (
		view.find_child("Geometry", true, false).get_child(0).material_override as ShaderMaterial
	)
	var day_tint: Color = mat.get_shader_parameter("tint")
	World.set_time_of_day(1.0)
	view.apply_atmosphere()
	var night_tint: Color = mat.get_shader_parameter("tint")
	assert_lt(night_tint.get_luminance(), day_tint.get_luminance(), "Nacht dunkler")
	var bd := _backdrop().material_override as ShaderMaterial
	assert_gt(float(bd.get_shader_parameter("stars")), 0.5)
	_show("cellar")
	await wait_process_frames(1)
	var cmat := (
		view.find_child("Geometry", true, false).get_child(0).material_override as ShaderMaterial
	)
	var before: Color = cmat.get_shader_parameter("tint")
	World.set_time_of_day(12.0)
	view.apply_atmosphere()
	assert_eq(cmat.get_shader_parameter("tint"), before, "Keller ohne Tageszeit")
	World.reset()


func test_forest_thicket_closes_gaps_behind_trees() -> void:
	_show("forest")
	await wait_process_frames(1)
	for c in view.open_edge_cells():
		var node := _open_sprites().get_node_or_null("Thicket_%d_%d" % [c.x, c.y]) as MeshInstance3D
		assert_not_null(node, "Unterholz in jeder Baum-Zelle: %s" % c)
		if node == null:
			continue
		assert_lt((node.mesh as QuadMesh).center_offset.z, 0.0, "hinter den Stämmen")
		# Blick nach Osten von x=1: Unterholz neben und hinter der Gruppe ausgeblendet
		assert_eq(node.visible, c.x > 1, str(c))


## #87: Der Geheimgang neben dem Startweg war eine flache grüne Kachel.
func test_forest_secret_edge_is_thicket_beyond_the_edge() -> void:
	var m := MapLoader.load_map("forest_1")
	view.set_map(m)
	assert_eq(m.get_edge(Vector2i(3, 15), Dir.E), DungeonMap.Edge.SECRET)
	view.set_view(Vector2i(3, 15), Dir.E)
	var hedge := _open_sprites().get_node_or_null("Hedge_3_15_E") as Node3D
	assert_not_null(hedge)
	assert_gt(hedge.position.x, 4.0, "steht hinter der Kante")
	view.set_view(Vector2i(4, 15), Dir.W)
	assert_lt(hedge.position.x, 4.0, "von der anderen Seite ebenso")
	var geo := view.find_child("Geometry", true, false)
	for mi: MeshInstance3D in geo.get_children():
		var tex: Variant = (mi.material_override as ShaderMaterial).get_shader_parameter(
			"albedo_tex"
		)
		if tex is Texture2D and not mi.is_queued_for_deletion():
			assert_false((tex as Texture2D).resource_path.contains("forest/wall"), "keine Kachel")
	m.set_edge(Vector2i(3, 15), Dir.E, DungeonMap.Edge.DOOR_OPEN)
	view.rebuild()
	assert_null(_open_sprites().get_node_or_null("Hedge_3_15_E"), "entdeckt: Dickicht weg")


func test_thicket_stays_darker_after_time_change() -> void:
	_show("forest")
	view.apply_atmosphere()
	var tree := _open_sprites().get_node("Thicket_0_0") as MeshInstance3D
	var c: Color = (tree.material_override as ShaderMaterial).get_shader_parameter("tint")
	assert_almost_eq(c.r, view._tint().r * view.theme_res.thicket_tint.r, 0.001)


## #87: Panorama reicht bis zum Ende des Bodens, ferne Bäume behalten Zeichnung.
func test_forest_has_no_flat_band_at_the_horizon() -> void:
	_show("forest")
	var t := view.theme_res
	var px_per_cell := view.size.y * 0.5 / tan(deg_to_rad(view.fov) * 0.5)
	var floor_end := DungeonView.EYE_HEIGHT / (t.light_radius + 0.6) * px_per_cell
	assert_gt(float(t.backdrop_offset), floor_end - 1.0, "keine Lücke unter der Baumlinie")
	assert_gt(t.ambient, 0.2)


## #87: Hinter den Bäumen darf nirgends leere Fläche durchscheinen.
func test_forest_ground_and_bushes_reach_beyond_the_trees() -> void:
	var m := _show("forest")
	var ground := OpenThicket.ground_cells(m, 6)
	for c in view.open_edge_cells():
		assert_true(ground.has(c), str(c))
		for i in 2:
			var bush := _open_sprites().get_node_or_null("Base_%d_%d_%d" % [c.x, c.y, i])
			assert_not_null(bush, "Gebüsch am Boden: %s" % c)
	assert_true(ground.has(Vector2i(-6, -6)), "Boden auch außerhalb der Karte")
	assert_true(ground.has(Vector2i(m.width + 5, m.height + 5)))
	for c in OpenThicket.second_row(m, view.open_edge_cells()):
		assert_not_null(_open_sprites().get_node_or_null("Thicket_%d_%d" % [c.x, c.y]), str(c))
	# weit genug: Boden reicht über die Sichtgrenze der Kamera hinaus
	assert_gt(6.0, view._camera.far - DungeonView.EYE_BACK)


## #87: Neben der Gruppe steht Dickicht genau dort, wo ihr Feld seitlich zu ist.
func test_side_thicket_only_where_side_is_closed() -> void:
	var m := MapLoader.load_map("forest_1")
	view.set_map(m)
	var closed := 0
	var open := 0
	for y in m.height:
		for x in m.width:
			var p := Vector2i(x, y)
			if m.is_solid(p):
				continue
			for d in 4:
				view.set_view(p, d)
				for side: Array in [["L", -1], ["R", 1]]:
					var dir := posmod(d + int(side[1]), 4)
					var shut := m.get_face(p, dir) == DungeonMap.Edge.WALL
					closed += 1 if shut else 0
					open += 0 if shut else 1
					for i in OpenThicket.SIDE_LAYERS.size():
						var node := _open_sprites().get_node("Side_%s_%d" % [side[0], i]) as Node3D
						if node.visible != shut:
							fail_test("%s Blick %s Seite %s" % [p, Dir.NAMES[d], side[0]])
							return
	assert_gt(closed, 100)
	assert_gt(open, 100)


## Der unentdeckte Geheimgang neben der Gruppe: seitliches Dickicht statt riesigem Klotz.
func test_hedge_beside_party_is_replaced_by_side_thicket() -> void:
	view.set_map(MapLoader.load_map("forest_1"))
	view.set_view(Vector2i(1, 9), Dir.N)
	assert_false((_open_sprites().get_node("Hedge_1_9_E") as Node3D).visible)
	assert_true((_open_sprites().get_node("Side_R_0") as Node3D).visible)
	# Aufgedeckt: sofort offen, auch ohne Schritt; die andere Seite bleibt zu
	view.map.set_edge(Vector2i(1, 9), Dir.E, DungeonMap.Edge.OPEN)
	view.rebuild()
	assert_false((_open_sprites().get_node("Side_R_0") as Node3D).visible)
	assert_true((_open_sprites().get_node("Side_L_0") as Node3D).visible)
	view.map.set_edge(Vector2i(1, 9), Dir.E, DungeonMap.Edge.SECRET)
	view.rebuild()
	view.set_view(Vector2i(1, 9), Dir.E)
	assert_true((_open_sprites().get_node("Hedge_1_9_E") as Node3D).visible)
