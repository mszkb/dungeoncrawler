extends GutTest
## Level-Up, Attribut- und Fähigkeitspunkte, Skillbaum (#30).


func _warrior() -> Character:
	var attrs := {"str": 14, "dex": 10, "con": 14, "int": 8, "wis": 10, "cha": 10}
	return CharacterGenerator.create("Brann", "warrior", "human", attrs)


func test_add_xp_levels_up() -> void:
	var w := _warrior()
	watch_signals(w)
	var hp_before := w.hp_max
	assert_eq(w.add_xp(99), 0)
	assert_eq(w.level, 1)
	assert_eq(w.add_xp(1), 1)
	assert_eq(w.level, 2)
	assert_signal_emitted_with_parameters(w, "leveled_up", [2])
	# 8 + floor(4/2) = 10 HP pro Level
	assert_eq(w.hp_max, hp_before + 10)
	assert_eq(w.hp, w.hp_max)
	assert_eq(w.attribute_points, 1)
	assert_eq(w.skill_points, 1)


func test_multi_level_and_cap() -> void:
	var w := _warrior()
	assert_eq(w.add_xp(ClassRegistry.xp_for_level(5)), 4)
	assert_eq(w.level, 5)
	w.add_xp(100000000)
	assert_eq(w.level, ClassRegistry.max_level())
	assert_eq(w.xp_to_next(), 0)


func test_dead_get_no_xp() -> void:
	var w := _warrior()
	w.take_damage(999)
	assert_eq(w.add_xp(1000), 0)
	assert_eq(w.xp, 0)


func test_spend_attribute_point() -> void:
	var w := _warrior()
	assert_false(w.spend_attribute_point("con"))
	w.add_xp(100)
	var hp_max := w.hp_max
	assert_true(w.spend_attribute_point("con"))
	assert_eq(w.attributes["con"], 15)
	assert_eq(w.attribute_points, 0)
	# Vit 15 -> Mod 5: +1 Basis; HP/Level bleibt bei floor(5/2)=2
	assert_eq(w.hp_max, hp_max + 1)
	assert_false(w.spend_attribute_point("con"))


func test_skill_tree_requirements() -> void:
	var w := _warrior()
	assert_false(w.can_learn_skill("power_strike"))
	assert_eq(w.skill_learn_block_reason("power_strike"), "Benötigt Level 2.")
	w.add_xp(ClassRegistry.xp_for_level(3))
	assert_eq(w.skill_points, 2)
	assert_has(w.learnable_skills(), "power_strike")
	assert_has(w.learnable_skills(), "taunt")
	assert_false(w.can_learn_skill("berserk"))
	assert_true(w.learn_skill("power_strike"))
	assert_eq(w.get_skill_rank("power_strike"), 1)
	assert_true(w.learn_skill("shield_block"))
	assert_eq(w.get_skill_rank("shield_block"), 2)
	assert_eq(w.skill_points, 0)
	assert_eq(w.skill_learn_block_reason("taunt"), "Keine Fähigkeitspunkte.")
	assert_false(w.can_learn_skill("fireball"))


func test_berserk_needs_power_strike() -> void:
	var w := _warrior()
	w.add_xp(ClassRegistry.xp_for_level(6))
	assert_eq(w.skill_learn_block_reason("berserk"), "Benötigt Kraftschlag.")
	w.learn_skill("power_strike")
	assert_true(w.can_learn_skill("berserk"))


func test_passive_hp_skill_recalculates() -> void:
	var w := _warrior()
	w.add_xp(ClassRegistry.xp_for_level(4))
	var hp_max := w.hp_max
	assert_true(w.learn_skill("toughness"))
	assert_eq(w.hp_max, hp_max + 3)


func test_mp_grows_for_casters() -> void:
	var m := CharacterGenerator.create(
		"Mae", "mage", "human", {"str": 8, "dex": 10, "con": 10, "int": 14, "wis": 10, "cha": 10}
	)
	var mp := m.mp_max
	m.add_xp(100)
	# 4 + floor(4/2) = 6 MP pro Level
	assert_eq(m.mp_max, mp + 6)
	assert_eq(m.max_spell_level(), 1)
	var r := CharacterGenerator.create("Pip", "rogue")
	assert_eq(r.mp_max, 0)
	r.add_xp(ClassRegistry.xp_for_level(8))
	assert_gt(r.mp_max, 0)
	assert_eq(r.max_spell_level(), 1)


func test_level_20_table_sane() -> void:
	# Balancing-Grenzen: Krieger robuster als Magier, Magier mehr Mana.
	for class_id: String in ClassRegistry.class_ids():
		var c := CharacterGenerator.build_preset("full")[0]
		c = CharacterGenerator.create("X", class_id)
		c.add_xp(ClassRegistry.xp_for_level(20))
		assert_eq(c.level, 20)
		assert_between(c.hp_max, 40, 250, class_id)
	var w := CharacterGenerator.create("W", "warrior")
	var m := CharacterGenerator.create("M", "mage")
	w.add_xp(ClassRegistry.xp_for_level(20))
	m.add_xp(ClassRegistry.xp_for_level(20))
	assert_gt(w.hp_max, m.hp_max * 2)
	assert_gt(m.mp_max, 60)
