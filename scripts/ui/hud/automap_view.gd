class_name UiAutomapView
extends Control
## Automap (#20): zeichnet nur erkundete Zellen aus Game.map (explored: 1 gesehen,
## 2 betreten), Wände/Türen/Gitter/Treppen, bekannte Objekte, Notizen und den
## Spielerpfeil. Mini-Map (`follow_party`, zentriert) oder ganze Karte.

signal cell_clicked(cell: Vector2i, button: int)

const COL_BG := Color("1a141b")
const COL_SEEN := Color("3e3546")
const COL_VISITED := Color("625565")
const COL_WALL := Color("c7dcd0")
const COL_DOOR := Color("f9c22b")
const COL_GRATE := Color("4d9be6")
const COL_STAIRS := Color("1ebc73")
const COL_PIT := Color("2e222f")
const COL_WATER := Color("4d65b4")
const COL_SHALLOW := Color("4d9be6")
const COL_PARTY := Color("ea4f36")
## Rast-Zonen: hier gibt es keinen Überfall (Paket D)
const COL_SAFE := Color("165a4c")
const COL_NOTE := Color("fbff86")
## Entity-Typen, die auf der Karte erscheinen (wenn erkundet) -> Farbe.
const MARKERS := {
	"chest": Color("f79617"),
	"sign": Color("ab947a"),
	"lever": Color("9babb2"),
	"stairs": Color("1ebc73"),
	"npc": Color("8fd3ff"),
	"teleporter": Color("a884f3"),
	"campfire": Color("fb6b1d"),
}

@export var cell_px: int = 6
## Mini-Map: Party immer in der Mitte, sonst ganze Karte (zentriert).
@export var follow_party: bool = false
@export var show_notes: bool = true

var map: DungeonMap
var party_pos := Vector2i.ZERO
var party_facing := Dir.N


func _ready() -> void:
	add_to_group(&"ui_redraw")
	clip_contents = true
	Events.map_loaded.connect(
		func(m: DungeonMap) -> void:
			map = m
			queue_redraw()
	)
	Events.player_moved.connect(_on_moved)
	Events.player_turned.connect(
		func(f: int) -> void:
			party_facing = f
			queue_redraw()
	)
	Events.edge_changed.connect(func(_c: Vector2i, _d: int, _e: int) -> void: queue_redraw())
	Events.entity_changed.connect(func(_id: String) -> void: queue_redraw())
	Events.game_loaded.connect(func(_s: int) -> void: sync())
	sync()


func sync() -> void:
	map = Game.map
	if map:
		party_pos = Game.mover.pos
		party_facing = Game.mover.facing
	queue_redraw()


func _on_moved(p: Vector2i, f: int) -> void:
	party_pos = p
	party_facing = f
	if map != Game.map:
		map = Game.map
	queue_redraw()


## Bildschirm-Offset der Zelle (0,0).
func map_origin() -> Vector2:
	if map == null:
		return Vector2.ZERO
	var s := float(cell_px)
	if follow_party:
		return (size / 2.0 - (Vector2(party_pos) + Vector2(0.5, 0.5)) * s).floor()
	return ((size - Vector2(map.width, map.height) * s) / 2.0).floor()


func cell_at(local_pos: Vector2) -> Vector2i:
	var p := (local_pos - map_origin()) / float(cell_px)
	return Vector2i(floori(p.x), floori(p.y))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and map:
		var c := cell_at(event.position)
		if map.in_bounds(c):
			cell_clicked.emit(c, event.button_index)
			accept_event()


func _get_tooltip(at_position: Vector2) -> String:
	if map == null or not show_notes:
		return ""
	return UiAutomapNotes.get_instance().get_note(map.id, cell_at(at_position))


## Wird die Zelle auf der Automap gezeigt?
static func is_known(m: DungeonMap, p: Vector2i) -> bool:
	return m.get_explored(p) > 0 and not m.is_solid(p)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), COL_BG)
	if map == null:
		return
	var s := float(cell_px)
	var o := map_origin()
	var x0 := maxi(0, floori(-o.x / s))
	var y0 := maxi(0, floori(-o.y / s))
	var x1 := mini(map.width, ceili((size.x - o.x) / s) + 1)
	var y1 := mini(map.height, ceili((size.y - o.y) / s) + 1)
	for y in range(y0, y1):
		for x in range(x0, x1):
			var p := Vector2i(x, y)
			if not is_known(map, p):
				continue
			var r := Rect2(o + Vector2(x, y) * s, Vector2(s, s))
			draw_rect(r, COL_VISITED if map.get_explored(p) >= 2 else COL_SEEN)
			if LevelRules.is_safe(map, p):
				draw_rect(r, COL_SAFE)
			_draw_cell_type(p, r)
	for y in range(y0, y1):
		for x in range(x0, x1):
			var p := Vector2i(x, y)
			if is_known(map, p):
				for d in 4:
					_draw_edge(p, d, o, s)
	for e in map.entities:
		var ep := Vector2i(int(e.get("x", -1)), int(e.get("y", -1)))
		var t := str(e.get("type", ""))
		if MARKERS.has(t) and is_known(map, ep):
			var inset := maxf(1.0, s * 0.3)
			draw_rect(
				Rect2(
					o + Vector2(ep) * s + Vector2(inset, inset),
					Vector2(s, s) - Vector2(inset, inset) * 2
				),
				MARKERS[t]
			)
	if show_notes:
		var notes := UiAutomapNotes.get_instance().notes_for(map.id)
		for c: Vector2i in notes:
			var np := o + Vector2(c) * s
			draw_rect(Rect2(np + Vector2(1, 1), Vector2(maxf(2, s / 3), maxf(2, s / 3))), COL_NOTE)
	if bool(UiSettings.get_value("open_traces")):
		for t in Research.open_traces(map):
			if is_known(map, t):
				draw_circle(o + (Vector2(t) + Vector2(0.5, 0.5)) * s, maxf(1.5, s / 5.0), COL_NOTE)
	_draw_party(o, s)


func _draw_cell_type(p: Vector2i, r: Rect2) -> void:
	match map.get_cell(p):
		DungeonMap.Cell.STAIRS_UP, DungeonMap.Cell.STAIRS_DOWN:
			var n := 3
			for i in n:
				var yy := r.position.y + r.size.y * (i + 1) / (n + 1)
				draw_line(Vector2(r.position.x + 1, yy), Vector2(r.end.x - 1, yy), COL_STAIRS)
		DungeonMap.Cell.PIT:
			draw_rect(r.grow(-maxf(1.0, r.size.x * 0.2)), COL_PIT)
		DungeonMap.Cell.WATER_DEEP:
			draw_rect(r, COL_WATER)
		DungeonMap.Cell.WATER_SHALLOW:
			draw_rect(r, COL_SHALLOW)
			draw_line(
				r.position + Vector2(1, r.size.y * 0.5),
				r.end - Vector2(1, r.size.y * 0.5),
				COL_WATER
			)


func _draw_edge(p: Vector2i, d: int, o: Vector2, s: float) -> void:
	var e := map.get_edge(p, d)
	var col := Color.TRANSPARENT
	match e:
		DungeonMap.Edge.WALL, DungeonMap.Edge.SECRET:
			col = COL_WALL  # Geheimtüren sehen aus wie Wände
		DungeonMap.Edge.DOOR, DungeonMap.Edge.DOOR_OPEN:
			col = COL_DOOR
		DungeonMap.Edge.GRATE:
			col = COL_GRATE
	if e == DungeonMap.Edge.OPEN and map.is_solid(p + Dir.vec(d)):
		col = COL_WALL
	if col.a == 0.0:
		return
	var c := o + (Vector2(p) + Vector2(0.5, 0.5)) * s
	var f := Vector2(Dir.vec(d))
	var r := Vector2(Dir.vec(Dir.turn_right(d)))
	var mid := c + f * (s * 0.5 - 0.5)
	var a := mid - r * s * 0.5
	var b := mid + r * s * 0.5
	if e == DungeonMap.Edge.DOOR_OPEN:
		draw_line(a, a.lerp(b, 0.3), col, 1.0)
		draw_line(b, b.lerp(a, 0.3), col, 1.0)
	elif e == DungeonMap.Edge.DOOR:
		draw_line(a, b, col, 1.0)
		draw_line(a.lerp(b, 0.3) - f, a.lerp(b, 0.7) - f, col, 1.0)
	else:
		draw_line(a, b, col, 1.0)


func _draw_party(o: Vector2, s: float) -> void:
	var c := o + (Vector2(party_pos) + Vector2(0.5, 0.5)) * s
	var f := Vector2(Dir.vec(party_facing))
	var r := Vector2(Dir.vec(Dir.turn_right(party_facing)))
	var k := maxf(s, 5.0)
	var pts := PackedVector2Array(
		[c + f * k * 0.45, c - f * k * 0.35 + r * k * 0.38, c - f * k * 0.35 - r * k * 0.38]
	)
	draw_colored_polygon(pts, COL_PARTY)
