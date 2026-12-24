class_name CombatTargetView
extends Control
## Anzeige der Zielwahl: Das gewählte Ziel hat einen goldenen Umriss, Pfeil und Namen am
## Kopf. Wen der Befehl sonst noch trifft (Gruppe, Reihe), hat auch einen Umriss. Gegner,
## die der Befehl nicht erreicht, sind abgedunkelt.

const OUTLINE := preload("res://assets/shaders/target_outline.gdshader")
const LINE_PX := 2.0
const OUT_OF_REACH := Color(0.3, 0.3, 0.36)
const BAR_OUT_OF_REACH := Color(1.0, 1.0, 1.0, 0.3)
const ARROW := 7.0

var _marker := Polygon2D.new()
var _name := Label.new()
var _view: Rect2
var _line_h := 12.0


func _init(view: Rect2, line_h: float) -> void:
	_view = view
	_line_h = line_h
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marker.polygon = PackedVector2Array([Vector2(-5, -7), Vector2(6, -7), Vector2(0, -1)])
	_marker.color = CombatUI.C_GOLD
	add_child(_marker)
	_name.add_theme_color_override("font_color", CombatUI.C_GOLD)
	_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_name)
	CombatUiWidgets.outline([_name], CombatUI.C_DARK)
	_name.add_theme_constant_override("outline_size", 7)
	visible = false


## `nodes`: Gegner-Knoten der Kampf-UI, `reachable`/`hit`: Ids der wählbaren/getroffenen.
func show_target(target: CombatUnit, nodes: Dictionary, reachable: Array, hit: Array) -> void:
	for id: String in nodes:
		var n: Dictionary = nodes[id]
		var root: CombatEnemy = n["root"]
		var picked := id in hit
		var near := id in reachable
		var col: Color = n["color"]
		if picked:
			col = n["tint"]
		elif not near:
			col *= OUT_OF_REACH
		root.sprite.modulate = Color(col, 1.0)
		root.sprite.material = _outline(root) if picked else null
		(n["bar"].get_parent() as Control).modulate = Color.WHITE if near else BAR_OUT_OF_REACH
	visible = target != null and nodes.has(target.id)
	if not visible:
		return
	_name.text = target.display_name
	_name.size = _name.get_minimum_size()
	var head: Vector2 = _view.position + (nodes[target.id]["root"] as CombatEnemy).head()
	# Bei Riesen reicht der Kopf bis oben: Name und Pfeil bleiben unter der Kopfzeile
	head.y = maxf(head.y, _view.position.y + 2.0 * _line_h + ARROW)
	_marker.position = head.floor()
	var x := head.x - _name.size.x / 2.0
	x = clampf(x, _view.position.x + 2.0, _view.end.x - _name.size.x - 2.0)
	_name.position = Vector2(x, head.y - ARROW - _name.size.y).floor()


## Zielwahl vorbei: alle Gegner wieder normal.
func clear(nodes: Dictionary) -> void:
	visible = false
	for n: Dictionary in nodes.values():
		if is_instance_valid(n["root"]):
			n["sprite"].modulate = n["color"]
			n["sprite"].material = null
			(n["bar"].get_parent() as Control).modulate = Color.WHITE


## Gleich dicker Strich, egal wie groß der Gegner gezeichnet ist.
static func _outline(root: CombatEnemy) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = OUTLINE
	mat.set_shader_parameter("line", CombatUI.C_GOLD)
	mat.set_shader_parameter("width", LINE_PX * root.sprite.texture.get_height() / root.size.y)
	return mat


## Zielliste für das Menü: alle Lebenden von links nach rechts, nicht erreichbare gesperrt.
static func menu_items(
	units: Array, targets: Array, current: CombatUnit, room: int, too_far: Callable
) -> Array:
	var out: Array[Dictionary] = []
	for u: CombatUnit in units:
		var ok := u in targets
		var text := u.display_name
		if not ok and too_far.call(u):
			text += " (fern)"
		out.append({"text": text, "action": "target", "id": u.id, "enabled": ok})
	# Mehr Ziele als Zeilen: das gewählte bleibt sichtbar
	var first := clampi(units.find(current) - room + 1, 0, maxi(0, out.size() - room))
	return out.slice(first, first + room)
