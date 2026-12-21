extends GutTest
## 24-px-Icons (#80): Felder zeichnen Icons unskaliert, Inventar und Zauberbuch
## passen damit in die Mitte des Spielrahmens.

const CENTER := Vector2(400, 250)


func after_each() -> void:
	UiData.force_mocks = false
	UiData.reset_mocks()


func test_item_icons_fit_into_slot() -> void:
	for id: String in ItemDB.all_ids():
		var icon := ItemDB.get_icon(id)
		if icon == null:
			continue
		var s := icon.get_size()
		assert_true(s.x <= UiItemSlot.SIZE - 2 and s.y <= UiItemSlot.SIZE - 2, "%s: %s" % [id, s])


func test_doll_slots_do_not_overlap() -> void:
	for layout: Dictionary in [UiInventoryScreen.DOLL_REAL, UiInventoryScreen.DOLL]:
		var rects: Array[Rect2] = []
		for slot: String in layout:
			var r := Rect2(layout[slot], Vector2.ONE * UiItemSlot.SIZE)
			for other in rects:
				assert_false(r.intersects(other), "%s überlappt" % slot)
			rects.append(r)


func test_inventory_fits_center_and_info_is_readable() -> void:
	UiData.force_mocks = true
	UiData.reset_mocks()
	var scr := UiInventoryScreen.new()
	add_child_autofree(scr)
	scr.fit_to(Rect2(Vector2.ZERO, CENTER))
	scr.setup({"member": 0, "shop": true})  # mit Verkaufen-Knopf: breiteste Reihe
	scr.open()
	UiData.force_mocks = false
	await wait_process_frames(3)
	var bottom := scr._btn_drop.get_global_rect().end.y - scr.global_position.y
	assert_lte(bottom, CENTER.y - 2.0, "Knöpfe liegen im Fenster")
	var win := scr.get_node("Window") as Control
	assert_lte(win.size.x, CENTER.x, "Fenster nicht breiter als die Mitte")
	for id: String in ItemDB.all_ids():
		scr._info.text = UiTooltip.item_text(ItemDB.get_item(id), {}).replace("\n", " · ")
		await wait_process_frames(1)
		assert_lte(float(scr._info.get_content_height()), scr._info.size.y, "Info zu lang: " + id)
	scr.close()


func test_spell_menu_fits_center() -> void:
	var menu: SpellMenu = load("res://scenes/spells/spell_menu.tscn").instantiate()
	add_child_autofree(menu)
	await wait_process_frames(2)
	assert_true(menu.size.x <= CENTER.x and menu.size.y <= CENTER.y, str(menu.size))
