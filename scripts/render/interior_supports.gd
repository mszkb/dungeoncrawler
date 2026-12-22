class_name InteriorSupports
extends RefCounted
## Bögen und Säulen in Innenräumen, für DungeonView. Rein optisch, blockieren nichts.
## - Bogen: quer im Gang, am Übergang zu einem Raum und dazwischen alle `arch_spacing` Felder.
## - Säule: an Ecken, an denen vier offene Felder zusammenstoßen (also nie auf einem Feld).
## Texturen und Abstände: BiomeTheme.arch, arch_spacing, pillar, pillar_spacing.

## Halbe Tiefe eines Bogens: zwei gleiche Flächen hintereinander wirken wie dickes Mauerwerk.
const ARCH_DEPTH := 0.06


## Bögen als Flächen beider Seiten in `tools`, Säulen als Billboards unter `parent`.
static func build(view: DungeonView, tools: Dictionary, parent: Node3D) -> void:
	var t := view.theme_res
	if t.arch:
		for edge: Array in arch_edges(view.map, t.arch_spacing):
			var st := view._tool(tools, t.arch)
			var d: int = edge[1]
			var next: Vector2i = edge[0] + Dir.vec(d)
			for inset: float in [ARCH_DEPTH, -ARCH_DEPTH]:
				view._add_wall(st, edge[0], d, inset)
				view._add_wall(st, next, Dir.opposite(d), inset)
	if t.pillar:
		var width := DungeonView.WALL_H * t.pillar.get_width() / t.pillar.get_height()
		for c in pillar_corners(view.map, t.pillar_spacing):
			var node := view._make_open_billboard(t.pillar, width)
			node.name = "Pillar_%d_%d" % [c.x, c.y]
			node.position = Vector3(c.x, 0, c.y) * DungeonView.CELL
			parent.add_child(node)


## Kanten mit Bogen als [Zelle, Richtung]; jede Kante nur einmal (Richtung E oder S).
static func arch_edges(map: DungeonMap, spacing: int) -> Array[Array]:
	var out: Array[Array] = []
	for y in map.height:
		for x in map.width:
			var p := Vector2i(x, y)
			if map.is_solid(p):
				continue
			for d: int in [Dir.E, Dir.S]:
				var n := p + Dir.vec(d)
				if map.is_solid(n) or map.get_face(p, d) != DungeonMap.Edge.OPEN:
					continue
				var here := _is_corridor(map, p, d)
				var there := _is_corridor(map, n, d)
				var along := x if d == Dir.E else y
				if here != there or (here and there and along % maxi(1, spacing) == 0):
					out.append([p, d])
	return out


## Ecken mit Säule: Ecke (x, y) liegt oben links von Zelle (x, y).
static func pillar_corners(map: DungeonMap, spacing: int) -> Array[Vector2i]:
	var step := maxi(1, spacing)
	var out: Array[Vector2i] = []
	for y in range(1, map.height):
		for x in range(1, map.width):
			if x % step == 0 and y % step == 0 and _is_free_corner(map, Vector2i(x, y)):
				out.append(Vector2i(x, y))
	return out


## Gang in Richtung `dir`: Wand links und rechts.
static func _is_corridor(map: DungeonMap, p: Vector2i, dir: int) -> bool:
	return (
		map.get_face(p, Dir.turn_left(dir)) == DungeonMap.Edge.WALL
		and map.get_face(p, Dir.turn_right(dir)) == DungeonMap.Edge.WALL
	)


static func _is_free_corner(map: DungeonMap, c: Vector2i) -> bool:
	var cells := [c - Vector2i.ONE, c - Vector2i(0, 1), c, c - Vector2i(1, 0)]
	for i in 4:  # im Uhrzeigersinn: jede Zelle offen zur nächsten
		var p: Vector2i = cells[i]
		if map.is_solid(p) or map.is_water(p):
			return false
		if map.get_face(p, [Dir.E, Dir.S, Dir.W, Dir.N][i]) != DungeonMap.Edge.OPEN:
			return false
	return true
