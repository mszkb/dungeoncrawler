extends GutTest


func test_add_remove_count() -> void:
	var inv := Inventory.new()
	watch_signals(inv)
	inv.add_item("potion_heal", 3)
	assert_eq(inv.count("potion_heal"), 3)
	assert_signal_emitted_with_parameters(inv, "changed", ["potion_heal", 3])
	assert_false(inv.remove_item("potion_heal", 4))
	assert_eq(inv.count("potion_heal"), 3)
	assert_true(inv.remove_item("potion_heal", 3))
	assert_eq(inv.count("potion_heal"), 0)
	assert_true(inv.is_empty())


func test_list_filter_weight_value() -> void:
	var inv := Inventory.new()
	inv.add_item("dagger", 2)
	inv.add_item("potion_heal", 1)
	assert_eq(inv.list_ids(), ["dagger", "potion_heal"])
	assert_eq(inv.list_ids("weapon"), ["dagger"])
	assert_almost_eq(inv.total_weight(), 2.5, 0.001)
	assert_eq(inv.total_value(), 61)


func test_roundtrip() -> void:
	var inv := Inventory.new()
	inv.add_item("gem", 5)
	var inv2 := Inventory.new()
	inv2.from_dict(JSON.parse_string(JSON.stringify(inv.to_dict())))
	assert_eq(inv2.count("gem"), 5)


func test_runtime_item_registration() -> void:
	ItemDB.register({"id": "test_thing", "name": "Ding", "type": "misc"})
	assert_true(ItemDB.has_item("test_thing"))
	assert_eq(ItemDB.get_item("test_thing")["stats"], {})
	assert_null(ItemDB.get_icon("test_thing"))


func test_aliases_resolve_to_canonical() -> void:
	assert_true(ItemDB.has_item("healing_potion"))
	assert_eq(ItemDB.get_item("healing_potion")["id"], "potion_heal")
	assert_false(ItemDB.all_ids().has("rations"))
	var inv := Inventory.new()
	inv.add_item("rations", 2)
	inv.add_item("ration", 1)
	assert_eq(inv.count("ration"), 3)
	assert_eq(inv.count("rations"), 3)
	assert_true(inv.remove_item("rations", 3))
	assert_true(inv.is_empty())


func test_story_items_exist() -> void:
	for id in [
		"fog_herb",
		"cage_key",
		"ulf_ring",
		"crowbar",
		"vault_key",
		"healing_potion",
		"mana_potion",
		"torch",
		"rations",
		"names_book",
		"forest_key",
		"cellar_key",
		"wine_key",
		"seal_sun",
		"seal_moon",
		"seal_star",
		"herb",
		"potion_health",
		"potion_antidote",
		"scroll",
		"shield",
		"amulet",
	]:
		assert_true(ItemDB.has_item(id), id)
