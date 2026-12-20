extends GutTest
## Deterministische Tests der Idle-Engine (#57) mit eigenen Testdaten.


func _data() -> Dictionary:
	return {
		"resources": [{"id": "gold", "name": "Gold"}, {"id": "xp", "name": "Erfahrung"}],
		"sources":
		[
			{"id": "start", "rates": {"gold": 1.0}, "unlock": {"always": true}, "run_seconds": 10},
			{
				"id": "cellar",
				"map": "m1",
				"rates": {"gold": 2.0, "xp": 0.5},
				"unlock": {"flag": "cleared_m1", "explored": {"map": "m1", "ratio": 0.5}},
				"run_reward": {"gold": 100},
			},
		],
		"upgrades":
		[
			{
				"id": "treasury",
				"cost": {"gold": 10},
				"growth": 2.0,
				"effects": [{"type": "rate_mult", "resource": "gold", "value": 0.5}],
			},
			{
				"id": "all",
				"cost": {"gold": 1},
				"growth": 1.0,
				"effects": [{"type": "rate_mult", "resource": "*", "value": 1.0}],
			},
			{
				"id": "smithy",
				"max_level": 2,
				"cost": {"gold": 5},
				"growth": 1.5,
				"effects": [{"type": "bonus", "key": "attack", "value": 2}],
			},
			{
				"id": "warehouse",
				"cost": {"gold": 1},
				"effects": [{"type": "offline_cap", "value": 3600}],
			},
			{
				"id": "scouts",
				"cost": {"gold": 1},
				"effects": [{"type": "offline_efficiency", "value": 0.25}],
			},
		],
		"config":
		{
			"offline_cap_seconds": 7200,
			"offline_efficiency": 0.5,
			"offline_max_efficiency": 0.9,
			"suspicious_seconds": 100000,
			"mastery_per_run": 0.1,
			"mastery_max_runs": 5,
		},
	}


func _engine() -> IdleEngine:
	return IdleEngine.new(_data())


func test_initial_state() -> void:
	var e := _engine()
	assert_eq(e.resources["gold"], 0.0)
	assert_true(e.is_source_unlocked("start"))
	assert_false(e.is_source_unlocked("cellar"))
	assert_almost_eq(e.rates["gold"], 1.0, 0.0001)
	assert_almost_eq(e.rates["xp"], 0.0, 0.0001)


func test_tick_is_linear_and_split_invariant() -> void:
	var a := _engine()
	var b := _engine()
	a.tick(100.0)
	for i in 400:
		b.tick(0.25)
	assert_almost_eq(a.resources["gold"], 100.0, 0.0001)
	assert_almost_eq(b.resources["gold"], a.resources["gold"], 0.0001)
	assert_almost_eq(a.lifetime["gold"], 100.0, 0.0001)


func test_tick_ignores_non_positive() -> void:
	var e := _engine()
	assert_eq(e.tick(0.0), {})
	assert_eq(e.tick(-5.0), {})
	assert_eq(e.resources["gold"], 0.0)


func test_upgrade_cost_curve() -> void:
	var e := _engine()
	assert_eq(e.upgrade_cost("treasury"), {"gold": 10.0})
	e.resources["gold"] = 1000.0
	assert_true(e.buy_upgrade("treasury"))
	assert_eq(e.upgrade_cost("treasury"), {"gold": 20.0})
	assert_true(e.buy_upgrade("treasury"))
	assert_eq(e.upgrade_cost("treasury"), {"gold": 40.0})
	assert_almost_eq(e.resources["gold"], 970.0, 0.0001)
	assert_eq(e.upgrade_level("treasury"), 2)


func test_upgrade_requires_resources() -> void:
	var e := _engine()
	e.resources["gold"] = 9.0
	assert_false(e.can_buy_upgrade("treasury"))
	assert_false(e.buy_upgrade("treasury"))
	assert_eq(e.resources["gold"], 9.0)
	assert_false(e.buy_upgrade("unknown"))


func test_rate_multipliers() -> void:
	var e := _engine()
	e.resources["gold"] = 1000.0
	e.buy_upgrade("treasury")
	assert_almost_eq(e.rates["gold"], 1.5, 0.0001)
	e.buy_upgrade("all")
	assert_almost_eq(e.rates["gold"], 2.5, 0.0001)


func test_max_level_and_bonus() -> void:
	var e := _engine()
	e.resources["gold"] = 1000.0
	assert_eq(e.get_bonus("attack"), 0.0)
	assert_true(e.buy_upgrade("smithy"))
	assert_true(e.buy_upgrade("smithy"))
	assert_true(e.is_upgrade_maxed("smithy"))
	assert_false(e.buy_upgrade("smithy"))
	assert_eq(e.get_bonus("attack"), 4.0)


func test_unlock_by_flag_and_ratio() -> void:
	var e := _engine()
	var flags := {}
	var ratio := {"m1": 0.2}
	var fg := func(f: String) -> Variant: return flags.get(f, false)
	var rg := func(m: String) -> float: return ratio.get(m, 0.0)
	assert_eq(e.check_unlocks(fg, rg), [] as Array[String])
	ratio["m1"] = 0.5
	assert_eq(e.check_unlocks(fg, rg), ["cellar"] as Array[String])
	assert_almost_eq(e.rates["gold"], 3.0, 0.0001)
	assert_almost_eq(e.rates["xp"], 0.5, 0.0001)
	var e2 := _engine()
	flags["cleared_m1"] = true
	assert_eq(e2.check_unlocks(fg, func(_m: String) -> float: return 0.0).size(), 1)


func test_mastery_and_run_reward() -> void:
	var e := _engine()
	e.unlock_source("cellar")
	var reward := e.complete_run("cellar")
	assert_almost_eq(reward["gold"], 100.0, 0.0001)
	assert_eq(e.mastery["cellar"], 1)
	# 1.0 (start) + 2.0 * 1.1
	assert_almost_eq(e.rates["gold"], 3.2, 0.0001)
	for i in 10:
		e.complete_run("cellar")
	# Deckel 5 Runs -> 2.0 * 1.5
	assert_almost_eq(e.rates["gold"], 4.0, 0.0001)
	assert_eq(e.source_for_map("m1"), "cellar")
	assert_eq(e.source_for_map("nope"), "")


func test_save_roundtrip() -> void:
	var e := _engine()
	e.resources["gold"] = 500.0
	e.buy_upgrade("treasury")
	e.unlock_source("cellar")
	e.complete_run("cellar")
	var d: Dictionary = JSON.parse_string(JSON.stringify(e.to_dict()))
	var f := _engine()
	f.from_dict(d)
	assert_almost_eq(f.resources["gold"], e.resources["gold"], 0.0001)
	assert_eq(f.upgrade_level("treasury"), 1)
	assert_true(f.is_source_unlocked("cellar"))
	assert_eq(f.mastery["cellar"], 1)
	assert_almost_eq(f.rates["gold"], e.rates["gold"], 0.0001)


func test_format_number() -> void:
	assert_eq(IdleEngine.format_number(0), "0")
	assert_eq(IdleEngine.format_number(999.9), "999")
	assert_eq(IdleEngine.format_number(1000), "1.00K")
	assert_eq(IdleEngine.format_number(1234), "1.23K")
	assert_eq(IdleEngine.format_number(45600), "45.6K")
	assert_eq(IdleEngine.format_number(999_600), "1.00M")
	assert_eq(IdleEngine.format_number(7.89e9), "7.89B")
	assert_eq(IdleEngine.format_number(1e12), "1.00T")
	assert_eq(IdleEngine.format_number(1e15), "1.00aa")
	assert_eq(IdleEngine.format_number(2.5e18), "2.50ab")
	assert_eq(IdleEngine.format_number(-1500), "-1.50K")


func test_format_duration() -> void:
	assert_eq(IdleEngine.format_duration(12), "12 s")
	assert_eq(IdleEngine.format_duration(125), "2 min")
	assert_eq(IdleEngine.format_duration(3 * 3600 + 12 * 60), "3 h 12 min")
	assert_eq(IdleEngine.format_duration(90000), "1 d 1 h")


func test_shipped_data_valid() -> void:
	var e := IdleEngine.load_from_dir()
	assert_gt(e.resource_order.size(), 0)
	assert_gt(e.source_order.size(), 0)
	assert_gt(e.upgrade_order.size(), 0)
	for sid in e.source_order:
		for r in e.source_defs[sid].get("rates", {}):
			assert_true(e.resource_defs.has(r), "Quelle %s: unbekannte Ressource %s" % [sid, r])
	for uid in e.upgrade_order:
		for r in e.upgrade_defs[uid].get("cost", {}):
			assert_true(e.resource_defs.has(r), "Upgrade %s: unbekannte Ressource %s" % [uid, r])
	assert_gt(e.rates.get("gold", 0.0), 0.0, "Startquelle liefert Gold")
