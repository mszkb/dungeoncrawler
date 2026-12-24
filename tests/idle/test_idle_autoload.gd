extends GutTest
## Autoload "Idle": Vertrag, Tick-Pause, Savegame.


func before_each() -> void:
	Idle.enabled = true  # im Spiel zurzeit ausgeblendet
	Game.reset()
	Idle.reset()


func after_each() -> void:
	Idle.enabled = bool(Idle.engine.cfg("enabled", true))
	Game.reset()
	Idle.reset()


func test_contract_fields() -> void:
	assert_true(Idle.resources is Dictionary)
	assert_true(Idle.rates is Dictionary)
	assert_true(Idle.has_method("tick"))
	assert_true(Idle.has_method("compute_offline"))


func test_tick_emits_and_adds() -> void:
	watch_signals(Idle)
	var gains := Idle.tick(10.0)
	assert_almost_eq(float(gains["gold"]), 10.0 * float(Idle.rates["gold"]), 0.0001)
	assert_signal_emitted(Idle, "resources_changed")


func test_paused_in_menu() -> void:
	Game.mode = Game.Mode.MENU
	assert_false(Idle.is_ticking())
	Game.mode = Game.Mode.EXPLORE
	assert_true(Idle.is_ticking())


func test_process_uses_fixed_steps() -> void:
	Game.mode = Game.Mode.EXPLORE
	var before: float = Idle.resources["gold"]
	Idle._process(0.1)
	assert_eq(Idle.resources["gold"], before, "unter Schrittweite noch kein Tick")
	Idle._process(0.9)
	assert_almost_eq(Idle.resources["gold"], before + float(Idle.rates["gold"]), 0.0001)


func test_buy_upgrade_signal() -> void:
	Idle.engine.resources["gold"] = 1.0e6
	watch_signals(Idle)
	assert_true(Idle.buy_upgrade("treasury"))
	assert_signal_emitted_with_parameters(Idle, "upgrade_bought", ["treasury", 1])


func test_unlock_by_flag() -> void:
	watch_signals(Idle)
	Game.set_flag("area_cleared_test_16", true)
	assert_true(Idle.engine.is_source_unlocked("test_cellar"))
	assert_signal_emitted_with_parameters(Idle, "source_unlocked", ["test_cellar"])


func test_save_provider_roundtrip() -> void:
	Idle.engine.resources["gold"] = 1234.0
	var d := Idle.save_data()
	assert_true(d.has("saved_at"))
	Idle.reset()
	Idle.load_data(d)
	assert_almost_eq(Idle.resources["gold"], 1234.0, 0.0001)
