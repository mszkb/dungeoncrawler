class_name DungeonView
extends SubViewportContainer
## Ego-Perspektive (Entscheidung aus SPIKE #5: Hybrid = Low-Res-3D + Billboards).
##
## Renderer-Schnittstelle (auch vom Slice-Prototyp implementiert):
##     set_map(map: DungeonMap)        Geometrie bauen, Biom aus map.biome laden
##     set_biome(theme: BiomeTheme)    Tileset/Atmosphäre wechseln
##     set_view(pos: Vector2i, facing: int)  Kamera sofort setzen (kein Tween)
##     rebuild()                       Geometrie neu bauen (z. B. nach Türwechsel)
##     set_actor(id, cell, texture, size := 0.8) / remove_actor(id) / clear_actors()
##
## Mit follow_game = true hört der View selbst auf den Events-Bus (Standard).
## Die SubViewport-Auflösung entspricht der Control-Größe in Basis-Pixeln
## (Projekt läuft in 480x270, Stretch "viewport") -> echte Low-Res-Pixel.

const CELL := 1.0
const WALL_H := 1.0
const EYE_HEIGHT := 0.5
## Kamera steht leicht hinter der Zellmitte -> Seitenwände der eigenen Zelle sichtbar.
const EYE_BACK := 0.3
const FOV := 60.0
const SPRITE_SIZE := 0.8
const GROUP := &"dungeon_view"
## Standard-Optik pro Entity-Typ, falls die Karte kein `sprite`/`wall_sprite` angibt.
## Verhindert unsichtbare, aber blockierende/benutzbare Objekte (Issue #71).
const DEFAULT_BILLBOARDS := {
	"chest": "res://assets/gfx/deco/common/chest.png",
	"deco": "res://assets/gfx/deco/cellar/barrel.png",
}
const DEFAULT_WALL_SPRITES := {
	"sign": "res://assets/gfx/deco/common/sign.png",
	"lever": "res://assets/gfx/deco/common/lever_up.png",
	"switch": "res://assets/gfx/deco/common/button.png",
}
const DEFAULT_FLOOR_SPRITES := {
	"plate": "res://assets/gfx/deco/common/button.png",
}
const FLOOR_SPRITE_SIZE := 0.6

@export var follow_game: bool = true
@export var palette_enabled: bool = false:
	set = set_palette_enabled
@export var palette_texture: Texture2D = preload("res://assets/palettes/resurrect-64.png")

var map: DungeonMap
var theme_res: BiomeTheme
var view_pos: Vector2i = Vector2i.ZERO
var view_facing: int = Dir.N
## Entity-ID -> gezeichneter Node (Billboard, Wand- oder Boden-Sprite). Für Tests/Debug.
var entity_nodes: Dictionary = {}
## Entity-IDs, deren Sprite nicht geladen werden konnte (Sichtbarkeitscheck, #71).
var missing_sprites: PackedStringArray = PackedStringArray()

var _viewport: SubViewport
var _world: Node3D
var _geometry: Node3D
var _sprites: Node3D  # dynamische Actors (set_actor)
var _entities: Node3D  # Billboards aus Karten-Entities
var _wall_deco: Node3D  # Wand-Sprites aus Karten-Entities
var _camera: Camera3D
var _env: WorldEnvironment
var _materials: Dictionary = {}  # Texture2D -> ShaderMaterial
var _actors: Dictionary = {}  # id -> MeshInstance3D
var _quad_mesh: QuadMesh
var _time := 0.0
var _light_bonus := 0.0

var _surface_shader: Shader = preload("res://assets/shaders/dungeon_surface.gdshader")
var _palette_shader: Shader = preload("res://assets/shaders/palette_quantize.gdshader")


func _ready() -> void:
	add_to_group(GROUP)
	stretch = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_DISABLED
	_viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_viewport.canvas_item_default_texture_filter = (
		Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	)
	add_child(_viewport)
	_world = Node3D.new()
	_world.name = "World"
	_viewport.add_child(_world)
	_geometry = Node3D.new()
	_geometry.name = "Geometry"
	_world.add_child(_geometry)
	_sprites = Node3D.new()
	_sprites.name = "Actors"
	_world.add_child(_sprites)
	_entities = Node3D.new()
	_entities.name = "Entities"
	_world.add_child(_entities)
	_wall_deco = Node3D.new()
	_wall_deco.name = "WallDeco"
	_world.add_child(_wall_deco)
	_camera = Camera3D.new()
	_camera.fov = FOV
	_camera.near = 0.05
	_camera.current = true
	_world.add_child(_camera)
	_env = WorldEnvironment.new()
	_env.environment = Environment.new()
	_env.environment.background_mode = Environment.BG_COLOR
	_world.add_child(_env)
	_quad_mesh = QuadMesh.new()
	_quad_mesh.size = Vector2(1, 1)
	set_palette_enabled(palette_enabled)

	if follow_game:
		Events.map_loaded.connect(set_map)
		Events.player_moved.connect(set_view)
		Events.player_turned.connect(func(f: int) -> void: set_view(view_pos, f))
		Events.edge_changed.connect(func(_c: Vector2i, _d: int, _e: int) -> void: rebuild())
		Events.entity_changed.connect(func(_id: String) -> void: _rebuild_entities())
		Events.light_bonus_changed.connect(set_light_bonus)
		_light_bonus = Game.light_bonus
		if Game.map != null:
			set_map(Game.map)
			set_view(Game.mover.pos, Game.mover.facing)


func _process(delta: float) -> void:
	if theme_res == null or theme_res.flicker <= 0.0:
		return
	_time += delta
	# Fackelflackern in groben Schritten (8 Hz), kein weiches Pulsieren.
	var step := floorf(_time * 8.0)
	var f := (fposmod(sin(step * 12.9898) * 43758.5453, 1.0) - 0.5) * 2.0 * theme_res.flicker
	for mat: ShaderMaterial in _materials.values():
		mat.set_shader_parameter("flicker", f)


# --- Öffentliche Schnittstelle -----------------------------------------------------------


func set_map(m: DungeonMap) -> void:
	map = m
	clear_actors()
	set_biome(BiomeTheme.load_biome(m.biome) if m else null)


func set_biome(t: BiomeTheme) -> void:
	theme_res = t
	_materials.clear()
	if t != null:
		_env.environment.background_color = t.sky_color if not t.has_ceiling else t.fog_color
		_camera.far = t.light_radius + 0.6
	rebuild()


func set_view(pos: Vector2i, facing: int) -> void:
	view_pos = pos
	view_facing = facing
	if _camera == null:
		return
	var fwd := Dir.vec(facing)
	var center := Vector3(pos.x + 0.5, EYE_HEIGHT, pos.y + 0.5) * CELL
	_camera.position = center - Vector3(fwd.x, 0, fwd.y) * EYE_BACK
	_camera.rotation = Vector3(0, -facing * PI / 2.0, 0)
	# Billboards zur Kamera drehen (nur 4 Richtungen -> exakt, ohne Shader).
	for s: Node3D in _sprites.get_children() + _entities.get_children():
		s.rotation.y = _camera.rotation.y


func rebuild() -> void:
	if _geometry == null:
		return
	for c in _geometry.get_children():
		c.queue_free()
	if map == null or theme_res == null:
		return
	var tools: Dictionary = {}  # Texture2D -> SurfaceTool
	for y in map.height:
		for x in map.width:
			var p := Vector2i(x, y)
			if map.is_solid(p):
				continue
			_build_cell(p, tools)
	for tex: Texture2D in tools:
		var st: SurfaceTool = tools[tex]
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = _material_for(tex)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_geometry.add_child(mi)
	_rebuild_entities()
	set_view(view_pos, view_facing)


func set_actor(actor_id: String, cell: Vector2i, texture: Texture2D, size := SPRITE_SIZE) -> void:
	remove_actor(actor_id)
	var mi := _make_billboard(texture, size)
	mi.position = Vector3(cell.x + 0.5, size * 0.5, cell.y + 0.5) * CELL
	mi.rotation.y = _camera.rotation.y if _camera else 0.0
	_sprites.add_child(mi)
	_actors[actor_id] = mi


func remove_actor(actor_id: String) -> void:
	if _actors.has(actor_id):
		_actors[actor_id].queue_free()
		_actors.erase(actor_id)


func clear_actors() -> void:
	for a: Node in _actors.values():
		a.queue_free()
	_actors.clear()


## Licht-Bonus in Tiles: verlängert den hellen Bereich und hebt die Grundhelligkeit.
## Die harte Sichtgrenze (light_radius, 5 Tiles) bleibt unverändert.
func set_light_bonus(bonus: float) -> void:
	_light_bonus = maxf(0.0, bonus)
	for mat: ShaderMaterial in _materials.values():
		_apply_light(mat)


func _apply_light(mat: ShaderMaterial) -> void:
	if theme_res == null:
		return
	var full := minf(theme_res.light_full + _light_bonus, theme_res.light_radius - 0.5)
	mat.set_shader_parameter("light_full", full)
	mat.set_shader_parameter("ambient", clampf(theme_res.ambient + _light_bonus * 0.05, 0.0, 0.5))


## Erste DungeonView im Baum (oder null) – z. B. für Kampf/Zauber-Effekte.
static func find_in(tree: SceneTree) -> DungeonView:
	return tree.get_first_node_in_group(GROUP) as DungeonView


func set_palette_enabled(enabled: bool) -> void:
	palette_enabled = enabled
	if not is_inside_tree():
		return
	if enabled:
		var mat := ShaderMaterial.new()
		mat.shader = _palette_shader
		mat.set_shader_parameter("palette", palette_texture)
		mat.set_shader_parameter("palette_size", palette_texture.get_width())
		material = mat
	else:
		material = null


## Zugriff für Tests/Screenshots.
func get_viewport_texture() -> ViewportTexture:
	return _viewport.get_texture()


# --- Geometrie ------------------------------------------------------------------------------


func _build_cell(p: Vector2i, tools: Dictionary) -> void:
	var t := theme_res
	var cell_type := map.get_cell(p)
	var floor_tex := t.floor_tex
	if cell_type == DungeonMap.Cell.STAIRS_DOWN and t.stairs_down:
		floor_tex = t.stairs_down
	elif cell_type == DungeonMap.Cell.PIT and t.pit:
		floor_tex = t.pit
	if floor_tex:
		_add_floor(_tool(tools, floor_tex), p)
	if t.has_ceiling:
		var ceil_tex := t.ceiling
		if cell_type == DungeonMap.Cell.STAIRS_UP and t.stairs_up:
			ceil_tex = t.stairs_up
		if ceil_tex:
			_add_ceiling(_tool(tools, ceil_tex), p)
	for d in 4:
		var face := map.get_face(p, d)
		var tex: Texture2D = null
		match face:
			DungeonMap.Edge.WALL:
				tex = t.wall_for(p, d)
			DungeonMap.Edge.DOOR:
				tex = t.door
			DungeonMap.Edge.DOOR_OPEN:
				tex = t.door_open
			DungeonMap.Edge.GRATE:
				tex = t.grate
		if tex:
			_add_wall(_tool(tools, tex), p, d, 0.0)


func _tool(tools: Dictionary, tex: Texture2D) -> SurfaceTool:
	if not tools.has(tex):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		tools[tex] = st
	return tools[tex]


## Quad aus vier Ecken in Leserichtung (oben-links, oben-rechts, unten-rechts,
## unten-links) vom Betrachter aus gesehen. Godot: Vorderseite = Uhrzeigersinn.
static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var uvs := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	var verts := [a, b, c, d]
	for i in [0, 1, 2, 0, 2, 3]:
		st.set_uv(uvs[i])
		st.add_vertex(verts[i])


func _add_wall(st: SurfaceTool, p: Vector2i, dir: int, inset: float) -> void:
	var center := Vector2(p.x + 0.5, p.y + 0.5)
	var f := Vector2(Dir.vec(dir))
	var r := Vector2(Dir.vec(Dir.turn_right(dir)))
	var mid := center + f * (0.5 - inset)
	var left := (mid - r * 0.5) * CELL
	var right := (mid + r * 0.5) * CELL
	_quad(
		st,
		Vector3(left.x, WALL_H, left.y),
		Vector3(right.x, WALL_H, right.y),
		Vector3(right.x, 0, right.y),
		Vector3(left.x, 0, left.y)
	)


func _add_floor(st: SurfaceTool, p: Vector2i) -> void:
	var x0 := p.x * CELL
	var z0 := p.y * CELL
	_quad(
		st,
		Vector3(x0, 0, z0),
		Vector3(x0 + CELL, 0, z0),
		Vector3(x0 + CELL, 0, z0 + CELL),
		Vector3(x0, 0, z0 + CELL)
	)


func _add_ceiling(st: SurfaceTool, p: Vector2i) -> void:
	var x0 := p.x * CELL
	var z0 := p.y * CELL
	_quad(
		st,
		Vector3(x0 + CELL, WALL_H, z0),
		Vector3(x0, WALL_H, z0),
		Vector3(x0, WALL_H, z0 + CELL),
		Vector3(x0 + CELL, WALL_H, z0 + CELL)
	)


func _material_for(tex: Texture2D) -> ShaderMaterial:
	if _materials.has(tex):
		return _materials[tex]
	var mat := ShaderMaterial.new()
	mat.shader = _surface_shader
	mat.set_shader_parameter("albedo_tex", tex)
	if theme_res:
		mat.set_shader_parameter("tint", theme_res.tint)
		mat.set_shader_parameter("fog_color", theme_res.fog_color)
		mat.set_shader_parameter("light_radius", theme_res.light_radius)
		mat.set_shader_parameter("light_steps", float(theme_res.light_steps))
		mat.set_shader_parameter("light_curve", theme_res.light_curve)
		_apply_light(mat)
	_materials[tex] = mat
	return mat


# --- Entities / Billboards ------------------------------------------------------------------


func _make_billboard(texture: Texture2D, size: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var aspect := float(texture.get_width()) / maxf(1.0, float(texture.get_height()))
	var q := QuadMesh.new()
	q.size = Vector2(size * aspect, size) * CELL
	mi.mesh = q
	mi.material_override = _material_for(texture)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Welche Optik bekommt eine Entity? Rückgabe {"kind": "billboard"|"wall"|"floor"|"", "path"}.
## Reihenfolge: props.sprite > props.wall_sprite > props.floor_sprite > Typ-Standard.
## Versteckte Entities (props.hidden) und reine Logik-Entities bekommen keine Optik.
static func visual_for(e: Dictionary) -> Dictionary:
	var props: Dictionary = e.get("props", {})
	# hidden: unentdeckt; actor_sprite: wird als dynamischer Actor gezeichnet (Kampf).
	if props.get("hidden", false) or props.has("actor_sprite"):
		return {"kind": "", "path": ""}
	if props.has("sprite"):
		return {"kind": "billboard", "path": str(props["sprite"])}
	if props.has("wall_sprite"):
		return {"kind": "wall", "path": str(props["wall_sprite"])}
	if props.has("floor_sprite"):
		return {"kind": "floor", "path": str(props["floor_sprite"])}
	var t := str(e.get("type", ""))
	if DEFAULT_BILLBOARDS.has(t):
		var path: String = DEFAULT_BILLBOARDS[t]
		if t == "chest" and props.get("opened", false):
			path = "res://assets/gfx/deco/common/chest_open.png"
		return {"kind": "billboard", "path": path}
	if DEFAULT_WALL_SPRITES.has(t) and e.has("facing"):
		return {"kind": "wall", "path": DEFAULT_WALL_SPRITES[t]}
	if DEFAULT_FLOOR_SPRITES.has(t):
		return {"kind": "floor", "path": DEFAULT_FLOOR_SPRITES[t]}
	if props.get("blocks", false):
		# Blockiert, aber ohne Optik: sichtbarer Platzhalter statt unsichtbarer Wand.
		return {"kind": "billboard", "path": "res://assets/gfx/placeholder/barrel.png"}
	return {"kind": "", "path": ""}


## Statische Entities aus der Karte als Billboard (Boden), Wand-Sprite (vor der Wand an
## Seite "facing") oder Boden-Sprite (flach, z. B. Druckplatte). Siehe visual_for().
func _rebuild_entities() -> void:
	if _entities == null:
		return
	for c in _entities.get_children() + _wall_deco.get_children():
		c.queue_free()
	entity_nodes.clear()
	missing_sprites.clear()
	if map == null:
		return
	for e in map.entities:
		var vis := visual_for(e)
		if vis["kind"] == "":
			continue
		var eid := str(e.get("id", ""))
		var tex: Texture2D = null
		if ResourceLoader.exists(vis["path"]):
			tex = load(vis["path"]) as Texture2D
		if tex == null:
			missing_sprites.append(eid)
			push_warning("DungeonView: Sprite fehlt für Entity '%s': %s" % [eid, vis["path"]])
			continue
		var props: Dictionary = e.get("props", {})
		var cell := Vector2i(int(e.get("x", 0)), int(e.get("y", 0)))
		var node: Node3D
		match vis["kind"]:
			"billboard":
				var size := float(props.get("sprite_size", SPRITE_SIZE))
				node = _make_billboard(tex, size)
				node.position = Vector3(cell.x + 0.5, size * 0.5, cell.y + 0.5) * CELL
				node.rotation.y = _camera.rotation.y
				_entities.add_child(node)
			"wall":
				node = _make_flat(tex, cell, int(e.get("facing", Dir.N)), false)
				_wall_deco.add_child(node)
			"floor":
				node = _make_flat(tex, cell, Dir.N, true)
				_wall_deco.add_child(node)
		node.name = "E_" + eid.validate_node_name()
		entity_nodes[eid] = node


func _make_flat(tex: Texture2D, cell: Vector2i, dir: int, on_floor: bool) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if on_floor:
		var h := FLOOR_SPRITE_SIZE * 0.5
		var cx := (cell.x + 0.5) * CELL
		var cz := (cell.y + 0.5) * CELL
		var y := 0.01
		_quad(
			st,
			Vector3(cx - h, y, cz - h),
			Vector3(cx + h, y, cz - h),
			Vector3(cx + h, y, cz + h),
			Vector3(cx - h, y, cz + h)
		)
	else:
		_add_wall(st, cell, dir, 0.01)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _material_for(tex)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
