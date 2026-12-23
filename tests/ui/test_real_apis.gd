extends GutTest
## UI gegen die echten Bereichs-APIs (Party/Character/ItemDB, Idle, Spells, Dialog)
## nach dem Merge von claude/integration – ohne Mocks.

const MAIN_SCENE := preload("res://scenes/main/main.tscn")

var host: UiScreenHost
var warrior: Character


func before_each() -> void:
	UiData.force_mocks = false
	Game.reset()
	Party.start_new_party(CharacterGenerator.build_preset("classic"))
	for c: Character in Party.members:
		if c.class_id == "warrior":
			warrior = c
	host = UiScreenHost.new()
	add_child_autofree(host)


func after_each() -> void:
	Party.reset()
	Game.reset()


func test_uses_real_party_and_slots() -> void:
	assert_true(UiData.has_real_party())
	assert_eq(UiData.party(), Party)
	assert_true(UiData.slots().has("weapon"))
	assert_eq(UiData.attribute_name("dex"), ClassRegistry.attribute_name("dex"))
	assert_eq(UiData.item_data("long_sword").get("slot"), "weapon")
	assert_false(UiData.inventory_items().is_empty(), "Startausrüstung")


func test_equip_via_party() -> void:
	assert_not_null(warrior)
	Party.inventory.add_item("long_sword", 1)
	assert_eq(UiInventoryLogic.equip_problem(warrior, UiData.item_data("long_sword")), "")
	assert_true(UiInventoryLogic.equip(warrior, "long_sword"))
	assert_eq(warrior.equipment.get("weapon"), "long_sword")
	assert_true(UiInventoryLogic.unequip(warrior, "weapon"))
	assert_false(warrior.equipment.has("weapon"))
	assert_true(Party.inventory.has("long_sword"))


func test_class_restriction_shown() -> void:
	var mage: Character
	for c: Character in Party.members:
		if c.class_id == "mage":
			mage = c
	if mage == null:
		pass_test("kein Magier im Preset")
		return
	var problem := UiInventoryLogic.equip_problem(mage, UiData.item_data("plate_armor"))
	assert_string_contains(problem, "kann das nicht tragen")


func test_use_potion_via_party() -> void:
	Party.inventory.add_item("potion_heal", 1)
	warrior.hp = 1
	assert_true(UiInventoryLogic.use_item(warrior, "potion_heal"))
	assert_gt(warrior.hp, 1)


func test_inventory_screen_real_doll() -> void:
	var scr: UiInventoryScreen = host.open("inventory", 0)
	assert_true(scr._equip_slots.has("weapon"))
	assert_false(scr._equip_slots.has("hand_r"))
	assert_string_contains(scr._gold.text, "Last")
	scr.close()


func test_character_sheet_real() -> void:
	var rows := UiCharacterScreen.derived_rows(warrior)
	var names := rows.map(func(r: Array) -> String: return r[0])
	assert_has(names, "Treffer %")
	assert_gt(UiCharacterScreen.xp_for_next(warrior), warrior.xp)
	var scr: UiCharacterScreen = host.open("character", 0)
	assert_true(scr.is_open)
	scr.close()


func test_level_up_spends_points() -> void:
	warrior.attribute_points = 2
	var before := int(warrior.attributes.str)
	var idx := Party.members.find(warrior)
	var dlg: UiLevelUpDialog = host.open("level_up", idx)
	dlg.add_attr("str", 1)
	dlg.add_attr("str", 1)
	dlg.apply()
	assert_eq(int(warrior.attributes.str), before + 2)
	assert_eq(warrior.attribute_points, 0)


func test_level_up_signal_opens_dialog() -> void:
	var main: Node = MAIN_SCENE.instantiate()
	add_child_autofree(main)
	await wait_process_frames(2)
	var layout: GameLayout = main.get_node("GameLayout")
	Dialog.end()  # Beobachtung am Startplatz schließen
	var c: Character = Party.members[0]
	c.add_xp(ClassRegistry.xp_for_level(2))
	await wait_process_frames(2)
	assert_true(layout.screens.is_open("level_up"))
	layout.screens.close_all()


func test_party_wiped_shows_game_over() -> void:
	var main: Node = MAIN_SCENE.instantiate()
	add_child_autofree(main)
	await wait_process_frames(2)
	var layout: GameLayout = main.get_node("GameLayout")
	Dialog.end()  # Beobachtung am Startplatz schließen
	Events.party_wiped.emit()
	assert_true(layout.screens.is_open("game_over"))
	var go: UiGameOverScreen = layout.screens.get_screen("game_over")
	go._to_menu()
	assert_eq(Game.mode, Game.Mode.MENU)


func test_rest_uses_party_and_spells() -> void:
	var main: Node = MAIN_SCENE.instantiate()
	add_child_autofree(main)
	await wait_process_frames(2)
	var layout: GameLayout = main.get_node("GameLayout")
	Dialog.end()  # Beobachtung am Startplatz schließen
	warrior.hp = 1
	layout.rest()
	assert_true(layout.screens.is_open("rest"), "erst das Rast-Fenster")
	assert_eq(warrior.hp, 1)
	Survival.rng.seed = 1
	Game.set_flag("debug_no_combat")  # kein Überfall
	layout.rest()
	assert_false(layout.screens.is_open("rest"))
	assert_gt(warrior.hp, 1)


func test_idle_upgrades_from_engine() -> void:
	assert_true(UiData.has_real_idle())
	var ups := UiIdleScreen.upgrades_of(Idle)
	assert_false(ups.is_empty())
	assert_true(ups[0].has("cost"))
	assert_false(UiIdleScreen.resource_order(Idle).is_empty())
	assert_eq(UiData.resource_name("gold"), Idle.engine.resource_name("gold"))
	var scr: UiIdleScreen = host.open("idle")
	assert_eq(scr._upg_rows.size(), ups.size())
	scr.close()


func test_offline_report_uses_lines() -> void:
	var text := UiOfflineReport.report_text(
		{"lines": ["Willkommen zurück! Du warst 1 h weg.", "+5 Gold"], "gains": {"gold": 5.0}}
	)
	assert_string_contains(text, "+5 Gold")
	assert_eq(text.count("Gold"), 1, "keine doppelten Gewinne")


func test_spellbook_screen_wraps_spell_menu() -> void:
	var scr: UiSpellbookScreen = host.open("spellbook")
	assert_not_null(scr.menu)
	assert_true(scr.menu.visible)
	assert_true(Game.is_input_blocked())
	scr.menu.call("close")
	assert_false(scr.is_open)
	assert_false(Game.is_input_blocked())


func test_layout_mounts_dialog_and_journal() -> void:
	var main: Node = MAIN_SCENE.instantiate()
	add_child_autofree(main)
	await wait_process_frames(2)
	var layout: GameLayout = main.get_node("GameLayout")
	Dialog.end()  # Beobachtung am Startplatz schließen
	assert_not_null(layout.dialog_box)
	assert_not_null(layout.journal)
	assert_eq(layout.dialog_box.get_parent(), layout.text_host, "Dialog im unteren Rand")
	layout.open_journal()
	assert_true(layout.journal.call("is_open"))
	layout.journal.call("close")


func test_combat_defeat_shows_game_over() -> void:
	var main: Node = MAIN_SCENE.instantiate()
	add_child_autofree(main)
	await wait_process_frames(2)
	var layout: GameLayout = main.get_node("GameLayout")
	Dialog.end()  # Beobachtung am Startplatz schließen
	assert_not_null(layout.combat_ui, "Kampf-UI eingebunden")
	assert_eq(layout.combat_ui.get_parent(), layout.full_overlay)
	assert_eq(layout.combat_ui.get("view_rect"), Rect2(120, 36, 400, 218))
	Game.mode = Game.Mode.COMBAT
	assert_true(layout.party_bar.visible, "Party-Panels bleiben im Kampf")
	assert_false(layout.message_log.is_visible_in_tree(), "kein doppeltes Log im Kampf")
	assert_eq(layout.bottom.mode, UiBottomBar.Mode.COMBAT)
	var menu: Rect2 = layout.combat_ui.get("menu_rect")
	var clog: Rect2 = layout.combat_ui.get("log_rect")
	var view := layout.dungeon_view.get_global_rect()
	assert_eq(menu.get_center().x, view.get_center().x, "Befehle mittig (#84)")
	assert_true(clog.end.y <= menu.position.y, "Kampf-Log über den Befehlen")
	assert_true(layout.bottom.get_global_rect().encloses(menu), "Befehle im unteren Rand")
	Game.mode = Game.Mode.EXPLORE
	assert_true(layout.message_log.is_visible_in_tree())
	assert_eq(layout.bottom.mode, UiBottomBar.Mode.CONTROLS)
	Events.combat_ended.emit({"result": "defeat"})
	await wait_process_frames(1)
	assert_true(layout.screens.is_open("game_over"))
	layout.screens.close_all()


func test_combat_bar_without_combat_is_harmless() -> void:
	var main: Node = MAIN_SCENE.instantiate()
	add_child_autofree(main)
	await wait_process_frames(2)
	var layout: GameLayout = main.get_node("GameLayout")
	Dialog.end()  # Beobachtung am Startplatz schließen
	if Combat.in_combat():
		Combat.finish()
	if Combat.in_combat():
		pass_test("Kampf läuft noch aus einem anderen Test")
		return
	layout.combat_action("attack")
	assert_false(Combat.in_combat(), "ohne Kampf passiert nichts")


func test_auto_preset_selection() -> void:
	var presets := UiCharacterScreen.auto_presets()
	assert_gt(presets.size(), 1)
	var scr: UiCharacterScreen = host.open("character", 0)
	assert_true(scr._auto_box.visible)
	scr._on_auto_selected(1)
	var c: Character = Party.members[0]
	assert_eq(UiCharacterScreen.auto_choice[str(c.id)], presets[1].id)
	assert_false(Combat.get_auto_rules(c).is_empty())
	scr.close()
