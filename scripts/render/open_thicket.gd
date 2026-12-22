class_name OpenThicket
extends RefCounted
## Dickicht der offenen Optik (#87), für DungeonView:
## - Unterholz: je Baum-Zelle ein breites, dunkles Billboard hinter den Stämmen. Es
##   schließt die Lücken zur fernen Baumlinie; offen bleibt nur, wo ein Weg ist.
## - Kanten: Wände und unentdeckte Geheimgänge zwischen zwei offenen Feldern.
## - Seiten: neben der Gruppe steht Dickicht bis zum Bildrand, wo ihr Feld seitlich zu ist.
##   Freier Boden bis zum Rand heißt damit immer: Hier geht es ab.
## Sprites, Breite und Tönung: BiomeTheme.thicket_*.

## Unterholz steht so weit hinter den Stämmen seiner Zelle (von der Kamera weg).
const THICKET_BACK := 0.3
## Dickicht auf einer Kante rückt so weit ins Feld dahinter (wie ein Baum dort).
const HEDGE_BACK := 0.35
const CELL := DungeonView.CELL
## Seitliches Dickicht am eigenen Feld, je Schicht von hinten nach vorn: Sprite-Liste, Breite,
## Abstand der Innenkante von der Mitte, Tiefe vor der Kamera (alles in
## Feldern) und ob abgedunkelt. Die Breiten halten die Pixel etwa so groß wie bei den Bäumen.
const SIDE_LAYERS := [
	{"base": false, "width": 0.8, "edge": 0.45, "depth": 0.79, "dark": true},
	{"base": false, "width": 0.62, "edge": 0.45, "depth": 0.76, "dark": false},
	{"base": true, "width": 0.36, "edge": 0.42, "depth": 0.73, "dark": true},
]

var _thickets: Dictionary = {}  # Baum-Zelle -> Array von Nodes
var _hedges: Array[Dictionary] = []  # {node, mid, normal}
var _sides: Array[Dictionary] = []  # {node, turn, layer}
var _view: DungeonView
var _hidden_deco: Node3D  # Deko neben der Kamera, am eigenen Feld ausgeblendet


## Siehe DungeonView.open_edge_cells().
static func edge_cells(map: DungeonMap) -> Array[Vector2i]:
	var seen := {}
	for y in map.height:
		for x in map.width:
			var p := Vector2i(x, y)
			if map.is_solid(p):
				continue
			for oy in range(-1, 2):
				for ox in range(-1, 2):
					var n := p + Vector2i(ox, oy)
					if n != p and map.is_solid(n):
						seen[n] = true
	var out: Array[Vector2i] = []
	out.assign(seen.keys())
	out.sort_custom(_cell_less)
	return out


static func _cell_less(a: Vector2i, b: Vector2i) -> bool:
	return a.y < b.y or (a.y == b.y and a.x < b.x)


func clear() -> void:
	_thickets.clear()
	_hedges.clear()
	_sides.clear()
	_hidden_deco = null
	_view = null


func build(view: DungeonView, parent: Node3D) -> void:
	clear()
	_build_undergrowth(view, parent)
	_build_hedges(view, parent)
	_build_sides(view, parent)
	update(view.view_pos, view.view_facing)


## Massive Zellen bis `reach` Felder neben offenen Feldern, auch außerhalb der Karte.
static func ground_cells(map: DungeonMap, reach: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in range(-reach, map.height + reach):
		for x in range(-reach, map.width + reach):
			var p := Vector2i(x, y)
			if map.is_solid(p):
				out.append(p)
	return out


## Zweite Reihe: massive Zellen direkt hinter den Baum-Zellen.
static func second_row(map: DungeonMap, edge: Array[Vector2i]) -> Array[Vector2i]:
	var first := {}
	for c in edge:
		first[c] = true
	var seen := {}
	for c in edge:
		for oy in range(-1, 2):
			for ox in range(-1, 2):
				var n := c + Vector2i(ox, oy)
				if map.is_solid(n) and not first.has(n):
					seen[n] = true
	var out: Array[Vector2i] = []
	out.assign(seen.keys())
	out.sort_custom(_cell_less)
	return out


## Der Mesh-Versatz hält das Unterholz aus jeder Blickrichtung hinter den Stämmen.
func _build_undergrowth(view: DungeonView, parent: Node3D) -> void:
	var t := view.theme_res
	var edge := view.open_edge_cells()
	for cell: Vector2i in edge + second_row(view.map, edge):
		var h := BiomeTheme.cell_hash(cell, 71)
		var tex: Texture2D = t.thicket_sprites[h % t.thicket_sprites.size()]
		var node := _add_dark(view, parent, cell, tex, t.thicket_width, Vector2(0, -THICKET_BACK))
		node.name = "Thicket_%d_%d" % [cell.x, cell.y]
		_thickets[cell] = [node]
		if t.thicket_base_sprites.is_empty():
			continue
		# zwei Büsche je Zelle, seitlich versetzt: bis zum Boden dicht
		for i in 2:
			var hb := BiomeTheme.cell_hash(cell, 91 + i * 7)
			var base: Texture2D = t.thicket_base_sprites[hb % t.thicket_base_sprites.size()]
			var at := Vector2(-0.25 + 0.5 * i, -THICKET_BACK + 0.05 + 0.02 * i)
			var bush := _add_dark(view, parent, cell, base, t.thicket_base_width, at)
			bush.name = "Base_%d_%d_%d" % [cell.x, cell.y, i]
			_thickets[cell].append(bush)


## `at`: Versatz im Bild (x) und zur Kamera hin (y), dreht mit der Blickrichtung mit.
func _add_dark(
	view: DungeonView, parent: Node3D, cell: Vector2i, tex: Texture2D, width: float, at: Vector2
) -> MeshInstance3D:
	var node := view._make_open_billboard(tex, width)
	node.material_override = _dark_material(view, tex)
	node.position = Vector3(cell.x + 0.5, 0.0, cell.y + 0.5) * CELL
	var q := node.mesh as QuadMesh
	q.center_offset += Vector3(at.x, 0.0, at.y) * CELL
	parent.add_child(node)
	return node


## Immer thicket_sprites[0] und heller als das Unterholz – ein Hinweis für Aufmerksame.
func _build_hedges(view: DungeonView, parent: Node3D) -> void:
	var map := view.map
	for y in map.height:
		for x in map.width:
			var p := Vector2i(x, y)
			if map.is_solid(p):
				continue
			for d: int in [Dir.E, Dir.S]:
				var n := Dir.vec(d)
				if map.is_solid(p + n) or map.get_face(p, d) != DungeonMap.Edge.WALL:
					continue
				var t := view.theme_res
				var node := view._make_open_billboard(t.thicket_sprites[0], t.thicket_width)
				node.name = "Hedge_%d_%d_%s" % [x, y, Dir.NAMES[d]]
				parent.add_child(node)
				var mid := (Vector2(p) + Vector2(0.5, 0.5) + Vector2(n) * 0.5) * CELL
				_hedges.append({"node": node, "mid": mid, "normal": Vector2(n)})


func _build_sides(view: DungeonView, parent: Node3D) -> void:
	_view = view
	for turn: int in [-1, 1]:
		for i in SIDE_LAYERS.size():
			var node := MeshInstance3D.new()
			node.name = "Side_%s_%d" % ["L" if turn < 0 else "R", i]
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.mesh = QuadMesh.new()
			node.rotation.y = view._camera.rotation.y
			parent.add_child(node)
			_sides.append({"node": node, "turn": turn, "layer": i})


## Ist das Feld `pos` nach `dir` mit Dickicht zu (massive Zelle oder Kante)?
static func is_side_closed(map: DungeonMap, pos: Vector2i, dir: int) -> bool:
	return map.get_face(pos, dir) == DungeonMap.Edge.WALL


func _update_sides(pos: Vector2i, facing: int) -> void:
	var t := _view.theme_res
	var fwd := Vector2(Dir.vec(facing))
	var eye := Vector2(pos) + Vector2(0.5, 0.5) - fwd * DungeonView.EYE_BACK
	for s in _sides:
		var node: MeshInstance3D = s["node"]
		var dir := posmod(facing + int(s["turn"]), 4)
		node.visible = is_side_closed(_view.map, pos, dir)
		var layer: Dictionary = SIDE_LAYERS[s["layer"]]
		var pool := t.thicket_base_sprites if layer["base"] else t.thicket_sprites
		if pool.is_empty():
			node.visible = false
			continue
		var side := Vector2(Dir.vec(dir))
		# Geheimgang: wie auf Kanten immer thicket_sprites[0]; sonst wechselt das Motiv je Feld
		var h := BiomeTheme.cell_hash(pos + Dir.vec(dir), 131 + int(s["layer"]) * 7)
		var secret := not _view.map.is_solid(pos + Dir.vec(dir))
		var tex: Texture2D = pool[0 if secret else h % pool.size()]
		var width: float = layer["width"]
		var quad := node.mesh as QuadMesh
		var height := width * tex.get_height() / maxf(1.0, tex.get_width())
		quad.size = Vector2(width, height) * CELL
		quad.center_offset = Vector3(0, height * 0.5 * CELL, 0)
		node.mesh = quad
		var hint: bool = secret or not layer["dark"]
		node.material_override = _view._material_for(tex) if hint else _dark_material(_view, tex)
		var at := eye + fwd * float(layer["depth"]) + side * (float(layer["edge"]) + width * 0.5)
		node.position = Vector3(at.x, 0.0, at.y) * CELL


## Deko des eigenen Felds, die nicht vor der Gruppe liegt, wäre nur ein grober Rest am Rand.
func _update_own_deco(pos: Vector2i, facing: int) -> void:
	if is_instance_valid(_hidden_deco):
		_hidden_deco.visible = true
	_hidden_deco = null
	var node := _view._open.get_node_or_null("Deco_%d_%d" % [pos.x, pos.y]) as Node3D
	if node == null:
		return
	var off := Vector2(node.position.x, node.position.z) / CELL - Vector2(pos) - Vector2(0.5, 0.5)
	if off.dot(Vector2(Dir.vec(facing))) < 0.1:
		node.visible = false
		_hidden_deco = node


## Nach jedem Schritt: Dickicht auf Kanten steht im Feld hinter der Kante, nie im Weg der
## Gruppe; Unterholz neben und hinter ihr ist ausgeblendet (sonst riesig vor der Kamera).
func update(pos: Vector2i, facing: int) -> void:
	var fwd := Dir.vec(facing)
	for cell: Vector2i in _thickets:
		var rel := cell - pos
		for node: Node3D in _thickets[cell]:
			node.visible = rel.x * fwd.x + rel.y * fwd.y > 0
	var eye := (Vector2(pos) + Vector2(0.5, 0.5)) * CELL
	if _view != null:
		_update_sides(pos, facing)
		_update_own_deco(pos, facing)
	for h in _hedges:
		# Kante neben der Gruppe: dort steht schon das seitliche Dickicht
		var off: Vector2 = h["mid"] - eye
		(h["node"] as Node3D).visible = absf(off.dot(Vector2(fwd))) > 0.1 or off.length() > 0.6
		var side := 1.0 if (h["mid"] - eye).dot(h["normal"]) >= 0.0 else -1.0
		var at: Vector2 = h["mid"] + h["normal"] * side * HEDGE_BACK * CELL
		(h["node"] as Node3D).position = Vector3(at.x, 0.0, at.y)


## Dunklere Kopie des Flächen-Materials; `tint_mul` überlebt Tageszeit und Wetter
## (DungeonView.apply_atmosphere).
func _dark_material(view: DungeonView, tex: Texture2D) -> ShaderMaterial:
	var key := "thicket:" + tex.resource_path
	if not view._materials.has(key):
		var mat := view._material_for(tex).duplicate() as ShaderMaterial
		mat.set_meta(&"tint_mul", view.theme_res.thicket_tint)
		mat.set_shader_parameter("tint", view._tint() * view.theme_res.thicket_tint)
		view._materials[key] = mat
	return view._materials[key]
