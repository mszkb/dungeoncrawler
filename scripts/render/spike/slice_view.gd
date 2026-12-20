class_name SliceView
extends Control
## SPIKE #5 – Prototyp Option A ("Sprite-Slices", Wizardry 6/7 / Dungeon Master).
##
## Statt vorgemalter Slice-Bilder pro Tiefe werden die Slice-Polygone hier
## per Software-Projektion berechnet und mit der Wandtextur affin gefüllt
## (draw_polygon). Genau das zeigt das Kernproblem von A: Mit Fremd-Assets
## (eine quadratische Textur pro Wand) entstehen verzerrte Trapeze; für einen
## sauberen Look braucht jede Textur eigene, handgemalte Varianten pro Tiefe
## (5 Tiefen x Front/Links/Rechts x Biom).
##
## Implementiert dieselbe Renderer-Schnittstelle wie DungeonView (set_map,
## set_biome, set_view, rebuild). Nur Prototyp – nicht für das Spiel gedacht.

const FOV := 60.0
const EYE_BACK := 0.3
const NEAR := 0.05
const DEPTH := 5

var map: DungeonMap
var theme_res: BiomeTheme
var view_pos := Vector2i.ZERO
var view_facing := Dir.N
## true = flächig schattiert wie frühe Wizardry-Teile, false = texturiert.
var flat_shaded := false


func set_map(m: DungeonMap) -> void:
	map = m
	set_biome(BiomeTheme.load_biome(m.biome))


func set_biome(t: BiomeTheme) -> void:
	theme_res = t
	queue_redraw()


func set_view(pos: Vector2i, facing: int) -> void:
	view_pos = pos
	view_facing = facing
	queue_redraw()


func rebuild() -> void:
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), theme_res.fog_color if theme_res else Color.BLACK)
	if map == null or theme_res == null:
		return
	# Maler-Algorithmus: hinten nach vorne, außen nach innen.
	for fwd in range(DEPTH, -1, -1):
		var span := fwd + 1
		for lat in _lateral_order(span):
			var cell := view_pos + Dir.relative_to_world(view_facing, lat, fwd)
			if map.is_solid(cell) or not map.in_bounds(cell):
				continue
			_draw_cell(cell, lat, fwd)


static func _lateral_order(span: int) -> Array[int]:
	var out: Array[int] = []
	for i in range(span, 0, -1):
		out.append(-i)
		out.append(i)
	out.append(0)
	return out


func _draw_cell(cell: Vector2i, lat: int, fwd: int) -> void:
	var t := theme_res
	# Boden und Decke (Kamerakoordinaten: x rechts, y hoch, z vorwärts)
	var x0 := lat - 0.5
	var x1 := lat + 0.5
	var z0 := fwd - 0.5 + EYE_BACK
	var z1 := fwd + 0.5 + EYE_BACK
	_poly(
		[Vector3(x0, 0, z1), Vector3(x1, 0, z1), Vector3(x1, 0, z0), Vector3(x0, 0, z0)],
		t.floor_tex
	)
	if t.has_ceiling:
		_poly(
			[Vector3(x0, 1, z0), Vector3(x1, 1, z0), Vector3(x1, 1, z1), Vector3(x0, 1, z1)],
			t.ceiling
		)
	# Seitenwände zuerst (liegen hinter der Frontwand derselben Zelle nicht)
	var left_dir := Dir.turn_left(view_facing)
	var right_dir := Dir.turn_right(view_facing)
	if lat >= 0:
		_wall(
			map.get_face(cell, left_dir),
			[Vector3(x0, 1, z1), Vector3(x0, 1, z0), Vector3(x0, 0, z0), Vector3(x0, 0, z1)],
			cell,
			left_dir
		)
	if lat <= 0:
		_wall(
			map.get_face(cell, right_dir),
			[Vector3(x1, 1, z0), Vector3(x1, 1, z1), Vector3(x1, 0, z1), Vector3(x1, 0, z0)],
			cell,
			right_dir
		)
	_wall(
		map.get_face(cell, view_facing),
		[Vector3(x0, 1, z1), Vector3(x1, 1, z1), Vector3(x1, 0, z1), Vector3(x0, 0, z1)],
		cell,
		view_facing
	)


func _wall(face: int, quad: Array, cell: Vector2i, dir: int) -> void:
	var tex: Texture2D = null
	match face:
		DungeonMap.Edge.WALL:
			tex = theme_res.wall_for(cell, dir)
		DungeonMap.Edge.DOOR:
			tex = theme_res.door
		DungeonMap.Edge.DOOR_OPEN:
			tex = theme_res.door_open
		DungeonMap.Edge.GRATE:
			tex = theme_res.grate
	if tex:
		_poly(quad, tex)


## Projiziert ein Kamera-Quad (TL, TR, BR, BL) mit Near-Clipping und zeichnet es.
func _poly(quad: Array, tex: Texture2D) -> void:
	var uvs := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	var pts: Array = []
	for i in 4:
		pts.append([quad[i], uvs[i]])
	pts = _clip_near(pts)
	if pts.size() < 3:
		return
	var f := (size.y * 0.5) / tan(deg_to_rad(FOV) * 0.5)
	var c := size * 0.5
	var screen := PackedVector2Array()
	var uv := PackedVector2Array()
	var depth_sum := 0.0
	for p in pts:
		var v: Vector3 = p[0]
		screen.append(Vector2(c.x + v.x / v.z * f, c.y - (v.y - 0.5) / v.z * f))
		uv.append(p[1])
		depth_sum += v.z
	var depth := depth_sum / pts.size()
	var light := clampf(
		1.0 - (depth - theme_res.light_full) / (theme_res.light_radius - theme_res.light_full),
		0.0,
		1.0
	)
	light = pow(light, theme_res.light_curve)
	light = (
		ceilf(light * theme_res.light_steps) / theme_res.light_steps
		if theme_res.light_steps > 0
		else light
	)
	var col := theme_res.fog_color.lerp(Color.WHITE, light)
	if flat_shaded or tex == null:
		draw_colored_polygon(screen, Color(0.45, 0.4, 0.38).lerp(theme_res.fog_color, 1.0 - light))
	else:
		var cols := PackedColorArray()
		cols.resize(screen.size())
		cols.fill(col)
		draw_polygon(screen, cols, uv, tex)


static func _clip_near(pts: Array) -> Array:
	var out: Array = []
	for i in pts.size():
		var a: Array = pts[i]
		var b: Array = pts[(i + 1) % pts.size()]
		var a_in: bool = a[0].z >= NEAR
		var b_in: bool = b[0].z >= NEAR
		if a_in:
			out.append(a)
		if a_in != b_in:
			var t: float = (NEAR - a[0].z) / (b[0].z - a[0].z)
			out.append([a[0].lerp(b[0], t), a[1].lerp(b[1], t)])
	return out
