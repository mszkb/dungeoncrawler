extends GutTest
## Spielzeit und Tageszeit (#76): Phasen, Aktionen, Pause, Speicherstand, Atmosphäre.


func before_each() -> void:
	Game.reset()
	Game.mode = Game.Mode.EXPLORE


func after_each() -> void:
	Game.reset()


func test_reset_starts_at_config_time() -> void:
	assert_eq(World.minutes, int(World.config.get("start_minutes")))
	assert_eq(World.clock_text(), "Tag 1, 08:00")
	assert_eq(World.phase(), "day")


func test_phases_by_hour() -> void:
	for spec: Array in [
		[2.0, "night"], [5.5, "dawn"], [12.0, "day"], [19.0, "dusk"], [22.0, "night"]
	]:
		World.set_time_of_day(spec[0])
		assert_eq(World.phase(), spec[1], str(spec[0]))
		assert_true(World.has_tag("time:" + spec[1]))


func test_step_advances_time_only_when_exploring() -> void:
	var m := World.minutes
	Events.player_moved.emit(Vector2i(1, 1), Dir.N)
	assert_eq(World.minutes, m + int(World.config.get("minutes_per_step")))
	Game.mode = Game.Mode.DIALOG
	Events.player_moved.emit(Vector2i(1, 2), Dir.N)
	assert_eq(
		World.minutes, m + int(World.config.get("minutes_per_step")), "Dialog hält die Zeit an"
	)
	Game.mode = Game.Mode.MENU
	Events.player_moved.emit(Vector2i(1, 3), Dir.N)
	assert_eq(World.minutes, m + int(World.config.get("minutes_per_step")), "Menü hält die Zeit an")


func test_rest_combat_and_idle_advance() -> void:
	var m := World.minutes
	Party.rested.emit({})
	assert_eq(World.minutes, m + int(World.config.get("rest_minutes")))
	m = World.minutes
	Events.combat_ended.emit({"result": "victory", "rounds": 10})
	assert_eq(World.minutes, m + 10)
	m = World.minutes
	Events.idle_report_ready.emit({"seconds": 3600.0})
	assert_eq(World.minutes, m + 60)


func test_day_rolls_over() -> void:
	World.set_time_of_day(23.5)
	World.advance(60)
	assert_eq(World.day(), 1)
	assert_eq(World.clock_text(), "Tag 2, 00:30")


func test_save_and_load() -> void:
	World.set_time_of_day(21.25)
	var data := World.save_data()
	World.reset()
	World.load_data(data)
	assert_eq(World.clock_text(), "Tag 1, 21:15")


func test_atmosphere_interpolates_and_wraps() -> void:
	var day := World.atmosphere(12.0)
	var night := World.atmosphere(1.0)
	assert_eq(day["stars"], 0.0)
	assert_gt(night["stars"], 0.5)
	assert_lt(night["light_scale"], day["light_scale"])
	assert_true((night["tint"] as Color).get_luminance() < (day["tint"] as Color).get_luminance())
	# zyklisch: 23:59 und 00:00 liegen nah beieinander
	var a := World.atmosphere(23.99)
	var b := World.atmosphere(0.0)
	assert_almost_eq(float(a["light_scale"]), float(b["light_scale"]), 0.02)


func test_time_signal() -> void:
	watch_signals(Events)
	World.advance(30)
	assert_signal_emitted(Events, "world_time_changed")
