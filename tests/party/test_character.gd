extends GutTest
## Character: Stat-Berechnung, Schaden/Heilung, Ausrüstung, Savegame (#24).


func _warrior() -> Character:
	var attrs := {"str": 14, "dex": 10, "con": 14, "int": 8, "wis": 10, "cha": 10}
	return CharacterGenerator.create("Brann", "warrior", "human", attrs)


func after_each() -> void:
	Character.current_biome = ""


func test_manual_character_without_class_keeps_values() -> void:
	var c := Character.new()
	c.hp_max = 30
	c.hp = 30
	c.recalculate()
	assert_eq(c.hp_max, 30)
	assert_true(c.is_alive())


func test_hp_mp_from_class() -> void:
	var w := _warrior()
	# 16 Basis + 0 Volk + 4 Vit-Mod
	assert_eq(w.hp_max, 20)
	assert_eq(w.hp, 20)
	assert_eq(w.mp_max, 0)
	var m := CharacterGenerator.create(
		"Mae", "mage", "human", {"str": 8, "dex": 10, "con": 10, "int": 14, "wis": 10, "cha": 10}
	)
	assert_eq(m.hp_max, 8)
	# 10 Basis + 4 Int-Mod + 2 Robe
	assert_eq(m.mp_max, 16)


func test_derived_stats_formula() -> void:
	var w := _warrior()
	# attack: base 1 + str 0.5*4 + level 0.5 + Klasse 2 + Kurzschwert 1 = 6.5 -> 6
	assert_eq(w.get_stat("attack"), 6)
	# defense: 0 + dex 0 + con 0.25*4 + level 0.25 + Klasse 2 + Leder 2 + Holzschild 1
	# + Schildblock-Rang 1 = 7.25 -> 7
	assert_eq(w.get_stat("defense"), 7)
	assert_eq(w.get_stat("str"), 14)
	assert_eq(w.get_stat("level"), 1)
	assert_eq(w.get_stat("resist_poison"), 8)
	assert_true(w.get_all_stats().has("speed"))


func test_equipment_and_modifiers_change_stats() -> void:
	var w := _warrior()
	var atk := w.get_stat("attack")
	w.add_modifier("bless_test", {"attack": 3, "str": 2})
	assert_eq(w.get_attribute("str"), 16)
	assert_eq(w.get_stat("attack"), atk + 4)
	w.remove_modifier("bless_test")
	assert_eq(w.get_stat("attack"), atk)
	var res := w.equip("long_sword")
	assert_true(res["ok"])
	assert_eq(res["removed"], ["short_sword"])
	assert_eq(w.get_stat("attack"), atk + 1)


func test_status_effects_affect_stats() -> void:
	var w := _warrior()
	var def := w.get_stat("defense")
	w.status["shield"] = {"turns": 3, "power": 4, "source": "spell"}
	assert_eq(w.get_stat("defense"), def + 4)


func test_class_restrictions() -> void:
	var m := CharacterGenerator.create("Mae", "mage")
	assert_false(m.can_equip("plate_armor"))
	assert_false(m.can_equip("long_sword"))
	assert_false(m.can_equip("wooden_shield"))
	assert_true(m.can_equip("dagger"))
	assert_true(m.can_equip("ring_vigor"))
	assert_false(m.equip("plate_armor")["ok"])
	var w := _warrior()
	assert_true(w.can_equip("plate_armor"))
	assert_false(w.can_equip("short_bow"))
	assert_false(w.can_equip("potion_heal"))


func test_two_handed_removes_offhand() -> void:
	var w := _warrior()
	var res := w.equip("battle_axe")
	assert_true(res["ok"])
	assert_has(res["removed"], "short_sword")
	assert_has(res["removed"], "wooden_shield")
	assert_false(w.equipment.has("offhand"))
	res = w.equip("iron_shield")
	assert_eq(res["removed"], ["battle_axe"])
	assert_false(w.equipment.has("weapon"))


func test_take_damage_and_heal() -> void:
	var w := _warrior()
	assert_eq(w.take_damage(5), 5)
	assert_eq(w.hp, 15)
	assert_eq(w.heal(100), 5)
	assert_eq(w.hp, w.hp_max)
	watch_signals(w)
	assert_eq(w.take_damage(999), 20)
	assert_false(w.is_alive())
	assert_signal_emitted(w, "died")
	assert_eq(w.heal(10), 0)
	assert_eq(w.take_damage(5), 0)
	assert_true(w.revive(5))
	assert_eq(w.hp, 5)


func test_resistance_reduces_damage() -> void:
	var w := _warrior()
	w.add_modifier("ring", {"resist_fire": 50})
	assert_eq(w.take_damage(10, "fire"), 5)
	w.add_modifier("ring", {"resist_fire": 200})
	# Deckel 90 % und mindestens 1 Schaden
	assert_eq(w.take_damage(10, "fire"), 1)


func test_mp_spend_restore() -> void:
	var m := CharacterGenerator.create("Mae", "mage")
	var full := m.mp
	assert_true(m.spend_mp(3))
	assert_eq(m.mp, full - 3)
	assert_false(m.spend_mp(999))
	assert_eq(m.restore_mp(99), 3)


func test_berserk_conditional() -> void:
	var w := _warrior()
	w.skills["berserk"] = 2
	var atk := w.get_stat("attack")
	w.hp = 5
	assert_eq(w.get_stat("attack"), atk + 4)


func test_biome_bonus() -> void:
	var r := CharacterGenerator.create("Pip", "rogue")
	var hit := r.get_stat("hit")
	Character.current_biome = "forest"
	assert_eq(r.get_stat("hit"), hit + 5)


func test_row_attack_rules() -> void:
	var w := _warrior()
	w.row = 1
	assert_false(w.can_attack_from_row())
	w.equip("spear")
	assert_eq(w.attack_range(), "reach")
	assert_true(w.can_attack_from_row())
	var r := CharacterGenerator.create("Pip", "rogue")
	assert_eq(r.attack_range(), "ranged")
	assert_eq(r.get_damage_range(), Vector2i(2, 6))
	r.unequip("weapon")
	assert_eq(r.get_damage_range(), Vector2i(1, 2))


func test_utility_skill_chance() -> void:
	var r := CharacterGenerator.create(
		"Pip", "rogue", "human", {"str": 8, "dex": 15, "con": 10, "int": 10, "wis": 8, "cha": 12}
	)
	# 20 + 8*1 + 2*5
	assert_eq(r.skill_chance("pick_locks"), 38)
	var w := _warrior()
	assert_eq(w.skill_chance("pick_locks"), 0)
	assert_eq(w.skill_chance("find_secret"), 10)


func test_can_use_active_skill() -> void:
	var w := _warrior()
	assert_true(w.can_use_skill("shield_block"))
	w.unequip("offhand")
	assert_false(w.can_use_skill("shield_block"))
	assert_false(w.can_use_skill("taunt"))
	var c := CharacterGenerator.create("Os", "cleric")
	assert_true(c.can_use_skill("turn_undead"))
	c.mp = 0
	assert_false(c.can_use_skill("turn_undead"))


func test_spell_interface() -> void:
	var m := CharacterGenerator.create("Mae", "mage")
	assert_true(m.can_cast_school("fire"))
	assert_false(m.can_cast_school("holy"))
	assert_eq(m.max_spell_level(), 1)


func test_dict_roundtrip() -> void:
	var w := _warrior()
	w.xp = 50
	w.take_damage(3)
	w.status["poison"] = {"turns": 2, "power": 1, "source": "spider"}
	w.add_modifier("idle", {"attack": 1})
	var d := w.to_dict()
	var parsed: Dictionary = JSON.parse_string(JSON.stringify(d))
	var c := Character.from_dict(parsed)
	assert_eq(c.to_dict(), d)
	assert_eq(c.get_stat("attack"), w.get_stat("attack"))
