class_name WeatherOverlay
extends Control
## Wetter-Partikel über der Ego-Ansicht (#77): Regenstreifen, Schneeflocken, treibende
## Blätter/Staub. CPUParticles2D (laufen im Compatibility-Renderer und im Web verlässlich),
## Positionen landen im 640×360-Basisraster -> pixelgenau. Reiner Ambient-Effekt: die Party
## bewegt sich weiterhin ohne Animation. Nur in Biomen mit Himmel (BiomeTheme.day_night).
## Daten: data/world/weather.json (states.<id>.particles).

## Feste Seeds machen Screenshots/Tests reproduzierbar.
@export var fixed_seed := true

var current := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	Events.weather_changed.connect(func(_o: String, _n: String) -> void: refresh())
	Events.map_loaded.connect(func(_m: DungeonMap) -> void: refresh.call_deferred())
	resized.connect(refresh)
	refresh.call_deferred()


## Aktives Wetter laut World und Biom; "" = keine Partikel.
func wanted_weather() -> String:
	if Game.map == null:
		return ""
	var theme := BiomeTheme.load_biome(Game.map.biome)
	if theme == null or not theme.day_night:
		return ""
	var world := get_node_or_null("/root/World")
	return str(world.call("weather")) if world else ""


func refresh() -> void:
	var w := wanted_weather()
	var has_particles := get_child_count() > 0
	var wants_particles := not _particles_for(w).is_empty()
	if w == current and has_particles == wants_particles:
		return
	current = w
	for c in get_children():
		remove_child(c)
		c.queue_free()
	for spec: Dictionary in _particles_for(w):
		_add_group(spec)


func _particles_for(w: String) -> Array:
	if w.is_empty():
		return []
	var world := get_node_or_null("/root/World")
	return world.call("weather_data", w).get("particles", []) if world else []


func particle_count() -> int:
	var n := 0
	for c in get_children():
		if c is CPUParticles2D:
			n += (c as CPUParticles2D).amount
	return n


func _add_group(spec: Dictionary) -> void:
	var sprites: Array = spec.get("sprites", [])
	if sprites.is_empty():
		return
	var vel := Vector2(spec.get("velocity", [0, 100])[0], spec.get("velocity", [0, 100])[1])
	var per := maxi(1, int(spec.get("amount", 50)) / sprites.size())
	var horizontal := absf(vel.x) > absf(vel.y)
	var i := 0
	for path: String in sprites:
		if not ResourceLoader.exists(path):
			continue
		var p := CPUParticles2D.new()
		p.name = "%s_%d" % [path.get_file().get_basename(), i]
		p.texture = load(path) as Texture2D
		p.amount = per
		p.lifetime = float(spec.get("lifetime", 1.0))
		p.preprocess = p.lifetime
		p.local_coords = false
		p.gravity = Vector2.ZERO
		p.direction = vel.normalized()
		p.initial_velocity_min = vel.length() * 0.85
		p.initial_velocity_max = vel.length() * 1.1
		p.spread = float(spec.get("spread", 5.0))
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		if horizontal:
			# von der Seite hereinwehen, über die ganze Höhe
			p.position = Vector2(-8.0 if vel.x > 0 else size.x + 8.0, size.y * 0.5)
			p.emission_rect_extents = Vector2(4, size.y * 0.5)
		else:
			# von oben, etwas breiter als die Ansicht (wegen Schräglauf)
			p.position = Vector2(size.x * 0.5 - vel.x * p.lifetime * 0.5, -8.0)
			p.emission_rect_extents = Vector2(size.x * 0.5 + absf(vel.x) * p.lifetime * 0.5, 4)
		if fixed_seed:
			p.use_fixed_seed = true
			p.seed = 1000 + i
		add_child(p)
		i += 1
