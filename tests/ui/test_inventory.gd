extends GutTest
## Inventar & Ausrüstung (#18): Logik (ausrüsten, ablegen, benutzen, verkaufen)
## und Fenster (Drag & Drop-Handler, Klick-Alternative).

var party: Object
var brann: Object


func before_all() -> void:
	UiData.force_mocks = true


func after_all() -> void:
	UiData.force_mocks = false
	UiData.reset_mocks()


func before_each() -> void:
	UiData.reset_mocks()
	party = UiData.party()
	brann = party.members[0]


func test_items_loaded_from_mock_data() -> void:
	var item := UiData.item_data("long_sword")
	assert_eq(item.name, "Langschwert")
	assert_eq(UiData.item_data("gibts_nicht").type, "misc")


func test_inventory_items_listing() -> void:
	var ids := UiData.inventory_items().map(func(e: Dictionary) -> String: return e.id)
	assert_has(ids, "healing_potion")
	assert_eq(UiData.inventory_items()[0].count, 3)


func test_slot_accepts() -> void:
	var sword := UiData.item_data("long_sword")
	assert_true(UiInventoryLogic.slot_accepts("hand_r", sword))
	assert_true(UiInventoryLogic.slot_accepts("hand_l", sword))
	assert_false(UiInventoryLogic.slot_accepts("head", sword))
	assert_true(UiInventoryLogic.slot_accepts("ring_2", {"slot": "ring"}))


func test_equip_swaps_with_inventory() -> void:
	assert_true(UiInventoryLogic.equip(brann, "long_sword", "hand_r"))
	assert_eq(brann.equipment.hand_r, "long_sword")
	assert_eq(party.inventory.count("long_sword"), 0)
	assert_eq(party.inventory.count("short_sword"), 1, "altes Schwert zurück ins Inventar")


func test_equip_requirements() -> void:
	var mira: Object = party.members[3]  # Stärke 7
	var problem := UiInventoryLogic.equip_problem(mira, UiData.item_data("long_sword"))
	assert_string_contains(problem, "Stärke")
	assert_false(UiInventoryLogic.equip(mira, "long_sword"))
	assert_false(UiInventoryLogic.equip(brann, "healing_potion"), "Trank nicht ausrüstbar")


func test_unequip_returns_item() -> void:
	assert_true(UiInventoryLogic.unequip(brann, "body"))
	assert_false(brann.equipment.has("body"))
	assert_eq(party.inventory.count("leather_armor"), 1)


func test_move_equipped_between_hands() -> void:
	assert_true(UiInventoryLogic.move_equipped(brann, "hand_r", "hand_l"))
	assert_eq(brann.equipment.hand_l, "short_sword")
	assert_false(brann.equipment.has("hand_r"))


func test_use_potion_heals_and_consumes() -> void:
	brann.hp = 10
	assert_true(UiInventoryLogic.use_item(brann, "healing_potion"))
	assert_eq(brann.hp, 25)
	assert_eq(party.inventory.count("healing_potion"), 2)
	assert_false(UiInventoryLogic.use_item(brann, "long_sword"))


func test_drop_and_keys() -> void:
	assert_true(UiInventoryLogic.drop_item("torch"))
	assert_eq(party.inventory.count("torch"), 1)
	assert_false(UiInventoryLogic.drop_item("rusty_key"), "Schlüssel bleiben")


func test_sell_adds_gold() -> void:
	var before: int = party.gold
	assert_true(UiInventoryLogic.sell_item("long_sword"))
	assert_eq(party.gold, before + 45)


func test_screen_drag_and_drop() -> void:
	var host := UiScreenHost.new()
	add_child_autofree(host)
	var scr: UiInventoryScreen = host.open("inventory", 0)
	assert_true(scr.is_open)
	assert_true(Game.is_input_blocked())
	var head_slot: UiItemSlot = scr._equip_slots["head"]
	var data := {"kind": "inventory", "slot_id": 4, "item_id": "leather_cap"}
	assert_true(scr.can_drop(head_slot, data))
	assert_false(scr.can_drop(scr._equip_slots["feet"], data))
	scr.handle_drop(head_slot, data)
	assert_eq(brann.equipment.head, "leather_cap")
	# Ausrüstung zurück ins Inventar ziehen
	var back := {"kind": "equip", "slot_id": "head", "item_id": "leather_cap"}
	assert_true(scr.can_drop(scr._inv_slots[0], back))
	scr.handle_drop(scr._inv_slots[0], back)
	assert_false(brann.equipment.has("head"))
	scr.close()
	assert_false(Game.is_input_blocked())


func test_screen_click_alternative() -> void:
	var host := UiScreenHost.new()
	add_child_autofree(host)
	var scr: UiInventoryScreen = host.open("inventory", 0)
	var cap_slot: UiItemSlot
	for s in scr._inv_slots:
		if s.item_id == "leather_cap":
			cap_slot = s
	scr._on_slot_clicked(cap_slot)
	assert_eq(scr.selected_slot, cap_slot)
	scr._on_slot_clicked(scr._equip_slots["head"])
	assert_eq(brann.equipment.get("head", ""), "leather_cap")
	scr.close()


func test_tooltip_compares_with_equipped() -> void:
	var text := UiTooltip.item_text(UiData.item_data("long_sword"), UiData.item_data("short_sword"))
	assert_string_contains(text, "Langschwert")
	assert_string_contains(text, "(+2)")
	assert_string_contains(text, "Benötigt Stärke 12")
