extends GutTest


func test_shipped_spells_valid() -> void:
	var res := SpellData.load_dir()
	assert_eq(res["errors"], [], "Fehler in data/spells")
	assert_gt(res["spells"].size(), 30)


func test_minimum_per_school() -> void:
	for school in ["fire", "ice", "lightning", "arcane"]:
		var n := Spells.list_spells(school, "", "combat").size()
		assert_gte(n, 4, "Schule %s braucht >= 4 Kampfzauber" % school)
	var support := 0
	for id in Spells.list_spells("", "cleric"):
		if Spells.get_spell(id)["category"] in ["healing", "protection", "support"]:
			support += 1
	assert_gte(support, 8)


func test_normalize_defaults_and_effect_array() -> void:
	var s := SpellData.normalize({"id": "x", "effect": {"type": "heal", "power": 1}}, "holy")
	assert_eq(s["school"], "holy")
	assert_eq(s["name"], "x")
	assert_typeof(s["effect"], TYPE_ARRAY)
	assert_eq(s["effect"].size(), 1)
	assert_eq(SpellData.validate(s), [])


func test_validate_reports_errors() -> void:
	var s := SpellData.normalize({"id": "bad", "school": "chaos", "target": "moon", "effect": {}})
	var errs := SpellData.validate(s)
	assert_gte(errs.size(), 3)


func test_contract_fields_present() -> void:
	var s := Spells.get_spell("fireball")
	for key in [
		"id",
		"name",
		"school",
		"level",
		"mp_cost",
		"target",
		"context",
		"effect",
		"classes",
		"icon",
		"vfx",
		"sfx"
	]:
		assert_true(s.has(key), "Feld %s fehlt" % key)
	assert_eq(Spells.get_spell("nope"), {})


func test_every_school_has_a_german_name() -> void:
	for school: String in SpellData.SCHOOLS:
		var label := str(SpellData.SCHOOL_NAMES.get(school, ""))
		assert_false(label.is_empty(), school)
		assert_ne(label, school)
