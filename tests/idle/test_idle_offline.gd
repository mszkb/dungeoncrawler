extends GutTest
## Offline-Fortschritt (#58): Deckel, Effizienz, Uhr-Schutz, Laden aus Savegame.

const SLOT := 8

var _old_dir: String


func before_each() -> void:
	Idle.enabled = true  # im Spiel zurzeit ausgeblendet
	_old_dir = SaveSystem.save_dir
	SaveSystem.save_dir = "user://test_saves/"
	Game.reset()
	Idle.reset()


func after_each() -> void:
	Idle.enabled = bool(Idle.engine.cfg("enabled", true))
	SaveSystem.delete_save(SLOT)
	SaveSystem.save_dir = _old_dir
	Game.reset()
	Idle.reset()


func _engine() -> IdleEngine:
	return (
		IdleEngine
		. new(
			{
				"resources": [{"id": "gold", "name": "Gold"}],
				"sources":
				[
					{
						"id": "s",
						"rates": {"gold": 2.0},
						"unlock": {"always": true},
						"run_seconds": 60
					}
				],
				"upgrades":
				[
					{
						"id": "warehouse",
						"cost": {"gold": 0},
						"effects": [{"type": "offline_cap", "value": 3600}]
					},
					{
						"id": "scouts",
						"cost": {"gold": 0},
						"effects": [{"type": "offline_efficiency", "value": 0.3}]
					},
				],
				"config":
				{
					"offline_cap_seconds": 7200,
					"offline_efficiency": 0.5,
					"offline_max_efficiency": 0.9,
					"suspicious_seconds": 86400,
				},
			}
		)
	)


func test_offline_equals_tick_times_efficiency() -> void:
	var e := _engine()
	var r := e.compute_offline(1000)
	assert_almost_eq(r["gains"]["gold"], 2.0 * 1000 * 0.5, 0.0001)
	assert_almost_eq(e.resources["gold"], 1000.0, 0.0001)
	assert_eq(r["seconds_counted"], 1000)
	assert_false(r["capped"])
	assert_eq(r["clock_warning"], "")
	assert_eq(r["runs"]["s"], 8)  # 1000 * 0.5 / 60
	assert_gt(r["lines"].size(), 2)


func test_offline_cap() -> void:
	var e := _engine()
	var r := e.compute_offline(50000)
	assert_true(r["capped"])
	assert_eq(r["seconds_counted"], 7200)
	assert_almost_eq(r["gains"]["gold"], 7200.0, 0.0001)


func test_upgrades_extend_cap_and_efficiency() -> void:
	var e := _engine()
	e.buy_upgrade("warehouse")
	e.buy_upgrade("scouts")
	e.buy_upgrade("scouts")
	assert_eq(e.offline_cap_seconds(), 10800)
	assert_almost_eq(e.offline_efficiency(), 0.9, 0.0001, "auf Maximum gedeckelt")


func test_preview_does_not_apply() -> void:
	var e := _engine()
	var r := e.compute_offline(100, false)
	assert_false(r["applied"])
	assert_eq(e.resources["gold"], 0.0)


func test_negative_time_is_warning_without_gain() -> void:
	var e := _engine()
	var r := e.compute_offline(-5000)
	assert_eq(r["clock_warning"], "negative")
	assert_eq(r["seconds_counted"], 0)
	assert_eq(r["gains"], {})
	assert_eq(e.resources["gold"], 0.0)


func test_huge_time_is_warning_and_capped() -> void:
	var e := _engine()
	var r := e.compute_offline(10_000_000)
	assert_eq(r["clock_warning"], "too_large")
	assert_eq(r["seconds_counted"], 7200)


func test_offline_seconds_helper() -> void:
	var idle_script: GDScript = Idle.get_script()
	assert_eq(idle_script.offline_seconds(1000, 0, 1600), 600)
	assert_eq(idle_script.offline_seconds(1000, 1500, 1600), 100, "jüngerer Stempel zählt")
	assert_eq(idle_script.offline_seconds(1000, 2000, 1600), -400, "Uhr zurückgestellt")
	assert_eq(idle_script.offline_seconds(0, 0, 1600), 0)


func test_load_game_creates_report() -> void:
	Idle.engine.resources["gold"] = 10.0
	SaveSystem.save_game(SLOT)
	# Spielstand künstlich altern: Zeitstempel 2 h zurück.
	var data := SaveSystem.read_slot(SLOT)
	var two_h := 7200
	data["timestamp"] = int(data["timestamp"]) - two_h
	data["sections"]["idle"]["saved_at"] = int(data["sections"]["idle"]["saved_at"]) - two_h
	var f := FileAccess.open(SaveSystem.slot_path(SLOT), FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()
	Idle.reset()
	watch_signals(Events)
	assert_eq(SaveSystem.load_game(SLOT), OK)
	assert_signal_emitted(Events, "idle_report_ready")
	var report := Idle.last_report
	assert_almost_eq(float(report["seconds_raw"]), float(two_h), 5.0)
	var expected: float = (
		10.0 + float(Idle.rates["gold"]) * report["seconds_counted"] * report["efficiency"]
	)
	assert_almost_eq(Idle.resources["gold"], expected, 0.01)


func test_short_absence_no_report() -> void:
	SaveSystem.save_game(SLOT)
	watch_signals(Events)
	SaveSystem.load_game(SLOT)
	assert_signal_not_emitted(Events, "idle_report_ready")


func test_report_panel_shows_lines() -> void:
	var panel := IdleReportPanel.new()
	add_child_autofree(panel)
	var r := _engine().compute_offline(3600)
	panel.show_report(r)
	assert_true(panel.visible)
	assert_eq(panel.line_count(), r["lines"].size())
	panel.close()
	assert_false(panel.visible)


func test_example_report_matches_format() -> void:
	var path := "res://data/idle/example_report.json"
	var ex: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	assert_true(ex is Dictionary)
	var r := _engine().compute_offline(100)
	for k in r:
		assert_true(ex.has(k), "Beispiel-Bericht fehlt Feld %s" % k)
