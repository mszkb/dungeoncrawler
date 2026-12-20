class_name MapDebugView
extends Control
## 2D-Draufsicht einer DungeonMap (Debug, #3). Zeichnet Zellen, Kanten,
## Entities und die Party. Die echte Automap (#20) ist Aufgabe des UI-Bereichs.

const COL_SOLID := Color("2e222f")
const COL_FLOOR := Color("625565")
const COL_UNSEEN := Color("3e3546")
const COL_WALL := Color("c7dcd0")
const COL_DOOR := Color("f9c22b")
const COL_SECRET := Color("905ea9")
const COL_GRATE := Color("4d9be6")
const COL_PARTY := Color("ea4f36")
const COL_ENTITY := Color("1ebc73")
## Marker-Farben pro Entity-Typ (gleiche Farben wie die Automap, wo vorhanden).
const ENTITY_COLORS := {
	"chest": Color("f79617"),
	"npc": Color("8fd3ff"),
	"monster_spawn": Color("e83b3b"),
	"item": Color("fbff86"),
	"lever": Color("9babb2"),
	"switch": Color("9babb2"),
	"plate": Color("ab947a"),
	"trap": Color("ae2334"),
	"stairs": Color("1ebc73"),
	"teleporter": Color("a884f3"),
	"sign": Color("ab947a"),
}

@export var cell_px: int = 6
@export var show_unexplored: bool = true

var map: DungeonMap
var party_pos := Vector2i.ZERO
var party_facing := Dir.N


func _ready() -> void:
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
	if Game.map:
		map = Game.map
		_on_moved(Game.mover.pos, Game.mover.facing)


func _on_moved(p: Vector2i, f: int) -> void:
	party_pos = p
	party_facing = f
	queue_redraw()


func _draw() -> void:
	if map == null:
		return
	var s := float(cell_px)
	draw_rect(Rect2(Vector2.ZERO, Vector2(map.width, map.height) * s), COL_SOLID)
	for y in map.height:
		for x in map.width:
			var p := Vector2i(x, y)
			if map.is_solid(p):
				continue
			var col := COL_FLOOR if map.get_explored(p) > 0 or show_unexplored else COL_UNSEEN
			if map.get_explored(p) == 0:
				col = col.darkened(0.4)
			draw_rect(Rect2(Vector2(x, y) * s, Vector2(s, s)), col)
			for d in 4:
				_draw_edge(p, d, s)
	for e in map.entities:
		var ep := Vector2(int(e.get("x", 0)), int(e.get("y", 0)))
		var col: Color = ENTITY_COLORS.get(str(e.get("type", "")), COL_ENTITY)
		if e.get("props", {}).get("hidden", false):
			col = col.darkened(0.5)
		draw_rect(Rect2(ep * s + Vector2(s, s) * 0.25, Vector2(s, s) * 0.5), col)
	var c := (Vector2(party_pos) + Vector2(0.5, 0.5)) * s
	var f := Vector2(Dir.vec(party_facing))
	var r := Vector2(Dir.vec(Dir.turn_right(party_facing)))
	var pts := PackedVector2Array(
		[c + f * s * 0.45, c - f * s * 0.35 + r * s * 0.35, c - f * s * 0.35 - r * s * 0.35]
	)
	draw_colored_polygon(pts, COL_PARTY)


func _draw_edge(p: Vector2i, d: int, s: float) -> void:
	var e := map.get_edge(p, d)
	var col := Color.TRANSPARENT
	match e:
		DungeonMap.Edge.WALL:
			col = COL_WALL
		DungeonMap.Edge.DOOR, DungeonMap.Edge.DOOR_OPEN:
			col = COL_DOOR
		DungeonMap.Edge.SECRET:
			col = COL_SECRET
		DungeonMap.Edge.GRATE:
			col = COL_GRATE
	if e == DungeonMap.Edge.OPEN and map.is_solid(p + Dir.vec(d)):
		col = COL_WALL
	if col.a == 0.0:
		return
	var c := (Vector2(p) + Vector2(0.5, 0.5)) * s
	var f := Vector2(Dir.vec(d))
	var r := Vector2(Dir.vec(Dir.turn_right(d)))
	var mid := c + f * s * 0.5
	var a := mid - r * s * 0.5
	var b := mid + r * s * 0.5
	if e == DungeonMap.Edge.DOOR_OPEN:
		draw_line(a, a.lerp(b, 0.3), col, 1.0)
		draw_line(b, b.lerp(a, 0.3), col, 1.0)
	else:
		draw_line(a, b, col, 1.0)
