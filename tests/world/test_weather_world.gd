extends GutTest
## Wetter (#77): Zustände, Determinismus, Biome, Tags, Speicherstand, Optik, Audio.


func before_each() -> void:
	Game.reset()
	World.reset(1234)
	Game.load_map("test_16", Vector2i(1, 1), Dir.E)
	Game.map.biome = "forest"
	Game.mode = Game.Mode.EXPLORE


func after_each() -> void:
	Game.reset()


func test_states_and_files() -> void:
	for id: String in ["clear", "wind", "rain", "snow", "fog"]:
		var w: Dictionary = World.weather_data(id)
		assert_false(w.is_empty(), id)
		assert_true(ResourceLoader.exists(w["icon"]), id)
		if w.has("loop"):
			assert_true(ResourceLoader.exists(w["loop"]), w["loop"])
		for spec: Dictionary in w.get("particles", []):
			for path: String in spec["sprites"]:
				assert_true(ResourceLoader.exists(path), path)


func test_weather_tag_and_set() -> void:
	World.set_weather("rain")
	assert_eq(World.weather(), "rain")
	assert_true(World.has_tag("weather:rain"))
	assert_true(World.has_tag("time:" + World.phase()))


func test_cellar_has_no_weather() -> void:
	World.set_weather("snow")
	Game.map.biome = "cellar"
	assert_eq(World.weather(), "clear", "drinnen kein Wetter")
	assert_true(World.has_tag("weather:clear"))


func test_deterministic_sequence() -> void:
	var seq_a: Array = []
	World.reset(99)
	for i in 40:
		World.advance(60)
		seq_a.append(World.weather_id)
	var seq_b: Array = []
	World.reset(99)
	for i in 40:
		World.advance(60)
		seq_b.append(World.weather_id)
	assert_eq(seq_b, seq_a, "gleicher Seed -> gleiche Wetterfolge")
	var kinds := {}
	for w in seq_a:
		kinds[w] = true
	assert_gt(kinds.size(), 1, "Wetter wechselt im Lauf der Zeit")


func test_weather_changed_signal() -> void:
	watch_signals(Events)
	World.set_weather("wind")
	assert_signal_emitted(Events, "weather_changed")


func test_save_and_load_weather() -> void:
	World.set_weather("snow", 500)
	var data := World.save_data()
	World.reset(5)
	World.load_data(data)
	assert_eq(World.weather(), "snow")
	assert_eq(World.weather_seed, data["weather_seed"])


func test_atmosphere_with_rain_is_darker() -> void:
	var atmo := World.atmosphere(12.0)
	var rain := DungeonView.with_weather(atmo, World.weather_data("rain"))
	assert_lt((rain["tint"] as Color).get_luminance(), (atmo["tint"] as Color).get_luminance())
	assert_gt(float(rain["puddles"]), 0.0)
	var snow := DungeonView.with_weather(atmo, World.weather_data("snow"))
	assert_gt(float(snow["snow"]), 0.0)
	assert_eq(DungeonView.with_weather(atmo, World.weather_data("clear")).get("snow", 0.0), 0.0)


func test_overlay_particles_only_with_weather_outdoors() -> void:
	var ov := WeatherOverlay.new()
	ov.size = Vector2(400, 250)
	add_child_autofree(ov)
	World.set_weather("rain")
	ov.refresh()
	assert_gt(ov.particle_count(), 0)
	World.set_weather("clear")
	ov.refresh()
	assert_eq(ov.particle_count(), 0)
	World.set_weather("snow")
	Game.map.biome = "cellar"
	ov.refresh()
	assert_eq(ov.particle_count(), 0, "keine Partikel drinnen")


func test_weather_loop_audio() -> void:
	Audio.apply_biome(BiomeTheme.load_biome("forest"), 0.0)
	World.set_time_of_day(12.0)
	World.set_weather("rain")
	Audio.update_weather_loop()
	assert_eq(Audio.weather_loop, World.weather_data("rain")["loop"])
	World.set_weather("clear")
	World.set_time_of_day(23.0)
	Audio.update_weather_loop()
	assert_string_contains(Audio.weather_loop, "night_forest")
	Audio.apply_biome(BiomeTheme.load_biome("cellar"), 0.0)
	Audio.update_weather_loop()
	assert_eq(Audio.weather_loop, "", "drinnen kein Wetter-Loop")
