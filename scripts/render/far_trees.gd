class_name FarTrees
extends RefCounted
## Baum-Umrisse jenseits der Sichtweite (Test): dieselben Bäume, die beim Näherkommen
## erscheinen, als dunkle Silhouette im Nebel. Jeder Schritt lässt sie wachsen (kein Tween).
## Sie stehen perspektivisch richtig verkleinert knapp vor dem Panorama, damit die ferne
## Clip-Ebene und damit die Sichtweite aller anderen Dinge gleich bleibt.

const SHADER: Shader = preload("res://assets/shaders/far_tree.gdshader")

var _root: Node3D
var _view: DungeonView
var _materials: Dictionary = {}
var _cells: Array[Vector2i] = []


func build(view: DungeonView, parent: Node3D) -> void:
	_view = view
	_root = Node3D.new()
	_root.name = "FarTrees"
	parent.add_child(_root)
	var edge := view.open_edge_cells()
	_cells = edge + OpenThicket.second_row(view.map, edge)
	update(view.view_pos, view.view_facing)


func update(pos: Vector2i, facing: int) -> void:
	if not is_instance_valid(_root):
		return
	_root.rotation = Vector3.ZERO  # DungeonView dreht alle Kinder von _open mit
	for c in _root.get_children():
		c.free()
	var t := _view.theme_res
	var fwd := Vector2(Dir.vec(facing))
	var right := Vector2(-fwd.y, fwd.x)
	var eye := Vector2(pos) + Vector2(0.5, 0.5) - fwd * DungeonView.EYE_BACK
	for cell in _cells:
		var h := BiomeTheme.cell_hash(cell, 11)
		var j := t.wall_sprite_jitter * 2.0
		var at := Vector2(cell) + Vector2(0.5, 0.5)
		at += Vector2(float(h % 1000) / 999.0 - 0.5, float((h / 1000) % 1000) / 999.0 - 0.5) * j
		var depth := (at - eye).dot(fwd)
		var side := (at - eye).dot(right)
		var reach := t.light_radius + t.far_trees
		if depth <= t.light_radius + 0.3 or depth > reach or absf(side) > depth * 1.1 + 1.0:
			continue
		var far := (depth - t.light_radius) / t.far_trees
		var plane := t.light_radius + 0.32 + far * 0.2
		var s := plane / depth
		var tex: Texture2D = t.wall_sprites[h % t.wall_sprites.size()]
		var node := _view._make_open_billboard(tex, t.wall_sprite_width * s)
		node.material_override = _material(tex)
		node.set_instance_shader_parameter("far", far)
		var flat := eye + (fwd * depth + right * side) * s
		# Fußpunkt auf der Blickgeraden zum Boden: Augenhöhe bleibt, Boden rückt nach oben
		var y := DungeonView.EYE_HEIGHT * (1.0 - s)
		node.position = Vector3(flat.x, y, flat.y) * DungeonView.CELL
		node.rotation.y = -facing * PI / 2.0
		_root.add_child(node)


func _material(tex: Texture2D) -> ShaderMaterial:
	if not _materials.has(tex):
		var mat := ShaderMaterial.new()
		mat.shader = SHADER
		mat.set_shader_parameter("albedo_tex", tex)
		_materials[tex] = mat
	var m: ShaderMaterial = _materials[tex]
	var c := _view.far_colors()
	m.set_shader_parameter("silhouette", c[0])
	m.set_shader_parameter("mist", c[1])
	return m
