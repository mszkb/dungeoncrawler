extends GutTest
## Zufällige Umgebungsgeräusche (#75): Bedingungen, keine Wiederholung, Cooldown,
## nur beim Erkunden, Ducking, Bus und Daten.

var sched: AmbientScheduler


func before_each() -> void:
	Game.reset()
	Game.load_map("test_16", Vector2i(1, 1), Dir.E)
	Game.mode = Game.Mode.EXPLORE
	sched = Audio.ambient_random
	sched.last_id = ""
	sched.cooldowns.clear()
	sched.rng.seed = 42


func after_each() -> void:
	Game.mode = Game.Mode.EXPLORE
	sched._update_duck()
	Game.reset()


func test_bus_exists_and_is_used() -> void:
	assert_true(AudioServer.get_bus_index(&"Atmo") >= 0)
	assert_eq(sched.get_node("AmbientRandomPlayer").bus, &"Atmo")
	assert_true(Audio.BUSES.has(&"Atmo"))


func test_all_files_exist() -> void:
	for biome: String in sched.config["biomes"]:
		for s: Dictionary in sched.config["biomes"][biome]:
			assert_true(ResourceLoader.exists(s["file"]), s["file"])
			assert_false((load(s["file"]) as AudioStreamOggVorbis).loop, "kein Loop: %s" % s["id"])


func test_conditions_by_time() -> void:
	var day := sched.candidates("forest", PackedStringArray(["mode:explore", "time:day"]))
	var night := sched.candidates("forest", PackedStringArray(["mode:explore", "time:night"]))
	var day_ids := day.map(func(s: Dictionary) -> String: return s.id)
	var night_ids := night.map(func(s: Dictionary) -> String: return s.id)
	assert_false(day_ids.has("forest_owl"), "Eule nur nachts/abends")
	assert_true(night_ids.has("forest_owl"))
	assert_true(day_ids.has("forest_branch"))


func test_no_direct_repeat_and_cooldown() -> void:
	var tags := PackedStringArray(["mode:explore", "time:night"])
	var first := sched.play_sound(sched.candidates("forest", tags)[0])
	var next_ids := sched.candidates("forest", tags).map(func(s: Dictionary) -> String: return s.id)
	assert_false(next_ids.has(first), "nicht direkt nochmal")
	sched.last_id = ""
	next_ids = sched.candidates("forest", tags).map(func(s: Dictionary) -> String: return s.id)
	assert_false(next_ids.has(first), "Cooldown hält es zurück")


func test_play_next_sets_pause_in_range() -> void:
	World.set_time_of_day(23.0)
	var id := sched.play_next()
	assert_ne(id, "")
	assert_between(sched.timer, sched.config["pause_min"], sched.config["pause_max"])


func test_nothing_outside_explore_and_duck() -> void:
	Game.mode = Game.Mode.DIALOG
	sched._update_duck()
	assert_true(sched.is_ducked())
	assert_false(sched._can_play())
	var t := sched.timer
	sched._process(5.0)
	assert_eq(sched.timer, t, "Timer steht bei Dialog")
	Game.mode = Game.Mode.EXPLORE
	sched._update_duck()
	assert_false(sched.is_ducked())


func test_signal_reports_pan() -> void:
	watch_signals(sched)
	var s: Dictionary = sched.config["biomes"]["cellar"][0].duplicate()
	s["pan"] = "left"
	sched.play_sound(s)
	assert_signal_emitted_with_parameters(sched, "sound_played", [s["id"], -0.8])
