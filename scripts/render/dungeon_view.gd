# gdlint: disable=max-file-lines
# (nur Testzweig: vor einer Übernahme wandert die Fernsicht in eine eigene Datei)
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
## (Projekt läuft in 640×360, Stretch "viewport") -> echte Low-Res-Pixel.
##
## Offene Optik (Wald, Wizardry-7-Stil): setzt das Biom `wall_sprites`, werden massive
## Zellen am Rand offener Felder zu freigestellten Billboards (Bäume, Dickicht) statt
## Wandwürfeln; dazu Bodenvarianten, Deko-Billboards und ein Panorama hinter allem
## (BiomeTheme, Gruppe „Offene Optik“). Gangbarkeit/Kollision ändern sich nicht.

const CELL := 1.0
const WALL_H := 1.0
const EYE_HEIGHT := 0.5
## Kamera steht leicht hinter der Zellmitte -> Seitenwände der eigenen Zelle sichtbar.
const EYE_BACK := 0.3
const FOV := 60.0
const SPRITE_SIZE := 0.8
## Monster-Sprites: Bildgröße = Körpergröße (#80); 96 px (Mensch) entsprechen SPRITE_SIZE.
const MONSTER_DIR := "res://assets/gfx/monsters/"
const MONSTER_REF_PX := 96.0
## Unter einer Decke nicht höher als der Raum.
const MONSTER_MAX_INDOOR := 0.96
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
## Boden-Overlays bei Wetter (#77)
const PUDDLES_TEX := "res://assets/gfx/weather/puddles.png"
const SNOW_TEX := "res://assets/gfx/weather/snow_cover.png"
## Wasser-Platzhalter (#81), bis die Assets-Session eigene Texturen liefert
const WATER_TEX := "res://assets/gfx/placeholder/water.png"
const WATER_SHALLOW_TEX := "res://assets/gfx/placeholder/water_shallow.png"

## Senkrechter Blickwinkel. Eine niedrigere Ansicht nimmt entsprechend weniger, damit
## sie nur beschnitten wird und die Sprites ihren Maßstab behalten (`fov_for_height`).
@export var fov := FOV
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
var _open: Node3D  # offene Optik: Baum-/Deko-Billboards
var _backdrop: MeshInstance3D  # offene Optik: Panorama vor der fernen Clip-Ebene
var _clutter_by_cell: Dictionary = {}  # Vector2i -> Array[Node3D] (Boden-Clutter)
## Tageszeit-Werte (World.atmosphere(), #76); leer = Biom-Werte unverändert.
var _atmo: Dictionary = {}
var _camera: Camera3D
var _env: WorldEnvironment
var _materials: Dictionary = {}  # Texture2D -> ShaderMaterial
var _actors: Dictionary = {}  # id -> MeshInstance3D
var _far := FarTrees.new()  # Umrisse jenseits der Sichtweite (Test)
var _thicket := OpenThicket.new()  # Unterholz und Dickicht auf Kanten (#87)
var _quad_mesh: QuadMesh
var _time := 0.0
var _light_bonus := 0.0

var _surface_shader: Shader = preload("res://assets/shaders/dungeon_surface.gdshader")
var _palette_shader: Shader = preload("res://assets/shaders/palette_quantize.gdshader")
var _backdrop_shader: Shader = preload("res://assets/shaders/backdrop_panorama.gdshader")
var _open_floor_shader: Shader = preload("res://assets/shaders/open_floor.gdshader")
var _water_shader: Shader = preload("res://assets/shaders/water.gdshader")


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
	_open = Node3D.new()
	_open.name = "OpenSprites"
	_world.add_child(_open)
	_camera = Camera3D.new()
	_camera.fov = fov
	_camera.near = 0.05
	_camera.current = true
	_world.add_child(_camera)
	_backdrop = MeshInstance3D.new()
	_backdrop.name = "Backdrop"
	_backdrop.mesh = QuadMesh.new()
	_backdrop.visible = false
	_backdrop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_camera.add_child(_backdrop)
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
		Events.world_time_changed.connect(func(_m: int, _p: String) -> void: apply_atmosphere())
		Events.weather_changed.connect(func(_o: String, _n: String) -> void: apply_atmosphere())
		Events.sight_limit_changed.connect(func(_t: float) -> void: set_light_bonus(_light_bonus))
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
	_atmo = _world_atmosphere()
	if t != null:
		_env.environment.background_color = t.sky_color if not t.has_ceiling else _fog()
		_camera.far = t.light_radius + 0.6
	_setup_backdrop()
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
	for s: Node3D in _sprites.get_children() + _entities.get_children() + _open.get_children():
		s.rotation.y = _camera.rotation.y
	_update_clutter_visibility()
	_thicket.update(view_pos, view_facing)
	_far.update(view_pos, view_facing)
	_update_backdrop()


func rebuild() -> void:
	if _geometry == null:
		return
	for c in _geometry.get_children():
		c.queue_free()
	for c in _open.get_children():
		_open.remove_child(c)  # sofort weg, damit die neuen Billboards ihre Namen bekommen
		c.queue_free()
	if map == null or theme_res == null:
		return
	var tools: Dictionary = {}  # Texture2D oder &"water_deep"/&"water_shallow" -> SurfaceTool
	for y in map.height:
		for x in map.width:
			var p := Vector2i(x, y)
			if not map.is_solid(p):
				_build_cell(p, tools)
	InteriorSupports.build(self, tools, _open)
	var tree_cells: Array[Vector2i] = []
	if theme_res.uses_wall_sprites():
		tree_cells = open_edge_cells()
		# Boden läuft unter und hinter den Bäumen bis zur Sichtgrenze weiter (#87)
		for c in OpenThicket.ground_cells(map, ceili(theme_res.light_radius) + 1):
			var ft := theme_res.floor_for(c)
			if ft:
				_add_floor(_tool(tools, ft), c)
	_build_shores(tools, tree_cells)
	var blend_base: Texture2D = (
		theme_res.floor_variants[0] if theme_res.uses_floor_blend() else null
	)
	for key: Variant in tools:
		var st: SurfaceTool = tools[key]
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		if key is StringName:
			mi.material_override = _water_material(key)
		else:
			mi.material_override = (
				_open_floor_material() if key == blend_base else _material_for(key)
			)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_geometry.add_child(mi)
	_clutter_by_cell.clear()
	_thicket.clear()
	if theme_res.uses_wall_sprites():
		_build_open_sprites()
	if not theme_res.clutter_sprites.is_empty():
		_build_clutter()
	if not theme_res.water_clutter.is_empty():
		_build_water_clutter()
	_rebuild_entities()
	set_view(view_pos, view_facing)


func set_actor(actor_id: String, cell: Vector2i, texture: Texture2D, size := SPRITE_SIZE) -> void:
	remove_actor(actor_id)
	var mi := _make_billboard(texture, size)
	mi.position = Vector3(cell.x + 0.5, size * 0.5, cell.y + 0.5) * CELL
	mi.rotation.y = _camera.rotation.y if _camera else 0.0
	_sprites.add_child(mi)
	_actors[actor_id] = mi


## Höhe eines Billboards in Zellen: `sprite_size` der Karte, sonst bei Monstern nach
## Bildhöhe, sonst SPRITE_SIZE.
func sprite_size_for(tex: Texture2D, props: Dictionary) -> float:
	if props.has("sprite_size"):
		return float(props["sprite_size"])
	if tex == null or not tex.resource_path.begins_with(MONSTER_DIR):
		return SPRITE_SIZE
	var size := SPRITE_SIZE * tex.get_height() / MONSTER_REF_PX
	if theme_res == null or theme_res.has_ceiling:
		size = minf(size, MONSTER_MAX_INDOOR)
	return size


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
	var light_mul := float(_atmo.get("light_scale", 1.0))
	# Im Dunkeln ohne Fackel kleinere Sichtweite (Survival), das Licht fällt sofort ab
	var radius := minf(theme_res.light_radius, Game.sight_limit if follow_game else 5.0)
	var full := minf(theme_res.light_full * light_mul + _light_bonus, radius - 0.5)
	if radius < theme_res.light_radius:
		full = minf(full, radius * 0.25)
	mat.set_shader_parameter("light_radius", radius)
	mat.set_shader_parameter("light_full", full)
	mat.set_shader_parameter("mist_far", 0.7 if theme_res.far_mist > 0 else 0.0)
	mat.set_shader_parameter("mist", far_colors()[1])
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
	var floor_tex := t.floor_for(p)
	if map.is_water(p):
		floor_tex = null
		var key := &"water_deep" if cell_type == DungeonMap.Cell.WATER_DEEP else &"water_shallow"
		_add_water(_tool(tools, key), p)
	elif cell_type == DungeonMap.Cell.STAIRS_DOWN and t.stairs_down:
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
				# Offene Optik: zur massiven Zelle hin keine Wand, dort stehen Bäume
				# (und zwischen offenen Feldern Dickicht, siehe OpenThicket)
				if t.uses_wall_sprites():
					if map.is_solid(p + Dir.vec(d)) or not t.thicket_sprites.is_empty():
						continue
				tex = t.wall_for(p, d)
			DungeonMap.Edge.DOOR:
				tex = t.door
			DungeonMap.Edge.DOOR_OPEN:
				tex = t.door_open
			DungeonMap.Edge.GRATE:
				tex = t.grate
		if tex:
			_add_wall(_tool(tools, tex), p, d, 0.0)


func _tool(tools: Dictionary, tex: Variant) -> SurfaceTool:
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


## Wasserfeld: Quad wie Boden (Ufersaum rechnet der Shader aus der Wassermaske).
func _add_water(st: SurfaceTool, p: Vector2i) -> void:
	_add_floor(st, p)


## Ufer-Overlays (#81): Streifen auf Landfeldern an Wasserkanten, Ecken bei nur
## diagonalem Wasser. Auch unter Bäumen (tree_cells), damit das Ufer durchläuft.
func _build_shores(tools: Dictionary, tree_cells: Array[Vector2i]) -> void:
	var t := theme_res
	if t.shore_edge == null and t.shore_corner == null:
		return
	var cells: Array[Vector2i] = tree_cells.duplicate()
	for y in map.height:
		for x in map.width:
			var p := Vector2i(x, y)
			if not map.is_solid(p) and not map.is_water(p):
				cells.append(p)
	for p in cells:
		for d in 4:
			var wet := map.is_water(p + Dir.vec(d))
			if wet and t.shore_edge:
				_add_overlay(_tool(tools, t.shore_edge), p, d, Vector2(1.0, 0.25))
			# Ecke zwischen d und d+1 (im Uhrzeigersinn): N/O, O/S, S/W, W/N
			var d2 := (d + 1) % 4
			var diag := p + Dir.vec(d) + Dir.vec(d2)
			if t.shore_corner and map.is_water(diag):
				if not wet and not map.is_water(p + Dir.vec(d2)):
					# Ecke oben rechts im N-Bezug = Drehung (d+1) der Textur „oben links“
					_add_overlay(_tool(tools, t.shore_corner), p, d2, Vector2(0.25, 0.25))


## Flaches Overlay knapp über dem Boden in Zelle p. Bezug „Norden“: Textur oben an der
## N-Kante, links an der W-Kante, Größe `size` (Zellanteile); dann um d·90° gedreht.
func _add_overlay(st: SurfaceTool, p: Vector2i, d: int, size: Vector2) -> void:
	const LIFT := 0.004
	var pts: Array[Vector3] = []
	for k: Vector2 in [Vector2(0, 0), Vector2(size.x, 0), size, Vector2(0, size.y)]:
		var r := k
		match d:
			Dir.E:
				r = Vector2(1.0 - k.y, k.x)
			Dir.S:
				r = Vector2(1.0 - k.x, 1.0 - k.y)
			Dir.W:
				r = Vector2(k.y, 1.0 - k.x)
		pts.append(Vector3(p.x + r.x, LIFT, p.y + r.y) * CELL)
	_quad(st, pts[0], pts[1], pts[2], pts[3])


## Schilf/Steine im Wasser an Landkanten (Seed je Zelle), Party-Zelle ausgeblendet.
func _build_water_clutter() -> void:
	var t := theme_res
	var per := t.water_clutter_per_cell
	for y in map.height:
		for x in map.width:
			var p := Vector2i(x, y)
			if not map.is_water(p):
				continue
			var land: Array[int] = []
			for d in 4:
				if not map.is_water(p + Dir.vec(d)):
					land.append(d)
			if land.is_empty():
				continue
			var n := BiomeTheme.cell_hash(p, 61) % (per + 1)
			var nodes: Array[Node3D] = []
			for i in n:
				var h := BiomeTheme.cell_hash(p, 67 + i * 11)
				var tex: Texture2D = t.water_clutter[h % t.water_clutter.size()]
				var toward := Vector2(Dir.vec(land[(h / 5) % land.size()])) * 0.32
				var along := (float((h / 13) % 1000) / 999.0 - 0.5) * 0.7
				var off := toward + Vector2(-toward.y, toward.x).normalized() * along
				var node := _make_open_billboard(tex, t.clutter_size)
				node.position = Vector3(p.x + 0.5 + off.x, 0.0, p.y + 0.5 + off.y) * CELL
				node.name = "WaterClutter_%d_%d_%d" % [p.x, p.y, i]
				_open.add_child(node)
				nodes.append(node)
			if not nodes.is_empty():
				var prev: Array = _clutter_by_cell.get(p, [])
				prev.append_array(nodes)
				_clutter_by_cell[p] = prev


## Wassermaske der Karte: 1 Texel je Zelle, weiß = Wasser (für den Ufersaum im Shader).
func _water_mask() -> ImageTexture:
	var img := Image.create(maxi(1, map.width), maxi(1, map.height), false, Image.FORMAT_L8)
	for y in map.height:
		for x in map.width:
			if map.is_water(Vector2i(x, y)):
				img.set_pixel(x, y, Color.WHITE)
	return ImageTexture.create_from_image(img)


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
		mat.set_shader_parameter("tint", _tint())
		mat.set_shader_parameter("fog_color", _fog())
		mat.set_shader_parameter("light_radius", theme_res.light_radius)
		mat.set_shader_parameter("light_steps", float(theme_res.light_steps))
		mat.set_shader_parameter("light_curve", theme_res.light_curve)
		_apply_light(mat)
	_materials[tex] = mat
	return mat


# --- Offene Optik (Wald) ---------------------------------------------------------------------


## Massive Zellen, die an ein offenes Feld grenzen (auch diagonal, auch außerhalb der
## Karte) – dort stehen die Wand-Sprites. Sortiert für deterministische Reihenfolge.
func open_edge_cells() -> Array[Vector2i]:
	return OpenThicket.edge_cells(map)


func _build_open_sprites() -> void:
	var t := theme_res
	for cell in open_edge_cells():
		var count := 2 if BiomeTheme.cell_hash(cell, 3) % 3 == 0 else 1
		for i in count:
			var hh := BiomeTheme.cell_hash(cell, 11 + i * 5)
			var tex: Texture2D = t.wall_sprites[hh % t.wall_sprites.size()]
			var jx := (float(hh % 1000) / 999.0 - 0.5) * 2.0 * t.wall_sprite_jitter
			var jz := (float((hh / 1000) % 1000) / 999.0 - 0.5) * 2.0 * t.wall_sprite_jitter
			var factor := 1.0 if i == 0 else 0.8
			var node := _make_open_billboard(tex, t.wall_sprite_width * factor)
			node.position = Vector3(cell.x + 0.5 + jx, 0.0, cell.y + 0.5 + jz) * CELL
			node.name = "Tree_%d_%d_%d" % [cell.x, cell.y, i]
			_open.add_child(node)
	if not t.deco_sprites.is_empty():
		_build_open_deco()
	if not t.thicket_sprites.is_empty():
		_thicket.build(self, _open)
	if t.far_trees > 0.0:
		_far.build(self, _open)


## Deko am Rand offener Felder (Richtung einer massiven Nachbarzelle), verdeckt Kanten.
func _build_open_deco() -> void:
	var t := theme_res
	for y in map.height:
		for x in map.width:
			var p := Vector2i(x, y)
			if map.is_solid(p) or map.is_water(p):
				continue
			var h := BiomeTheme.cell_hash(p, 23)
			if float(h % 100) / 100.0 >= t.deco_chance:
				continue
			for k in 4:
				var d := (h + k) % 4
				if not map.is_solid(p + Dir.vec(d)):
					continue
				var tex: Texture2D = t.deco_sprites[(h / 7) % t.deco_sprites.size()]
				var v := Vector2(Dir.vec(d)) * 0.38
				var node := _make_open_billboard(tex, t.deco_size)
				node.position = Vector3(p.x + 0.5 + v.x, 0.0, p.y + 0.5 + v.y) * CELL
				node.name = "Deco_%d_%d" % [p.x, p.y]
				_open.add_child(node)
				break


## Boden-Clutter: 0..clutter_per_cell kleine Billboards je offenem Feld, Position und
## Motiv per Zell-Seed. In der Zelle der Party ausgeblendet (sonst riesig vor der Kamera),
## Felder mit Entities bleiben frei.
func _build_clutter() -> void:
	var t := theme_res
	var per := t.clutter_per_cell
	if per <= 0:
		return
	# Felder mit Objekten (Feuer, Truhe, Schild, NPC …) bleiben frei, damit sie lesbar sind
	var occupied := {}
	for e in map.entities:
		occupied[Vector2i(int(e.get("x", -1)), int(e.get("y", -1)))] = true
	for y in map.height:
		for x in map.width:
			var p := Vector2i(x, y)
			if map.is_solid(p) or occupied.has(p) or map.is_water(p):
				continue
			var n := BiomeTheme.cell_hash(p, 41) % (per + 1)
			var nodes: Array[Node3D] = []
			for i in n:
				var h := BiomeTheme.cell_hash(p, 53 + i * 7)
				var tex: Texture2D = t.clutter_sprites[h % t.clutter_sprites.size()]
				var ox := (float((h / 7) % 1000) / 999.0 - 0.5) * 0.8
				var oz := (float((h / 7000) % 1000) / 999.0 - 0.5) * 0.8
				var node := _make_open_billboard(tex, t.clutter_size)
				node.position = Vector3(p.x + 0.5 + ox, 0.0, p.y + 0.5 + oz) * CELL
				node.name = "Clutter_%d_%d_%d" % [p.x, p.y, i]
				_open.add_child(node)
				nodes.append(node)
			if not nodes.is_empty():
				_clutter_by_cell[p] = nodes
	_update_clutter_visibility()


func _update_clutter_visibility() -> void:
	for cell: Vector2i in _clutter_by_cell:
		for node: Node3D in _clutter_by_cell[cell]:
			node.visible = cell != view_pos


## Billboard mit Anker unten mittig, Breite `width` Zellen (Höhe nach Seitenverhältnis).
func _make_open_billboard(tex: Texture2D, width: float) -> MeshInstance3D:
	var aspect := float(tex.get_height()) / maxf(1.0, float(tex.get_width()))
	var q := QuadMesh.new()
	q.size = Vector2(width, width * aspect) * CELL
	q.center_offset = Vector3(0, width * aspect * 0.5 * CELL, 0)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = _material_for(tex)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.rotation.y = _camera.rotation.y if _camera else 0.0
	return mi


## Überblendeter Boden (Basis + bis zu drei Varianten in Flecken), ein Material für alle
## normalen Bodenfelder; liegt in _materials, damit Licht-Bonus/Flackern mitlaufen.
func _open_floor_material() -> ShaderMaterial:
	const KEY := &"open_floor"
	if _materials.has(KEY):
		return _materials[KEY]
	var t := theme_res
	var mat := ShaderMaterial.new()
	mat.shader = _open_floor_shader
	var names := ["base_tex", "var1_tex", "var2_tex", "var3_tex"]
	for i in mini(4, t.floor_variants.size()):
		mat.set_shader_parameter(names[i], t.floor_variants[i])
	var cov := t.floor_coverage
	for i in 3:
		if i + 1 >= t.floor_variants.size():
			cov[i] = 0.0
	mat.set_shader_parameter("coverage", cov)
	mat.set_shader_parameter("blend_scale", t.floor_blend_scale)
	mat.set_shader_parameter("tint", _tint())
	mat.set_shader_parameter("fog_color", _fog())
	mat.set_shader_parameter("light_radius", t.light_radius)
	mat.set_shader_parameter("light_steps", float(t.light_steps))
	mat.set_shader_parameter("light_curve", t.light_curve)
	_apply_light(mat)
	_materials[KEY] = mat
	_apply_floor_weather(mat)
	return mat


## Wasser-Material (tief/flach), in _materials, damit Licht/Tageszeit mitlaufen.
func _water_material(key: StringName) -> ShaderMaterial:
	if _materials.has(key):
		return _materials[key]
	var t := theme_res
	var shallow := key == &"water_shallow"
	var tex: Texture2D = t.water_shallow_tex if shallow else t.water_tex
	if tex == null:
		tex = load(WATER_SHALLOW_TEX if shallow else WATER_TEX)
	var mat := ShaderMaterial.new()
	mat.shader = _water_shader
	mat.set_shader_parameter("water_tex", tex)
	var tex2: Texture2D = t.water_tex_2 if (t.water_tex_2 and not shallow) else tex
	mat.set_shader_parameter("water_tex_2", tex2)
	# Raster in Texelgröße (Platzhalter 64 px, Assets 128 px je Zelle)
	mat.set_shader_parameter("pixel_steps", float(tex.get_width()))
	mat.set_shader_parameter("water_mask", _water_mask())
	mat.set_shader_parameter("map_size", Vector2(map.width, map.height))
	mat.set_shader_parameter("wobble", t.shore_wobble)
	mat.set_shader_parameter("bank_tex", t.floor_for(Vector2i.ZERO))
	var ground := t.floor_for(Vector2i.ZERO)
	if shallow and ground:
		mat.set_shader_parameter("ground_tex", ground)
		mat.set_shader_parameter("ground_mix", t.shallow_ground_mix)
	mat.set_shader_parameter("sky_reflect", t.water_reflect * (0.6 if shallow else 1.0))
	mat.set_shader_parameter("tint", _tint())
	mat.set_shader_parameter("fog_color", _fog())
	mat.set_shader_parameter("light_radius", t.light_radius)
	mat.set_shader_parameter("light_steps", float(t.light_steps))
	mat.set_shader_parameter("light_curve", t.light_curve)
	_apply_light(mat)
	_materials[key] = mat
	_apply_water_weather(mat)
	return mat


## Spiegelung der aktuellen Himmelsfarbe, Regentropfen bei Nässe.
func _apply_water_weather(mat: ShaderMaterial) -> void:
	var sky: Color = _atmo.get("sky_bottom", theme_res.sky_color)
	mat.set_shader_parameter("sky_color", sky)
	mat.set_shader_parameter("rain", float(_atmo.get("wet", 0.0)))


func _setup_backdrop() -> void:
	var t := theme_res
	if t == null or t.backdrop == null:
		_backdrop.visible = false
		return
	var mat := ShaderMaterial.new()
	mat.shader = _backdrop_shader
	mat.set_shader_parameter("panorama", t.backdrop)
	mat.set_shader_parameter("tex_size", Vector2(t.backdrop.get_size()))
	mat.set_shader_parameter("scale", float(t.backdrop_scale))
	mat.set_shader_parameter("bottom_offset", float(t.backdrop_offset))
	mat.set_shader_parameter("haze", t.backdrop_haze)
	mat.set_shader_parameter("silhouette_mode", t.far_silhouette)
	mat.set_shader_parameter("mist_px", float(t.far_mist))
	mat.set_shader_parameter("sky_color", t.sky_color)
	mat.set_shader_parameter("sky_top", t.sky_color)
	mat.set_shader_parameter("ground_color", t.fog_color)
	mat.set_shader_parameter("tint", t.tint)
	mat.set_shader_parameter("has_clouds", t.clouds != null)
	if t.clouds:
		mat.set_shader_parameter("clouds_tex", t.clouds)
		mat.set_shader_parameter("clouds_size", Vector2(t.clouds.get_size()))
	_backdrop.material_override = mat
	_backdrop.visible = true
	_update_backdrop()
	_apply_backdrop_atmosphere()


## Panorama vor die ferne Clip-Ebene legen, Größe = Sichtfeld, Versatz = Blickrichtung.
func _update_backdrop() -> void:
	if _backdrop == null or not _backdrop.visible:
		return
	var vp := Vector2(_viewport.size) if _viewport.size.x > 0 else size
	vp = vp.max(Vector2.ONE)
	var d := _camera.far - 0.05
	var h := 2.0 * d * tan(deg_to_rad(fov) * 0.5)
	(_backdrop.mesh as QuadMesh).size = Vector2(h * vp.x / vp.y, h)
	_backdrop.position = Vector3(0, 0, -d)
	var mat := _backdrop.material_override as ShaderMaterial
	mat.set_shader_parameter("view_px", vp)
	mat.set_shader_parameter("offset", float(posmod(view_facing, 4)))


# --- Tageszeit (#76) --------------------------------------------------------------------------


## Werte der Tageszeit aus World (nur für Biome mit day_night), sonst leer.
func _world_atmosphere() -> Dictionary:
	if theme_res == null or not theme_res.day_night:
		return {}
	var world := get_node_or_null("/root/World")
	if world == null:
		return {}
	var atmo: Dictionary = world.call("atmosphere")
	return with_weather(atmo, world.call("weather_data"))


## Wetter (#77) in die Tageszeit-Werte einrechnen: Abdunklung, Nebel zur Wetterfarbe,
## Himmel zur Wetterfarbe, Boden nass/Pfützen/Schnee (für open_floor).
static func with_weather(atmo: Dictionary, w: Dictionary) -> Dictionary:
	if atmo.is_empty() or w.is_empty():
		return atmo
	var out := atmo.duplicate()
	var dark := 1.0 - float(w.get("darken", 0.0))
	var mul := Color(dark, dark, dark)
	out["tint"] = (atmo.get("tint", Color.WHITE) as Color) * mul
	out["backdrop_tint"] = (atmo.get("backdrop_tint", Color.WHITE) as Color) * mul
	var mix := float(w.get("fog_mix", 0.0))
	if mix > 0.0:
		var wc := Color(str(w.get("fog_color", "#808080")))
		# Wetterfarbe bei Tag; nachts bleibt es dunkel (mit der Helligkeit der Tageszeit)
		var lum := clampf((atmo.get("tint", Color.WHITE) as Color).get_luminance(), 0.15, 1.0)
		wc = wc * Color(lum, lum, lum)
		for key in ["fog", "sky_top", "sky_bottom"]:
			if atmo.has(key):
				out[key] = (atmo[key] as Color).lerp(wc, mix)
	out["wet"] = float(w.get("wet", 0.0))
	out["puddles"] = float(w.get("puddles", 0.0))
	out["snow"] = float(w.get("snow", 0.0))
	return out


func _fog() -> Color:
	return _atmo.get("fog", theme_res.fog_color if theme_res else Color.BLACK)


## Farben der Ferne: [Silhouette, Nebel], aus Himmel und Nebel der Tageszeit.
func far_colors() -> Array[Color]:
	var sky: Color = _atmo.get("sky_bottom", theme_res.sky_color)
	var fog := _fog()
	var dark := fog.lerp(Color(0.05, 0.09, 0.15), 0.55)
	return [dark, fog.lerp(sky, 0.4)]


func _tint() -> Color:
	var base := theme_res.tint if theme_res else Color.WHITE
	return base * (_atmo.get("tint", Color.WHITE) as Color)


## Tageszeit neu anwenden: Licht, Nebel, Tönung aller Materialien und der Himmel.
## Sofort (kein Tween); bei 2 Spielminuten pro Schritt wirkt der Wechsel weich.
func apply_atmosphere() -> void:
	if theme_res == null:
		return
	_atmo = _world_atmosphere()
	for mat: ShaderMaterial in _materials.values():
		mat.set_shader_parameter(
			"tint", _tint() * (mat.get_meta(&"tint_mul", Color.WHITE) as Color)
		)
		mat.set_shader_parameter("fog_color", _fog())
		_apply_light(mat)
	if _materials.has(&"open_floor"):
		_apply_floor_weather(_materials[&"open_floor"])
	for key: StringName in [&"water_deep", &"water_shallow"]:
		if _materials.has(key):
			_apply_water_weather(_materials[key])
	_apply_backdrop_atmosphere()


## Boden bei Wetter: nass (dunkler), Pfützen-Flecken, Schnee-Flecken (open_floor.gdshader).
func _apply_floor_weather(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("wet", float(_atmo.get("wet", 0.0)))
	var puddles := float(_atmo.get("puddles", 0.0))
	var snow := float(_atmo.get("snow", 0.0))
	mat.set_shader_parameter("puddle_amount", puddles)
	mat.set_shader_parameter("snow_amount", snow)
	if puddles > 0.0 and ResourceLoader.exists(PUDDLES_TEX):
		mat.set_shader_parameter("puddle_tex", load(PUDDLES_TEX))
	if snow > 0.0 and ResourceLoader.exists(SNOW_TEX):
		mat.set_shader_parameter("snow_tex", load(SNOW_TEX))


func _apply_backdrop_atmosphere() -> void:
	if _backdrop == null or not _backdrop.visible:
		return
	var mat := _backdrop.material_override as ShaderMaterial
	var t := theme_res
	if _atmo.is_empty():
		return
	mat.set_shader_parameter("sky_top", _atmo.get("sky_top", t.sky_color))
	mat.set_shader_parameter("sky_color", _atmo.get("sky_bottom", t.sky_color))
	mat.set_shader_parameter("ground_color", _fog())
	var bt := t.tint * (_atmo.get("backdrop_tint", Color.WHITE) as Color)
	mat.set_shader_parameter("tint", bt)
	mat.set_shader_parameter("silhouette", far_colors()[0])
	mat.set_shader_parameter("mist", far_colors()[1])
	# Wolken: Mischung aus Panorama-Tönung und Himmel unten (nachts dunkel, abends warm)
	var sky_bottom: Color = _atmo.get("sky_bottom", t.sky_color)
	mat.set_shader_parameter("clouds_tint", bt.lerp(sky_bottom.lightened(0.3), 0.35))
	var stars := float(_atmo.get("stars", 0.0))
	mat.set_shader_parameter("stars", stars)
	mat.set_shader_parameter("moon_alpha", clampf(stars * 1.2, 0.0, 1.0))
	# Mond wandert über die Nacht von Osten nach Westen (Panorama-Raum: N=0, O=0.25 …)
	var world := get_node_or_null("/root/World")
	var hour := float(world.call("hour")) if world else 0.0
	var night_t := fposmod(hour - 20.0, 24.0) / 10.0
	mat.set_shader_parameter("moon_u", fposmod(0.25 + clampf(night_t, 0.0, 1.0) * 0.5, 1.0))
	mat.set_shader_parameter("moon_height", 60.0 + sin(clampf(night_t, 0.0, 1.0) * PI) * 40.0)
	_env.environment.background_color = _atmo.get("sky_top", t.sky_color)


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
				var size := sprite_size_for(tex, props)
				node = _make_billboard(tex, size)
				if str(e.get("type", "")) == "campfire":
					CampfireSprite.light_up(node, tex, map, cell)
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


## Blickwinkel für eine `height` px hohe Ansicht im Maßstab der 250-px-Ansicht (ADR 0002).
static func fov_for_height(height: float) -> float:
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(FOV) * 0.5) * height / 250.0))
