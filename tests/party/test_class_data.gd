extends GutTest
## Datenintegrität: Klassen, Völker, Fähigkeiten, Items, Presets.


func test_four_classes_loaded() -> void:
	for id in ["warrior", "mage", "cleric", "rogue"]:
		assert_true(ClassRegistry.has_class(id), id)
	assert_false(ClassRegistry.has_class("progression"))


func test_class_references_are_valid() -> void:
	for class_id: String in ClassRegistry.class_ids():
		var cd := ClassRegistry.get_class_data(class_id)
		for e: Dictionary in cd.get("skill_tree", []):
			assert_false(ClassRegistry.get_skill(e["skill"]).is_empty(), e["skill"])
			for req: String in e.get("requires", []):
				assert_false(ClassRegistry.skill_tree_entry(class_id, req).is_empty(), req)
		for s: String in cd.get("start_skills", {}):
			assert_false(ClassRegistry.skill_tree_entry(class_id, s).is_empty(), s)
		for slot: String in cd.get("start_equipment", {}):
			var item_id: String = cd["start_equipment"][slot]
			assert_true(ItemDB.has_item(item_id), item_id)
			assert_eq(ItemDB.get_item(item_id)["slot"], slot, item_id)
		for item_id: String in cd.get("start_items", {}):
			assert_true(ItemDB.has_item(item_id), item_id)


func test_start_equipment_allowed_for_class() -> void:
	for class_id: String in ClassRegistry.class_ids():
		var c := CharacterGenerator.create("Test", class_id)
		var start: Dictionary = c.class_data()["start_equipment"]
		for slot: String in start:
			assert_true(c.can_equip(start[slot]), "%s: %s" % [class_id, start[slot]])
		assert_eq(c.equipment.size(), start.size())


func test_items_follow_contract() -> void:
	assert_gt(ItemDB.all_ids().size(), 20)
	for id: String in ItemDB.all_ids():
		var it := ItemDB.get_item(id)
		for key in ["id", "name", "type", "slot", "icon", "value", "stats"]:
			assert_true(it.has(key), "%s.%s" % [id, key])
		assert_true(it["type"] in ItemDB.TYPES, id)
		if it["type"] in ["weapon", "armor"]:
			assert_true(it["slot"] in ItemDB.SLOTS, id)
		if it["type"] == "consumable":
			assert_true(it.has("use"), id)


func test_presets_valid() -> void:
	for pid: String in ClassRegistry.preset_ids():
		var members := CharacterGenerator.build_preset(pid)
		assert_gt(members.size(), 3, pid)
		var v := CharacterGenerator.validate_party(members)
		assert_true(v["ok"], "%s: %s" % [pid, v["errors"]])


func test_spell_assignment() -> void:
	assert_eq(ClassRegistry.spell_schools("mage"), ["fire", "ice", "lightning", "arcane"])
	assert_eq(ClassRegistry.max_spell_level("mage", 1), 1)
	assert_eq(ClassRegistry.max_spell_level("mage", 4), 2)
	assert_eq(ClassRegistry.max_spell_level("warrior", 20), 0)
	assert_eq(ClassRegistry.max_spell_level("rogue", 7), 0)
	assert_eq(ClassRegistry.max_spell_level("rogue", 8), 1)
	assert_true("holy" in ClassRegistry.spell_schools("cleric"))


func test_xp_curve_monotonic() -> void:
	assert_eq(ClassRegistry.xp_for_level(1), 0)
	assert_eq(ClassRegistry.xp_for_level(2), 100)
	for lvl in range(2, ClassRegistry.max_level() + 1):
		assert_gt(ClassRegistry.xp_for_level(lvl), ClassRegistry.xp_for_level(lvl - 1))
	assert_eq(ClassRegistry.level_for_xp(0), 1)
	assert_eq(ClassRegistry.level_for_xp(100), 2)
	assert_eq(ClassRegistry.level_for_xp(99999999), ClassRegistry.max_level())


func test_titles() -> void:
	assert_eq(ClassRegistry.title_for("warrior", 1), "Rekrut")
	assert_eq(ClassRegistry.title_for("warrior", 7), "Kämpe")


func test_spell_tables_consistent() -> void:
	# spell_levels (Party) und spell_progression (Zauber) müssen dasselbe sagen.
	for class_id: String in ClassRegistry.class_ids():
		var prog: Array = ClassRegistry.get_class_data(class_id).get("spell_progression", [])
		if prog.is_empty():
			assert_eq(ClassRegistry.max_spell_level(class_id, 20), 0, class_id)
			continue
		for lvl in range(1, 21):
			var expected := 0
			for i in prog.size():
				if lvl >= int(prog[i]):
					expected = i + 1
			assert_eq(
				ClassRegistry.max_spell_level(class_id, lvl), expected, "%s L%d" % [class_id, lvl]
			)
