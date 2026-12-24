class_name TownWalls
extends RefCounted
## Stadt-Optik für DungeonView: Häuser mit Obergeschoss und Dach, Stadtmauer am Kartenrand.
## Rein optisch. Felder: BiomeTheme, Gruppe „Stadt“ (upper_walls, roof, border_wall, border_depth).

## Dach: Höhe und Neigung nach hinten in Zellen.
const ROOF_H := 0.7
const ROOF_DEPTH := 0.5


## Gehört die Wand zur Stadtmauer (dahinter nur noch der Kartenrand)?
static func is_border(map: DungeonMap, t: BiomeTheme, p: Vector2i, dir: int) -> bool:
	if t.border_wall == null:
		return false
	var n := p + Dir.vec(dir)
	var last := Vector2i(map.width, map.height) - Vector2i.ONE - n
	return mini(mini(n.x, n.y), mini(last.x, last.y)) < t.border_depth


## Hinter dem Tor endet die Karte offen: dort keine Wand, man sieht das Land draußen.
static func is_open_end(map: DungeonMap, t: BiomeTheme, p: Vector2i, dir: int) -> bool:
	return t.border_wall != null and not map.in_bounds(p + Dir.vec(dir))


## Wandtextur im Erdgeschoss.
static func ground(map: DungeonMap, t: BiomeTheme, p: Vector2i, dir: int) -> Texture2D:
	return t.border_wall if is_border(map, t, p, dir) else t.wall_for(p, dir)


## Stockwerk und Dach über jeder Wand und jedem Tor von Zelle `p`.
static func build_upper(view: DungeonView, tools: Dictionary, p: Vector2i) -> void:
	var t := view.theme_res
	if t.upper_walls.is_empty():
		return
	for d in 4:
		var face := view.map.get_face(p, d)
		if face in [DungeonMap.Edge.OPEN, DungeonMap.Edge.GRATE]:
			continue
		if is_open_end(view.map, t, p, d):
			continue
		if is_border(view.map, t, p, d):
			_quad(view._tool(tools, t.border_wall), p, d, 1.0, 1.0, 0.0)
			continue
		var h := BiomeTheme.cell_hash(p, 71 + d)
		_quad(view._tool(tools, t.upper_walls[h % t.upper_walls.size()]), p, d, 1.0, 1.0, 0.0)
		if t.roof:
			_quad(view._tool(tools, t.roof), p, d, 2.0, ROOF_H, ROOF_DEPTH)


## Fläche über der Wandkante: ab `base` Zellen Höhe, `height` hoch, oben `lean` nach hinten.
static func _quad(
	st: SurfaceTool, p: Vector2i, dir: int, base: float, height: float, lean: float
) -> void:
	var f := Vector2(Dir.vec(dir))
	var r := Vector2(Dir.vec(Dir.turn_right(dir))) * 0.5
	var low := Vector2(p) + Vector2(0.5, 0.5) + f * 0.5
	var high := low + f * lean
	var pts: Array[Vector3] = []
	for corner: Array in [[high - r, 1.0], [high + r, 1.0], [low + r, 0.0], [low - r, 0.0]]:
		var at: Vector2 = corner[0]
		pts.append(
			(
				Vector3(at.x, 0, at.y) * DungeonView.CELL
				+ Vector3.UP * DungeonView.WALL_H * (base + height * float(corner[1]))
			)
		)
	DungeonView._quad(st, pts[0], pts[1], pts[2], pts[3])
