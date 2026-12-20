extends GutTest
## Issue #71: Jede sichtbare, blockierende oder benutzbare Entity muss im Renderer
## tatsächlich gezeichnet werden (Textur lädt, Node an der richtigen Stelle,
## von einem Nachbarfeld aus im Sichtkegel der Kamera).

const VISIBLE_TYPES := ["chest", "npc", "item", "deco", "sign", "lever", "switch", "plate"]

var view: DungeonView


func before_each() -> void:
	view = DungeonView.new()
	view.follow_game = false
	view.size = Vector2(320, 200)
	add_child_autofree(view)
	await wait_process_frames(1)


func _map_ids() -> Array[String]:
	var ids: Array[String] = []
	for f in DirAccess.get_files_at(MapLoader.MAP_DIR):
		if f.ends_with(".json"):
			ids.append(f.get_basename())
	return ids


func _needs_visual(e: Dictionary) -> bool:
	var p: Dictionary = e.get("props", {})
	if p.get("hidden", false) or p.has("actor_sprite"):
		return false
	return VISIBLE_TYPES.has(str(e.get("type", ""))) or p.get("blocks", false)


func test_every_visible_entity_has_loadable_sprite() -> void:
	var problems: PackedStringArray = []
	for mid in _map_ids():
		var m := MapLoader.load_map(mid)
		for e in m.entities:
			if not _needs_visual(e):
				continue
			var vis := DungeonView.visual_for(e)
			if vis["kind"] == "":
				problems.append("%s/%s: keine Optik" % [mid, e.get("id")])
			elif not ResourceLoader.exists(vis["path"]) or load(vis["path"]) == null:
				problems.append("%s/%s: Textur lädt nicht: %s" % [mid, e.get("id"), vis["path"]])
			var so: String = str(e.get("props", {}).get("sprite_open", ""))
			if not so.is_empty() and not ResourceLoader.exists(so):
				problems.append("%s/%s: sprite_open fehlt: %s" % [mid, e.get("id"), so])
	assert_eq(problems.size(), 0, "\n".join(problems))


func test_renderer_draws_every_visible_entity() -> void:
	var problems: PackedStringArray = []
	for mid in _map_ids():
		var m := MapLoader.load_map(mid)
		view.set_map(m)
		assert_eq(view.missing_sprites.size(), 0, "%s: %s" % [mid, view.missing_sprites])
		for e in m.entities:
			if not _needs_visual(e):
				continue
			var eid := str(e.get("id"))
			if not view.entity_nodes.has(eid):
				problems.append("%s/%s: kein Node im Renderer" % [mid, eid])
				continue
			var node: Node3D = view.entity_nodes[eid]
			var c := Vector3(int(e.x) + 0.5, 0, int(e.y) + 0.5)
			var pos := node.global_position if node is MeshInstance3D else Vector3.ZERO
			var aabb: AABB = (node as MeshInstance3D).get_aabb()
			var center := node.global_transform * aabb.get_center()
			if Vector2(center.x, center.z).distance_to(Vector2(c.x, c.z)) > 0.75:
				problems.append("%s/%s: Node liegt nicht auf seiner Zelle (%s)" % [mid, eid, pos])
	assert_eq(problems.size(), 0, "\n".join(problems))


func test_chests_visible_from_adjacent_cell() -> void:
	var cam: Camera3D = view._camera
	var checked := 0
	for mid in _map_ids():
		var m := MapLoader.load_map(mid)
		view.set_map(m)
		for e in m.get_entities_of_type("chest"):
			var cell := Vector2i(int(e.x), int(e.y))
			for d in 4:
				var p: Vector2i = cell - Dir.vec(d)
				if not m.is_walkable(p) or m.get_edge(p, d) != DungeonMap.Edge.OPEN:
					continue
				view.set_view(p, d)
				var node: Node3D = view.entity_nodes[str(e.id)]
				assert_true(
					cam.is_position_in_frustum(node.global_position),
					"%s/%s nicht im Sichtkegel von %s" % [mid, e.id, p]
				)
				checked += 1
				break
	assert_gt(checked, 0)


func test_legend_chest_without_sprite_gets_default() -> void:
	var vis := DungeonView.visual_for({"type": "chest", "props": {"blocks": true}})
	assert_eq(vis["kind"], "billboard")
	assert_true(ResourceLoader.exists(vis["path"]))
	var opened := DungeonView.visual_for({"type": "chest", "props": {"opened": true}})
	assert_string_contains(opened["path"], "chest_open")


func test_blocking_entity_never_invisible() -> void:
	var vis := DungeonView.visual_for({"type": "unknown_thing", "props": {"blocks": true}})
	assert_ne(vis["kind"], "")
