extends GutTest
## Charakter-Generator-Logik (#31).


func test_base_attributes_include_race_and_class() -> void:
	var a := CharacterGenerator.base_attributes("dwarf", "warrior")
	# 8 + Zwerg 2 + Krieger 2
	assert_eq(a["str"], 12)
	assert_eq(a["con"], 13)
	assert_eq(a["int"], 6)


func test_roll_in_range() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in 50:
		assert_between(CharacterGenerator.roll_bonus_points(rng), 6, 18)


func test_requirements() -> void:
	var a := CharacterGenerator.base_attributes("human", "warrior")
	assert_false(CharacterGenerator.meets_requirements("warrior", a))
	assert_eq(CharacterGenerator.missing_requirements("warrior", a), {"str": 11})
	a["str"] = 11
	assert_true(CharacterGenerator.meets_requirements("warrior", a))


func test_auto_distribute_spends_all_and_meets_requirements() -> void:
	for class_id: String in ClassRegistry.class_ids():
		for race_id: String in ClassRegistry.race_ids():
			var spent := CharacterGenerator.auto_distribute(race_id, class_id, 12)
			var total := 0
			for k: String in spent:
				total += int(spent[k])
			assert_eq(total, 12, "%s/%s" % [race_id, class_id])
			var attrs := CharacterGenerator.final_attributes(race_id, class_id, spent)
			assert_true(CharacterGenerator.meets_requirements(class_id, attrs), class_id)


func test_create_character() -> void:
	var c := CharacterGenerator.create("Pip", "rogue", "halfling")
	assert_eq(c.display_name, "Pip")
	assert_eq(c.row, 1)
	assert_eq(c.get_skill_rank("pick_locks"), 1)
	assert_eq(c.equipment["weapon"], "short_bow")
	assert_eq(c.hp, c.hp_max)
	assert_ne(c.id, "")
	var c2 := CharacterGenerator.create("Pip", "rogue", "halfling")
	assert_ne(c.id, c2.id)


func test_validate_party() -> void:
	var v := CharacterGenerator.validate_party([])
	assert_false(v["ok"])
	var mages: Array = []
	for i in 2:
		var m := CharacterGenerator.create("M%d" % i, "mage")
		m.attributes["int"] = 14
		mages.append(m)
	v = CharacterGenerator.validate_party(mages)
	assert_true(v["ok"], str(v["errors"]))
	assert_eq(v["warnings"].size(), 3)
	mages[1].display_name = "m0"
	v = CharacterGenerator.validate_party(mages)
	assert_false(v["ok"])
	var too_many := CharacterGenerator.build_preset("full")
	too_many.append(CharacterGenerator.create("Extra", "warrior"))
	assert_false(CharacterGenerator.validate_party(too_many)["ok"])


func test_front_row_limit_validated() -> void:
	var p := CharacterGenerator.build_preset("full")
	p[3].row = 0
	var v := CharacterGenerator.validate_party(p)
	assert_false(v["ok"])
