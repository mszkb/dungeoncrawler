class_name OpenThicket
extends RefCounted
## Dickicht der offenen Optik (#87), für DungeonView:
## - Unterholz: je Baum-Zelle ein breites, dunkles Billboard hinter den Stämmen. Es
##   schließt die Lücken zur fernen Baumlinie; offen bleibt nur, wo ein Weg ist.
## - Kanten: Wände und unentdeckte Geheimgänge zwischen zwei offenen Feldern.
## Sprites, Breite und Tönung: BiomeTheme.thicket_*.

## Unterholz steht so weit hinter den Stämmen seiner Zelle (von der Kamera weg).
const THICKET_BACK := 0.3
## Dickicht auf einer Kante rückt so weit ins Feld dahinter (wie ein Baum dort).
const HEDGE_BACK := 0.35
const CELL := DungeonView.CELL

var _thickets: Dictionary = {}  # Baum-Zelle -> Array von Nodes
var _hedges: Array[Dictionary] = []  # {node, mid, normal}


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


func build(view: DungeonView, parent: Node3D) -> void:
	clear()
	_build_undergrowth(view, parent)
	_build_hedges(view, parent)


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


## Nach jedem Schritt: Dickicht auf Kanten steht im Feld hinter der Kante, nie im Weg der
## Gruppe; Unterholz neben und hinter ihr ist ausgeblendet (sonst riesig vor der Kamera).
func update(pos: Vector2i, facing: int) -> void:
	var fwd := Dir.vec(facing)
	for cell: Vector2i in _thickets:
		var rel := cell - pos
		for node: Node3D in _thickets[cell]:
			node.visible = rel.x * fwd.x + rel.y * fwd.y > 0
	var eye := (Vector2(pos) + Vector2(0.5, 0.5)) * CELL
	for h in _hedges:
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
