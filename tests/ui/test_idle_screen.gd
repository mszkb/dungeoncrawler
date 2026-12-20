extends GutTest
## Basis-/Idle-Screen & Offline-Bericht (#22).

var host: UiScreenHost


func before_all() -> void:
	UiData.force_mocks = true


func after_all() -> void:
	UiData.force_mocks = false
	UiData.reset_mocks()


func before_each() -> void:
	UiData.reset_mocks()
	host = UiScreenHost.new()
	add_child_autofree(host)


func test_format_amount() -> void:
	assert_eq(UiWidgets.format_amount(120.0), "120")
	assert_eq(UiWidgets.format_amount(0.02), "0,02")
	assert_eq(UiWidgets.format_amount(2.5), "2,5")
	assert_eq(UiWidgets.format_amount(15300.0), "15.3k")


func test_screen_lists_resources_and_upgrades() -> void:
	var scr: UiIdleScreen = host.open("idle")
	assert_true(scr.is_open)
	assert_eq(scr._res_labels.size(), 4)
	assert_eq(scr._upg_rows.size(), 3)
	assert_eq(scr._res_labels["gold"][0].text, "120")
	assert_false(scr._upg_rows["mine"].buy.disabled, "50 Gold + 10 Holz vorhanden")
	assert_true(scr._upg_rows["training"].buy.disabled, "zu teuer")
	scr.close()


func test_buy_upgrade() -> void:
	var scr: UiIdleScreen = host.open("idle")
	var idle: Object = UiData.idle()
	assert_true(scr.buy("lumber"))
	assert_eq(idle.resources.gold, 90.0)
	assert_eq(idle.get_upgrades()[1].level, 3)
	assert_false(scr.buy("training"))
	scr.close()


func test_mock_ticks_while_open() -> void:
	var scr: UiIdleScreen = host.open("idle")
	var before: float = UiData.idle().resources.gold
	scr._process(2.0)
	assert_almost_eq(float(UiData.idle().resources.gold), before + 1.0, 0.001)
	scr.close()


func test_can_afford_from_costs() -> void:
	var fake := UiMockIdle.new()
	var u := {"id": "x", "level": 0, "max_level": 3, "cost": {"gold": 500.0}}
	assert_false(UiIdleScreen.can_afford(fake, {"id": "unknown"}))
	assert_eq(UiIdleScreen.cost_text(u.cost), "500 Gold")


func test_report_text() -> void:
	var text := UiOfflineReport.report_text(
		{"seconds": 3700, "gains": {"gold": 1850.0, "ore": 0.0}, "events": ["Ereignis"]}
	)
	assert_string_contains(text, "1 Std. 1 Min.")
	assert_string_contains(text, "+1850 Gold")
	assert_false(text.contains("Erz"), "0-Gewinne weglassen")
	assert_string_contains(text, "• Ereignis")
	assert_string_contains(UiOfflineReport.report_text({}), "nichts geschehen")


func test_report_event_opens_dialog() -> void:
	var main: Node = load("res://scenes/main/main.tscn").instantiate()
	add_child_autofree(main)
	await wait_process_frames(1)
	Events.idle_report_ready.emit({"seconds": 60, "gains": {"gold": 30.0}})
	var layout: GameLayout = main.get_node("GameLayout")
	assert_true(layout.screens.is_open("offline_report"))
	var rep: UiOfflineReport = layout.screens.get_screen("offline_report")
	assert_eq(rep.report.gains.gold, 30.0)
	rep.close()
	Game.reset()
