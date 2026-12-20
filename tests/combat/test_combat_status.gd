extends GutTest
## Statuseffekte (#35): Stapelregeln, Immunität, Ticks, Aufräumen.

const H := preload("res://tests/combat/combat_test_helpers.gd")


func _unit() -> CombatUnit:
	return CombatUnit.from_character(H.hero("a"))


func test_definitions_cover_contract_ids() -> void:
	for sid in [
		"poison", "sleep", "paralyze", "silence", "blind", "shield", "haste", "bless", "regen"
	]:
		assert_false(CombatStatus.def(sid).is_empty(), "Definition fehlt: " + sid)
	for sid in ["burn", "slow", "fear", "stun", "unconscious", "dead"]:
		assert_false(CombatStatus.def(sid).is_empty(), "Definition fehlt: " + sid)


func test_apply_writes_contract_format_into_character() -> void:
	var c := H.hero("a")
	var u := CombatUnit.from_character(c)
	assert_true(CombatStatus.apply(u, "sleep", 3, 0, "spell"))
	assert_eq(c.status["sleep"], {"turns": 3, "power": 0, "source": "spell"})


func test_refresh_keeps_max_turns() -> void:
	var u := _unit()
	CombatStatus.apply(u, "blind", 2)
	CombatStatus.apply(u, "blind", 4)
	CombatStatus.apply(u, "blind", 1)
	assert_eq(u.status["blind"]["turns"], 4)


func test_poison_stacks_intensity_with_cap() -> void:
	var u := _unit()
	CombatStatus.apply(u, "poison", 3, 4)
	CombatStatus.apply(u, "poison", 2, 4)
	assert_eq(u.status["poison"]["power"], 8)
	assert_eq(u.status["poison"]["turns"], 3)
	CombatStatus.apply(u, "poison", 2, 9)
	assert_eq(u.status["poison"]["power"], 10, "max_power 10")


func test_stun_does_not_stack() -> void:
	var u := _unit()
	assert_true(CombatStatus.apply(u, "stun", 1))
	assert_false(CombatStatus.apply(u, "stun", 3))


func test_haste_cancels_slow() -> void:
	var u := _unit()
	CombatStatus.apply(u, "slow", 3)
	CombatStatus.apply(u, "haste", 3)
	assert_false(u.status.has("slow"))
	assert_false(u.status.has("haste"), "heben sich gegenseitig auf")


func test_speed_and_defense_modifiers() -> void:
	var u := _unit()
	var base_speed := u.get_stat("speed")
	CombatStatus.apply(u, "haste", 3)
	assert_eq(u.get_stat("speed"), roundi(base_speed * 1.5))
	var base_def := u.get_stat("defense")
	CombatStatus.apply(u, "shield", 3, 5)
	assert_eq(u.get_stat("defense"), base_def + 5)


func test_undead_immune_to_poison_and_sleep() -> void:
	var u := H.enemy(H.monster("skel", 10, 4, 0, 5, {"tags": ["undead"]}))
	assert_false(CombatStatus.apply(u, "poison", 3, 2))
	assert_false(CombatStatus.apply(u, "sleep", 3))
	assert_true(CombatStatus.apply(u, "blind", 3))


func test_tick_poison_damages_and_expires() -> void:
	var u := _unit()
	CombatStatus.apply(u, "poison", 2, 3)
	var hp := u.hp
	var out := CombatStatus.tick(u)
	assert_eq(u.hp, hp - 3)
	assert_eq(out[0]["kind"], "damage")
	CombatStatus.tick(u)
	assert_false(u.status.has("poison"))


func test_regen_heals() -> void:
	var u := _unit()
	u.hp = 10
	CombatStatus.apply(u, "regen", 2, 4)
	CombatStatus.tick(u)
	assert_eq(u.hp, 14)


func test_sleep_wakes_on_damage() -> void:
	var u := _unit()
	CombatStatus.apply(u, "sleep", 3)
	assert_true(CombatStatus.is_helpless(u))
	u.take_damage(2)
	assert_false(u.status.has("sleep"))


func test_silence_blocks_casting() -> void:
	var u := _unit()
	assert_true(CombatStatus.can_cast(u))
	CombatStatus.apply(u, "silence", 2)
	assert_false(CombatStatus.can_cast(u))


func test_clear_after_combat_keeps_poison_and_dead() -> void:
	var status := {
		"poison": {"turns": 3, "power": 1, "source": ""},
		"bless": {"turns": 3, "power": 0, "source": ""},
		"sleep": {"turns": 1, "power": 0, "source": ""},
	}
	CombatStatus.clear_after_combat(status)
	assert_eq(status.keys(), ["poison"])
	var dead := {"dead": {"turns": -1, "power": 0, "source": ""}}
	CombatStatus.clear_after_combat(dead)
	assert_true(dead.has("dead"))


func test_display_name_and_icon() -> void:
	assert_eq(CombatStatus.display_name("poison"), "Gift")
	assert_eq(CombatStatus.icon_char("poison"), "G")
