extends GutTest
## Dauertag bis zum Öffnen des ersten Turms (docs/story.md).


func before_each() -> void:
	Game.reset()


func after_all() -> void:
	Game.reset()


func test_new_game_never_gets_dark() -> void:
	assert_false(World.night_free)
	for h in 24:
		World.set_minutes(h * 60)
		assert_eq(World.phase(), "day", "%d Uhr" % h)
		assert_eq(World.atmosphere()["light_scale"], 1.0)
		assert_eq(World.atmosphere()["stars"], 0.0)
		assert_true(World.has_tag("time:day"))
	assert_string_contains(World.clock_text(), "23:00", "die Uhr läuft weiter")


func test_flag_brings_the_first_night_at_once() -> void:
	watch_signals(Events)
	World.set_minutes(10 * 60)
	Game.set_flag("tower_open")
	assert_true(World.night_free)
	assert_eq(World.phase(), "night")
	assert_eq(World.day(), 0)
	assert_gt(World.atmosphere()["stars"], 0.5)
	assert_true(Game.get_flag("first_night"))
	assert_signal_emit_count(Events, "first_night_began", 1)
	World.advance(12 * 60)
	assert_eq(World.phase(), "day", "danach wechseln Tag und Nacht")


func test_no_jump_when_clock_already_shows_night() -> void:
	World.set_minutes(23 * 60)
	Game.set_flag("tower_open")
	assert_eq(World.minutes, 23 * 60)
	assert_eq(World.phase(), "night")


func test_time_jump_causes_no_hunger() -> void:
	World.set_minutes(8 * 60)
	Survival.reset()
	var before := Survival.hunger_minutes
	Game.set_flag("tower_open")
	Survival.call("_pass_time")
	assert_eq(Survival.hunger_minutes, before)


func test_state_is_saved() -> void:
	var day := World.save_data()
	World.release_night()
	var night := World.save_data()
	World.load_data(day)
	assert_false(World.night_free)
	World.load_data(night)
	assert_true(World.night_free)


func test_old_saves_get_the_eternal_day_too() -> void:
	var text := FileAccess.get_file_as_string("res://tests/fixtures/save_v0.10.1.json")
	var old: Dictionary = JSON.parse_string(text)["sections"]["world"]
	assert_false(old.has("night_free"))
	old["minutes"] = 23 * 60
	World.release_night()
	World.load_data(old)
	assert_false(World.night_free)
	assert_eq(World.phase(), "day")
	assert_eq(World.minutes, 23 * 60, "die Uhr bleibt stehen, wo sie war")
	Game.set_flag("tower_open")
	assert_eq(World.phase(), "night")
	assert_true(Game.get_flag("first_night"))
