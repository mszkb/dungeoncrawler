extends GutTest
## Zustandsautomat, Initiative, Rundenablauf (#33), Aktionen (#34), Tod (#37).

const H := preload("res://tests/combat/combat_test_helpers.gd")


func test_begin_enters_command_state() -> void:
	var e := H.engine([H.hero("a")], [H.enemy(H.monster("rat"))])
	watch_signals(e)
	e.begin()
	assert_eq(e.state, CombatEngine.State.COMMAND)
	assert_eq(e.round_number, 1)
	assert_signal_emitted_with_parameters(e, "round_started", [1])
	assert_eq(e.units_needing_commands().size(), 1)
	assert_false(e.is_ready())


func test_set_command_validates() -> void:
	var rat := H.enemy(H.monster("rat"))
	var e := H.engine([H.hero("a")], [rat])
	e.begin()
	assert_false(e.set_command("a", {"action": "dance"}))
	assert_false(e.set_command("nobody", {"action": "defend"}))
	assert_false(e.set_command(rat.id, {"action": "defend"}), "Gegner bekommen keine Befehle")
	assert_true(e.set_command("a", {"action": "attack", "target": rat.id}))
	assert_true(e.is_ready())


func test_victory_flow_and_result_format() -> void:
	var rat := H.enemy(H.monster("rat", 1, 1, 0, 1))
	var e := H.engine([H.hero("a", 0, 20)], [rat])
	watch_signals(e)
	e.begin()
	var rounds := 0
	while not e.is_over() and rounds < 20:
		e.set_command("a", {"action": "attack", "target": rat.id})
		e.resolve_round()
		rounds += 1
	assert_eq(e.state, CombatEngine.State.VICTORY)
	assert_signal_emitted(e, "finished")
	var r := e.result()
	for key in ["result", "xp", "loot", "gold", "materials", "entity_id", "rounds"]:
		assert_true(r.has(key), "Ergebnis-Feld fehlt: " + key)
	assert_eq(r["result"], "victory")
	assert_eq(r["xp"], 10)
	assert_eq(r["gold"], 1)
	assert_eq(r["entity_id"], "spawn_1")
	e.end()
	assert_eq(e.state, CombatEngine.State.ENDED)
	assert_eq(e.result()["result"], "victory")


func test_defeat_when_party_down() -> void:
	var ogre := H.enemy(H.monster("ogre", 500, 60, 50, 30))
	var e := H.engine([H.hero("a", 0, 1, 0, 1, 10)], [ogre])
	e.begin()
	var guard := 0
	while not e.is_over() and guard < 30:
		e.set_command("a", {"action": "defend"})
		e.resolve_round()
		guard += 1
	assert_eq(e.state, CombatEngine.State.DEFEAT)
	assert_eq(e.result()["xp"], 0)


func test_defend_acts_first_and_halves_damage() -> void:
	var fast := H.enemy(H.monster("fast", 50, 10, 0, 40))
	var e := H.engine([H.hero("a", 0, 5, 0, 1, 200)], [fast])
	e.begin()
	e.set_command("a", {"action": "defend"})
	var events := e.resolve_round()
	assert_eq(events[0]["actor"], "a", "Verteidigen handelt zuerst (+100 Initiative)")


func test_defending_halves_damage() -> void:
	var u := CombatUnit.from_character(H.hero("a", 0, 5, 0, 1, 100))
	u.defending = true
	assert_eq(u.take_damage(10), 5)


func test_initiative_orders_by_speed() -> void:
	var slow := H.enemy(H.monster("slow", 50, 1, 0, 0))
	var e := H.engine([H.hero("a", 0, 1, 0, 50, 100)], [slow])
	e.begin()
	e.set_command("a", {"action": "attack", "target": slow.id})
	var events := e.resolve_round()
	assert_eq(events[0]["actor"], "a")


func test_back_row_cannot_melee_while_front_stands() -> void:
	var rat := H.enemy(H.monster("rat", 50))
	var front := H.hero("front", 0)
	var back := H.hero("back", 1)
	var e := H.engine([front, back], [rat])
	e.begin()
	var back_unit := e.get_unit("back")
	assert_true(e.melee_targets(back_unit).is_empty())
	assert_false("attack" in e.available_actions(back_unit))
	assert_false(e.set_command("back", {"action": "attack", "target": rat.id}))
	back.stat_overrides["range"] = 1
	assert_eq(e.melee_targets(back_unit).size(), 1, "Fernkampf erlaubt Angriff")


func test_enemy_back_row_only_reachable_after_front_falls() -> void:
	var f := H.enemy(H.monster("front", 5), 1, "g1")
	var b := H.enemy(H.monster("back", 5, 4, 0, 5, {"row": 1}), 1, "g2")
	var e := H.engine([H.hero("a")], [f, b])
	e.begin()
	var a := e.get_unit("a")
	assert_eq(e.melee_targets(a), [f] as Array[CombatUnit])
	f.take_damage(100)
	assert_eq(e.melee_targets(a), [b] as Array[CombatUnit])


func test_dead_target_is_retargeted_within_group() -> void:
	var r1 := H.enemy(H.monster("rat", 5), 1, "rat#0")
	var r2 := H.enemy(H.monster("rat", 5), 2, "rat#0")
	var e := H.engine([H.hero("a")], [r1, r2])
	r1.take_damage(100)
	var t := e.resolve_targets(e.get_unit("a"), "enemy", r1.id)
	assert_eq(t, [r2] as Array[CombatUnit])


func test_enemy_group_targets_whole_group() -> void:
	var r1 := H.enemy(H.monster("rat"), 1, "rat#0")
	var r2 := H.enemy(H.monster("rat"), 2, "rat#0")
	var w := H.enemy(H.monster("wolf"), 1, "wolf#1")
	var e := H.engine([H.hero("a")], [r1, r2, w])
	var t := e.resolve_targets(e.get_unit("a"), "enemy_group", r2.id)
	assert_eq(t.size(), 2)
	assert_false(w in t)


func test_party_unconscious_then_dead() -> void:
	var c := H.hero("a", 0, 5, 0, 5, 20)
	var u := CombatUnit.from_character(c)
	u.take_damage(21)
	assert_true(c.status.has("unconscious"), "knapp unter 0 → bewusstlos")
	assert_false(u.is_alive())
	u.take_damage(1)
	assert_true(c.status.has("dead"), "Treffer auf Bewusstlose → tot")
	var c2 := H.hero("b", 0, 5, 0, 5, 20)
	CombatUnit.from_character(c2).take_damage(40)
	assert_true(c2.status.has("dead"), "hoher Überschuss → sofort tot")


func test_unconscious_wake_after_victory() -> void:
	var a := H.hero("a", 0, 50)
	var b := H.hero("b")
	var rat := H.enemy(H.monster("rat", 1, 1, 0, 0))
	var e := H.engine([a, b], [rat])
	CombatUnit.from_character(b).take_damage(31)
	assert_true(b.status.has("unconscious"))
	e.begin()
	while not e.is_over():
		e.set_command("a", {"action": "attack", "target": rat.id})
		e.resolve_round()
	assert_eq(e.state, CombatEngine.State.VICTORY)
	assert_false(b.status.has("unconscious"))
	assert_eq(b.hp, 1)


func test_revive() -> void:
	var c := H.hero("a")
	var u := CombatUnit.from_character(c)
	u.take_damage(1000)
	assert_true(c.status.has("dead"))
	assert_eq(u.heal(10), 0, "Tote sind nicht heilbar")
	assert_true(u.revive(5))
	assert_eq(c.hp, 5)
	assert_false(c.status.has("dead"))


func test_flee_impossible_against_no_flee() -> void:
	var boss := H.enemy(H.monster("boss", 500, 1, 0, 1))
	var e := H.engine([H.hero("a", 0, 1)], [boss])
	e.encounter["no_flee"] = true
	e.begin()
	e.set_command("a", {"action": "flee"})
	var events := e.resolve_round()
	assert_false(events[0].get("success", true))
	assert_false(e.is_over())


func test_flee_success_ends_combat() -> void:
	var slug := H.enemy(H.monster("slug", 500, 1, 0, 0))
	var e := H.engine([H.hero("a", 0, 1, 0, 50)], [slug], 3)
	e.begin()
	var guard := 0
	while not e.is_over() and guard < 10:
		e.set_command("a", {"action": "flee"})
		e.resolve_round()
		guard += 1
	assert_eq(e.state, CombatEngine.State.FLED)
	assert_eq(e.result()["result"], "fled")


func test_item_use_consumes_and_heals() -> void:
	var a := H.hero("a")
	a.hp = 5
	var e := H.engine([a], [H.enemy(H.monster("rat", 500, 0, 0, 0))])
	var inv := CombatMockInventory.new()
	inv.add_item("potion", 1)
	e.inventory = inv
	e.begin()
	assert_true("item" in e.available_actions(e.get_unit("a")))
	assert_true(e.set_command("a", {"action": "item", "item": "potion", "target": "a"}))
	e.resolve_round()
	assert_eq(inv.count("potion"), 0)
	assert_gt(a.hp, 5)
	assert_false("item" in e.available_actions(e.get_unit("a")))


func test_fallback_spell_costs_mp_and_damages() -> void:
	var mage := H.hero("m", 1)
	mage.mp_max = 10
	mage.mp = 10
	mage.spells = ["fire_bolt"]
	var rat := H.enemy(H.monster("rat", 100, 0, 0, 0))
	var e := H.engine([mage], [rat])
	e.begin()
	assert_true("spell" in e.available_actions(e.get_unit("m")))
	assert_true(e.set_command("m", {"action": "spell", "spell": "fire_bolt", "target": rat.id}))
	e.resolve_round()
	assert_eq(mage.mp, 8)
	assert_lt(rat.hp, 100)


func test_resistance_and_immunity() -> void:
	var slime := H.enemy(H.monster("slime", 100, 1, 0, 1, {"resist": {"fire": 2.0, "poison": 0.0}}))
	assert_eq(slime.take_damage(5, "fire"), 10)
	assert_eq(slime.take_damage(5, "poison"), 0)
	var ghost := H.enemy(H.monster("ghost", 100, 1, 0, 1, {"tags": ["undead"]}))
	assert_eq(ghost.take_damage(5, "holy"), 10, "Untote: Heilig ×2")


func test_boss_phase_switches_on_threshold() -> void:
	var phases := [{"hp_below": 0.5, "text": "Phase 2!", "attack": 99}]
	var boss := H.enemy(H.monster("boss", 100, 1, 0, 0, {"phases": phases}))
	var e := H.engine([H.hero("a", 0, 1, 0, 50, 999)], [boss])
	e.begin()
	boss.take_damage(60)
	e.set_command("a", {"action": "defend"})
	var events := e.resolve_round()
	var texts: Array = []
	for ev in events:
		texts.append(ev["text"])
	assert_true("Phase 2!" in texts)
	assert_eq(boss.base_stat("attack"), 99)
	assert_eq(boss.phase, 0)


func test_status_skip_turn() -> void:
	var rat := H.enemy(H.monster("rat", 100, 5, 0, 0))
	var e := H.engine([H.hero("a", 0, 1, 0, 50, 999)], [rat])
	CombatStatus.apply(rat, "paralyze", 3)
	e.begin()
	e.set_command("a", {"action": "defend"})
	var events := e.resolve_round()
	var skipped := false
	for ev in events:
		if ev["actor"] == rat.id and ev["type"] == "skip":
			skipped = true
	assert_true(skipped or not rat.can_act())


func test_incapacitated_party_needs_no_command() -> void:
	var a := H.hero("a")
	var b := H.hero("b")
	var e := H.engine([a, b], [H.enemy(H.monster("rat"))])
	CombatStatus.apply(e.get_unit("b"), "sleep", 3)
	e.begin()
	assert_eq(e.units_needing_commands().size(), 1)


func test_deterministic_with_seed() -> void:
	var r1 := _run(42)
	var r2 := _run(42)
	assert_eq(r1, r2)


func _run(seed_value: int) -> Array:
	var rats: Array = []
	for i in 3:
		rats.append(H.enemy(H.monster("rat", 12, 4, 1, 8), i + 1, "rat#0"))
	var e := H.engine([H.hero("a"), H.hero("b")], rats, seed_value)
	e.begin()
	var texts: Array = []
	var guard := 0
	while not e.is_over() and guard < 50:
		for ev in e.resolve_round():
			texts.append(ev["text"])
		guard += 1
	return texts


func test_xp_distributed_to_living_only() -> void:
	var a := H.hero("a")
	var b := H.hero("b")
	CombatUnit.from_character(b).take_damage(1000)
	var receivers := CombatLoot.distribute_xp([a, b], 40)
	assert_eq(receivers, [a])
	assert_eq(a.xp, 40)
	assert_eq(b.xp, 0)


func test_loot_roll_items_and_materials() -> void:
	var mon := (
		H
		. monster(
			"rat",
			1,
			1,
			0,
			1,
			{
				"loot":
				[
					{"item": "potion", "chance": 1.0, "count": 2, "rarity": "common"},
					{"material": "bone", "chance": 1.0, "count": [3, 3]},
					{"item": "never", "chance": 0.0, "count": 1},
				]
			}
		)
	)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var r := CombatLoot.roll([H.enemy(mon, 1), H.enemy(mon, 2)], [], rng)
	assert_eq(r["xp"], 20)
	assert_eq(r["loot"], [{"item": "potion", "id": "potion", "count": 4, "rarity": "common"}])
	assert_eq(r["materials"], {"bone": 6})
