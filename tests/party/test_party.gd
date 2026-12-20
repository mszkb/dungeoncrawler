extends GutTest
## Party-Autoload: Mitglieder, Formation, Inventar, Rasten, Kampfbelohnung, Savegame (#25).

var _old_dir: String


func before_each() -> void:
	Party.reset()
	Game.mode = Game.Mode.EXPLORE
	_old_dir = SaveSystem.save_dir
	SaveSystem.save_dir = "user://test_saves/"


func after_each() -> void:
	Party.reset()
	Game.reset()
	SaveSystem.delete_save(8)
	SaveSystem.save_dir = _old_dir


func _start(preset := "classic") -> void:
	Party.start_new_party(CharacterGenerator.build_preset(preset))


func test_start_new_party() -> void:
	watch_signals(Events)
	_start()
	assert_eq(Party.size(), 4)
	assert_eq(Party.get_front_row().size(), 2)
	assert_eq(Party.get_back_row().size(), 2)
	assert_eq(Party.gold, 100)
	assert_eq(Party.inventory.count("ration"), 8)
	assert_eq(Party.inventory.count("potion_minor_heal"), 4)
	assert_signal_emitted(Events, "party_changed")


func test_max_six_and_front_limit() -> void:
	_start("full")
	assert_eq(Party.size(), 6)
	assert_true(Party.is_full())
	assert_false(Party.add_member(CharacterGenerator.create("X", "warrior")))
	assert_eq(Party.get_front_row().size(), 3)
	var back: Character = Party.get_back_row()[0]
	assert_false(Party.set_row(back.id, 0))
	var front: Character = Party.get_front_row()[0]
	assert_true(Party.set_row(front.id, 1))
	assert_true(Party.set_row(back.id, 0))


func test_add_member_front_full_goes_back() -> void:
	for i in 4:
		var c := CharacterGenerator.create("W%d" % i, "warrior")
		Party.add_member(c)
	assert_eq(Party.get_front_row().size(), 3)
	assert_eq(Party.members[3].row, 1)


func test_remove_and_swap() -> void:
	_start()
	var a := Party.members[0]
	var d := Party.members[3]
	assert_true(Party.swap_members(a.id, d.id))
	assert_eq(Party.members[0], d)
	assert_eq(d.row, 0)
	assert_eq(a.row, 1)
	assert_eq(Party.remove_member(a.id), a)
	assert_eq(Party.size(), 3)
	assert_null(Party.get_member(a.id))


func test_character_changed_forwarded_and_disconnected() -> void:
	_start()
	var c := Party.members[0]
	watch_signals(Events)
	c.take_damage(1)
	assert_signal_emitted_with_parameters(Events, "character_changed", [c])
	Party.remove_member(c.id)
	assert_eq(c.changed.get_connections().size(), 0)


func test_auto_formation() -> void:
	_start("full")
	for c in Party.members:
		c.row = 1
	Party.auto_formation()
	var front := Party.get_front_row()
	assert_eq(front.size(), 3)
	for c in front:
		assert_ne(c.class_id, "mage")


func test_wipe_emits_once() -> void:
	_start()
	watch_signals(Events)
	for c in Party.members:
		c.take_damage(9999)
	assert_true(Party.is_wiped())
	assert_signal_emit_count(Events, "party_wiped", 1)


func test_award_xp_splits_among_alive() -> void:
	_start()
	Party.members[3].take_damage(9999)
	Party.award_xp(300)
	assert_eq(Party.members[0].xp, 100)
	assert_eq(Party.members[0].level, 2)
	assert_eq(Party.members[3].xp, 0)


func test_combat_victory_awards_loot() -> void:
	_start()
	watch_signals(Party)
	Events.combat_ended.emit(
		{"result": "victory", "xp": 400, "loot": ["gem", {"id": "gold", "count": 25}], "gold": 5}
	)
	assert_eq(Party.members[0].xp, 100)
	assert_eq(Party.inventory.count("gem"), 1)
	assert_eq(Party.gold, 130)
	assert_signal_emitted(Party, "character_leveled_up")
	Events.combat_ended.emit({"result": "fled", "xp": 400, "loot": ["gem"]})
	assert_eq(Party.inventory.count("gem"), 1)


func test_equip_from_inventory() -> void:
	_start()
	var w := Party.members[0]
	Party.inventory.add_item("long_sword")
	assert_true(Party.equip(w, "long_sword"))
	assert_eq(w.equipment["weapon"], "long_sword")
	assert_eq(Party.inventory.count("long_sword"), 0)
	assert_eq(Party.inventory.count("short_sword"), 1)
	assert_false(Party.equip(w, "long_sword"))
	assert_true(Party.unequip(w, "offhand"))
	assert_eq(Party.inventory.count("wooden_shield"), 1)
	var mage := Party.members[3]
	Party.inventory.add_item("plate_armor")
	assert_false(Party.equip(mage, "plate_armor"))
	assert_eq(Party.inventory.count("plate_armor"), 1)


func test_use_items() -> void:
	_start()
	var w := Party.members[0]
	var r := Party.use_item("potion_minor_heal", w)
	assert_false(r["ok"])
	assert_eq(Party.inventory.count("potion_minor_heal"), 4)
	w.take_damage(10)
	r = Party.use_item("potion_minor_heal", w)
	assert_true(r["ok"])
	assert_eq(w.hp, w.hp_max)
	assert_eq(Party.inventory.count("potion_minor_heal"), 3)
	w.status["poison"] = {"turns": 3, "power": 1, "source": "x"}
	Party.inventory.add_item("antidote")
	assert_true(Party.use_item("antidote", w)["ok"])
	assert_false(w.has_status("poison"))
	w.take_damage(9999)
	Party.inventory.add_item("scroll_revive")
	assert_true(Party.use_item("scroll_revive", w)["ok"])
	assert_true(w.is_alive())
	assert_eq(w.hp, ceili(w.hp_max * 0.25))
	assert_false(Party.use_item("gem", w)["ok"])


func test_rest() -> void:
	_start()
	var w := Party.members[0]
	var m := Party.members[3]
	w.take_damage(10)
	m.spend_mp(5)
	m.status["sleep"] = {"turns": 2, "power": 1, "source": "x"}
	watch_signals(Party)
	var r := Party.rest()
	assert_true(r["ok"], r["text"])
	assert_eq(w.hp, w.hp_max)
	assert_eq(m.mp, m.mp_max)
	assert_false(m.has_status("sleep"))
	assert_eq(Party.inventory.count("ration"), 4)
	assert_signal_emitted(Party, "rested")
	Party.inventory.remove_item("ration", 4)
	assert_false(Party.rest()["ok"])


func test_no_rest_in_combat() -> void:
	_start()
	Game.mode = Game.Mode.COMBAT
	assert_eq(Party.rest_block_reason(), "Nicht im Kampf.")


func test_revive_in_temple_costs_gold() -> void:
	_start()
	var w := Party.members[0]
	w.take_damage(9999)
	assert_eq(Party.revive_cost(w), 50)
	assert_true(Party.revive(w, true))
	assert_eq(Party.gold, 50)
	assert_true(w.is_alive())


func test_skill_check_uses_best_member() -> void:
	_start("explorer")
	var rogue := Party.best_at("pick_locks")
	assert_eq(rogue.class_id, "rogue")
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var res := Party.skill_check("pick_locks", 0, rng)
	assert_eq(res["character"], rogue)
	assert_eq(res["chance"], rogue.skill_chance("pick_locks"))
	Party.reset()
	_start("classic")
	assert_null(Party.best_at("pick_locks"))
	assert_false(Party.skill_check("pick_locks")["success"])


func test_pick_up() -> void:
	_start()
	watch_signals(Events)
	Party.pick_up("gem", 2)
	Party.pick_up("gold", 10)
	assert_eq(Party.inventory.count("gem"), 2)
	assert_eq(Party.gold, 110)
	assert_signal_emitted_with_parameters(Events, "item_picked_up", ["gold", 10])


func test_biome_from_map() -> void:
	var map := DungeonMap.new()
	map.biome = "forest"
	Events.map_loaded.emit(map)
	assert_eq(Character.current_biome, "forest")
	Character.current_biome = ""


func test_save_load_roundtrip() -> void:
	_start()
	Party.members[0].add_xp(150)
	Party.members[1].take_damage(4)
	Party.inventory.add_item("gem", 3)
	Party.set_gold(77)
	var before := Party.save_data()
	assert_eq(SaveSystem.save_game(8), OK)
	Party.reset()
	assert_eq(Party.size(), 0)
	assert_eq(SaveSystem.load_game(8), OK)
	assert_eq(Party.size(), 4)
	assert_eq(Party.gold, 77)
	assert_eq(Party.inventory.count("gem"), 3)
	assert_eq(Party.members[0].level, 2)
	assert_eq(Party.save_data(), before)
