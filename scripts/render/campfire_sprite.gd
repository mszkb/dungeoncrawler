class_name CampfireSprite
extends RefCounted
## Lagerfeuer in der Ego-Ansicht (Paket D): selbstleuchtendes Billboard mit
## Lichtschein, damit man die Feuerstelle auch im Dunkeln schon von weitem sieht.

const SHADER := preload("res://assets/shaders/campfire.gdshader")
const HALO_SIZE := 1.7
## So viele Felder weit fällt der Schein auf den Boden (um Ecken, nicht durch Wände).
const REACH := 3


## Macht aus dem Billboard `fire` ein leuchtendes Feuer mit Schein an Wand und Boden.
static func light_up(fire: MeshInstance3D, tex: Texture2D, map: DungeonMap, cell: Vector2i) -> void:
	var mat := _material(false)
	mat.set_shader_parameter("albedo_tex", tex)
	fire.material_override = mat
	var halo := MeshInstance3D.new()
	halo.name = "Halo"
	var q := QuadMesh.new()
	q.size = Vector2.ONE * HALO_SIZE * DungeonView.CELL
	halo.mesh = q
	halo.material_override = _material(true)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halo.position = Vector3(0, 0, -0.02)
	fire.add_child(halo)
	fire.add_child(_floor_glow(map, cell))


## Lichtschein auf den Feldern, die vom Feuer aus offen erreichbar sind. So verrät sich
## eine Nische schon im Gang davor. UV = Abstand vom Feuer, passend zum Halo im Shader.
static func _floor_glow(map: DungeonMap, cell: Vector2i) -> MeshInstance3D:
	var steps := {cell: 0}
	var queue: Array[Vector2i] = [cell]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		if steps[c] >= REACH:
			continue
		for d in 4:
			var n := c + Dir.vec(d)
			if steps.has(n) or not map.is_walkable(n) or map.edge_blocks_movement(c, d):
				continue
			steps[n] = steps[c] + 1
			queue.append(n)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c: Vector2i in steps:
		for corner: Vector2 in [
			Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)
		]:
			var off := Vector2(c - cell) + corner - Vector2(0.5, 0.5)
			st.set_uv(off / (REACH * 2.0) + Vector2(0.5, 0.5))
			st.add_vertex(Vector3(off.x, 0.0, off.y) * DungeonView.CELL)
	var mi := MeshInstance3D.new()
	mi.name = "FloorGlow"
	mi.mesh = st.commit()
	var mat := _material(true)
	mat.set_shader_parameter("strength", 0.42)
	mat.set_shader_parameter("falloff", 1.0)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Das Feuer dreht sich zur Kamera, der Schein am Boden nicht
	mi.top_level = true
	mi.position = Vector3(cell.x + 0.5, 0.015, cell.y + 0.5) * DungeonView.CELL
	return mi


static func _material(halo: bool) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("halo", halo)
	return mat
