class_name FarView
extends RefCounted
## Fernsicht offener Biome, für DungeonView:
## - Panorama (Himmel, Wolken, ferner Wald) auf einem Quad vor der fernen Clip-Ebene.
##   Es dreht nur mit und zeigt deshalb kein Motiv, das man erreichen könnte.
## - Baum-Umrisse jenseits der Sichtweite: dieselben Bäume, die beim Näherkommen erscheinen,
##   als dunkle Silhouette. Jeder Schritt lässt sie wachsen (kein Tween). Alles andere
##   (Gegner, Truhen, Boden) endet weiterhin an der Sichtweite.
## - Bodennebel: Stärke aus dem Wetter (`mist` in data/world/weather.json), bei klarem Himmel
##   keiner.

const BACKDROP_SHADER: Shader = preload("res://assets/shaders/backdrop_panorama.gdshader")
const TREE_SHADER: Shader = preload("res://assets/shaders/far_tree.gdshader")
## Kühles Blau, zu dem Umrisse in der Ferne abdunkeln
const SHADE := Color(0.05, 0.09, 0.15)

var _view: DungeonView
var _root: Node3D  # Baum-Umrisse
var _materials: Dictionary = {}  # Texture2D -> ShaderMaterial
var _cells: Array[Vector2i] = []


func setup(view: DungeonView) -> void:
	_view = view
	_clear_trees()
	_cells = []
	var t := view.theme_res
	if t == null or t.backdrop == null:
		view._backdrop.visible = false
		return
	var mat := ShaderMaterial.new()
	mat.shader = BACKDROP_SHADER
	mat.set_shader_parameter("panorama", t.backdrop)
	mat.set_shader_parameter("tex_size", Vector2(t.backdrop.get_size()))
	mat.set_shader_parameter("scale", float(t.backdrop_scale))
	mat.set_shader_parameter("bottom_offset", float(t.backdrop_offset))
	mat.set_shader_parameter("haze", t.backdrop_haze)
	mat.set_shader_parameter("silhouette_mode", t.far_silhouette)
	mat.set_shader_parameter("mist_px", float(t.far_mist_height))
	mat.set_shader_parameter("sky_color", t.sky_color)
	mat.set_shader_parameter("sky_top", t.sky_color)
	mat.set_shader_parameter("ground_color", t.fog_color)
	mat.set_shader_parameter("tint", t.tint)
	mat.set_shader_parameter("has_clouds", t.clouds != null)
	if t.clouds:
		mat.set_shader_parameter("clouds_tex", t.clouds)
		mat.set_shader_parameter("clouds_size", Vector2(t.clouds.get_size()))
		mat.set_shader_parameter("clouds_scale", float(t.clouds_scale))
	view._backdrop.material_override = mat
	view._backdrop.visible = true
	update(view.view_pos, view.view_facing)
	apply()


## Nach jedem Schritt: Panorama vor die ferne Clip-Ebene, Versatz = Blickrichtung.
func update(pos: Vector2i, facing: int) -> void:
	if _view == null or not _view._backdrop.visible:
		return
	var vp := Vector2(_view._viewport.size) if _view._viewport.size.x > 0 else _view.size
	vp = vp.max(Vector2.ONE)
	var d := _view._camera.far - 0.05
	var h := 2.0 * d * tan(deg_to_rad(_view.fov) * 0.5)
	(_view._backdrop.mesh as QuadMesh).size = Vector2(h * vp.x / vp.y, h)
	_view._backdrop.position = Vector3(0, 0, -d)
	var mat := _view._backdrop.material_override as ShaderMaterial
	mat.set_shader_parameter("view_px", vp)
	mat.set_shader_parameter("offset", float(posmod(facing, 4)))
	_update_trees(pos, facing)


## Tageszeit und Wetter (#76, #77) auf Himmel, Wald und Nebel anwenden.
func apply() -> void:
	if _view == null or not _view._backdrop.visible or _view._atmo.is_empty():
		return
	var atmo := _view._atmo
	var mat := _view._backdrop.material_override as ShaderMaterial
	var t := _view.theme_res
	mat.set_shader_parameter("sky_top", atmo.get("sky_top", t.sky_color))
	mat.set_shader_parameter("sky_color", atmo.get("sky_bottom", t.sky_color))
	mat.set_shader_parameter("ground_color", _view._fog())
	var bt := t.tint * (atmo.get("backdrop_tint", Color.WHITE) as Color)
	mat.set_shader_parameter("tint", bt)
	for m: ShaderMaterial in [mat] + _materials.values():
		m.set_shader_parameter("silhouette", shade_color())
		m.set_shader_parameter("mist", mist_color())
		m.set_shader_parameter("mist_amount", mist_amount())
	# Wolken: Mischung aus Panorama-Tönung und Himmel unten (nachts dunkel, abends warm)
	var sky_bottom: Color = atmo.get("sky_bottom", t.sky_color)
	mat.set_shader_parameter("clouds_tint", bt.lerp(sky_bottom.lightened(0.3), 0.35))
	var stars := float(atmo.get("stars", 0.0))
	mat.set_shader_parameter("stars", stars)
	mat.set_shader_parameter("moon_alpha", clampf(stars * 1.2, 0.0, 1.0))
	# Mond wandert über die Nacht von Osten nach Westen (Panorama-Raum: N=0, O=0.25 …)
	var world := _view.get_node_or_null("/root/World")
	var hour := float(world.call("hour")) if world else 0.0
	var night_t := fposmod(hour - 20.0, 24.0) / 10.0
	mat.set_shader_parameter("moon_u", fposmod(0.25 + clampf(night_t, 0.0, 1.0) * 0.5, 1.0))
	mat.set_shader_parameter("moon_height", 60.0 + sin(clampf(night_t, 0.0, 1.0) * PI) * 40.0)
	_view._env.environment.background_color = atmo.get("sky_top", t.sky_color)


## Nebel der Flächen (Boden, Wasser, Bäume) – für DungeonView._apply_light.
func apply_mist(mat: ShaderMaterial) -> void:
	if _view == null:
		return
	mat.set_shader_parameter("mist_far", mist_amount())
	mat.set_shader_parameter("mist", mist_color())


## 0 = klar, 1 = Nebelwetter.
func mist_amount() -> float:
	if _view == null or _view.theme_res == null or not _view.theme_res.far_silhouette:
		return 0.0
	return clampf(float(_view._atmo.get("mist", 0.0)), 0.0, 1.0)


func shade_color() -> Color:
	return _view._fog().lerp(SHADE, 0.55)


func mist_color() -> Color:
	var sky: Color = _view._atmo.get("sky_bottom", _view.theme_res.sky_color)
	return _view._fog().lerp(sky, 0.4)


func build_trees() -> void:
	if _root == null:
		_root = Node3D.new()
		_root.name = "FarTrees"
		_view._world.add_child(_root)
	var edge := _view.open_edge_cells()
	_cells = edge + OpenThicket.second_row(_view.map, edge)
	_update_trees(_view.view_pos, _view.view_facing)


## Die Umrisse stehen perspektivisch richtig verkleinert knapp vor dem Panorama: So bleibt die
## ferne Clip-Ebene und damit die Sichtweite aller anderen Dinge gleich.
func _update_trees(pos: Vector2i, facing: int) -> void:
	_clear_trees()
	if _cells.is_empty() or _root == null:
		return
	var t := _view.theme_res
	# ohne Fackel im Dunkeln: auch in der Ferne nichts zu erkennen
	if _view.follow_game and Game.sight_limit < t.light_radius:
		return
	var fwd := Vector2(Dir.vec(facing))
	var right := Vector2(-fwd.y, fwd.x)
	var eye := Vector2(pos) + Vector2(0.5, 0.5) - fwd * DungeonView.EYE_BACK
	for cell in _cells:
		var h := BiomeTheme.cell_hash(cell, 11)
		var jitter := t.wall_sprite_jitter * 2.0
		var at := Vector2(cell) + Vector2(0.5, 0.5)
		at += Vector2(float(h % 1000), float((h / 1000) % 1000)) / 999.0 * jitter
		at -= Vector2(0.5, 0.5) * jitter
		var depth := (at - eye).dot(fwd)
		var side := (at - eye).dot(right)
		var beyond := depth - t.light_radius
		if beyond <= 0.3 or beyond > t.far_trees or absf(side) > depth * 1.1 + 1.0:
			continue
		var far := beyond / t.far_trees
		var s := (t.light_radius + 0.32 + far * 0.2) / depth
		var tex: Texture2D = t.wall_sprites[h % t.wall_sprites.size()]
		var node := _view._make_open_billboard(tex, t.wall_sprite_width * s)
		node.material_override = _tree_material(tex)
		node.set_instance_shader_parameter("far", far)
		var flat := eye + (fwd * depth + right * side) * s
		# auf der Blickgeraden zum Fußpunkt: der Boden rückt zum Horizont
		var y := DungeonView.EYE_HEIGHT * (1.0 - s)
		node.position = Vector3(flat.x, y, flat.y) * DungeonView.CELL
		node.rotation.y = -facing * PI / 2.0
		_root.add_child(node)


func _clear_trees() -> void:
	if _root:
		for c in _root.get_children():
			c.free()


func _tree_material(tex: Texture2D) -> ShaderMaterial:
	if not _materials.has(tex):
		var mat := ShaderMaterial.new()
		mat.shader = TREE_SHADER
		mat.set_shader_parameter("albedo_tex", tex)
		mat.set_shader_parameter("silhouette", shade_color())
		mat.set_shader_parameter("mist", mist_color())
		mat.set_shader_parameter("mist_amount", mist_amount())
		_materials[tex] = mat
	return _materials[tex]
