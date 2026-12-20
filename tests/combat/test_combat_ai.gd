extends GutTest
## Gegner-KI (#36) und Auto-Kampf-Regeln (#39).

const H := preload("res://tests/combat/combat_test_helpers.gd")


func test_enemy_attacks_reachable_target() -> void:
	var rat := H.enemy(H.monster("rat"))
	var e := H.engine([H.hero("a"), H.hero("b", 1)], [rat])
	e.begin()
	for i in 10:
		var cmd := CombatAI.enemy_command(e, rat)
		assert_eq(cmd["action"], "attack")
		assert_eq(cmd["target"], "a", "Nahkampf trifft nur die vordere Reihe")


func test_healer_heals_wounded_ally() -> void:
	var heal_ab := {
		"id": "mend", "kind": "effect", "target": "ally", "chance": 0.0, "effect": {"heal": [5, 5]}
	}
	var druid := H.enemy(
		H.monster("druid", 20, 2, 0, 5, {"ai": "healer", "row": 1, "abilities": [heal_ab]}), 1, "d"
	)
	var wolf := H.enemy(H.monster("wolf", 20), 1, "w")
	wolf.hp = 3
	var e := H.engine([H.hero("a")], [wolf, druid])
	e.begin()
	var cmd := CombatAI.enemy_command(e, druid)
	assert_eq(cmd["action"], "ability")
	assert_eq(cmd["target"], wolf.id)


func test_ability_used_by_chance() -> void:
	var bite := {
		"id": "bite",
		"kind": "attack",
		"chance": 1.0,
		"status": {"id": "poison", "turns": 3, "chance": 1.0}
	}
	var spider := H.enemy(H.monster("spider", 20, 5, 0, 5, {"abilities": [bite]}))
	var e := H.engine([H.hero("a")], [spider])
	e.begin()
	assert_eq(CombatAI.enemy_command(e, spider)["action"], "ability")


func test_party_rule_heals_weak_ally() -> void:
	var cleric := H.hero("c", 1)
	cleric.mp_max = 10
	cleric.mp = 10
	cleric.spells = ["heal"]
	var warrior := H.hero("w")
	warrior.hp = 5
	var e := H.engine([warrior, cleric], [H.enemy(H.monster("rat"))])
	e.begin()
	var rules := [
		{
			"when": "ally_hp_below",
			"value": 40,
			"do": "spell",
			"spell": "heal",
			"target": "weakest_ally"
		},
		{"when": "always", "do": "defend"},
	]
	var cmd := CombatAI.party_command(e, e.get_unit("c"), rules)
	assert_eq(cmd, {"action": "spell", "spell": "heal", "target": "w"})


func test_party_rule_skips_impossible_actions() -> void:
	var cleric := H.hero("c", 1)
	cleric.mp = 0
	cleric.spells = ["heal"]
	var warrior := H.hero("w")
	warrior.hp = 5
	var e := H.engine([warrior, cleric], [H.enemy(H.monster("rat"))])
	e.inventory = CombatMockInventory.new()
	e.begin()
	var rules := [
		{
			"when": "ally_hp_below",
			"value": 40,
			"do": "spell",
			"spell": "heal",
			"target": "weakest_ally"
		},
		{
			"when": "ally_hp_below",
			"value": 40,
			"do": "item",
			"item": "potion",
			"target": "weakest_ally"
		},
		{"when": "always", "do": "defend"},
	]
	assert_eq(CombatAI.party_command(e, e.get_unit("c"), rules), {"action": "defend"})
	e.inventory.add_item("potion", 1)
	assert_eq(
		CombatAI.party_command(e, e.get_unit("c"), rules),
		{"action": "item", "item": "potion", "target": "w"}
	)


func test_fallback_when_no_rule_matches() -> void:
	var rat := H.enemy(H.monster("rat"))
	var e := H.engine([H.hero("a")], [rat])
	e.begin()
	var cmd := CombatAI.party_command(
		e, e.get_unit("a"), [{"when": "self_hp_below", "value": 1, "do": "defend"}]
	)
	assert_eq(cmd, {"action": "attack", "target": rat.id})


func test_unless_status_and_largest_group() -> void:
	var r1 := H.enemy(H.monster("rat"), 1, "rat#0")
	var r2 := H.enemy(H.monster("rat"), 2, "rat#0")
	var w := H.enemy(H.monster("wolf"), 1, "wolf#1")
	var e := H.engine([H.hero("a")], [w, r1, r2])
	e.begin()
	var a := e.get_unit("a")
	var t := CombatAI.choose_target(e, a, {"target": "largest_group"}, "enemy")
	assert_eq(t.group, "rat#0")
	CombatStatus.apply(a, "bless", 3)
	assert_false(CombatAI.condition_met(e, a, {"when": "always", "unless_status": "bless"}))


func test_auto_fill_commands_completes_round() -> void:
	var e := H.engine([H.hero("a"), H.hero("b")], [H.enemy(H.monster("rat"))])
	e.begin()
	e.auto_fill_commands()
	assert_true(e.is_ready())
