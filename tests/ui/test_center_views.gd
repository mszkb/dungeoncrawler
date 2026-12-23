extends GutTest
## Vollbild-Ansichten in der Mitte (#72): Fenster ersetzen Balken und Ego-Ansicht (400×250),
## Party-Panels und unterer Rand bleiben sichtbar; Kampf-UI im Rahmen.

const CENTER := Rect2(120, 4, 400, 250)
const VIEW := Rect2(120, 36, 400, 218)
const VIEWS := ["inventory", "character", "automap", "idle", "spellbook", "options", "pause"]

var main: Node
var layout: GameLayout


func before_all() -> void:
	UiData.force_mocks = true


func after_all() -> void:
	UiData.force_mocks = false
	UiData.reset_mocks()


func before_each() -> void:
	Game.reset()
	UiData.reset_mocks()
	main = load("res://scenes/main/main.tscn").instantiate()
	add_child_autofree(main)
	await wait_process_frames(2)
	layout = main.get_node("GameLayout")
	Dialog.end()  # Beobachtung am Startplatz schließen


func after_each() -> void:
	layout.screens.close_all()
	Game.mode = Game.Mode.EXPLORE


func test_host_uses_center_rect() -> void:
	assert_eq(layout.screens.content_rect, CENTER)


func test_views_open_in_center() -> void:
	for view: String in VIEWS:
		var s := layout.screens.open(view, 0 if view in ["inventory", "character"] else null)
		assert_not_null(s, view)
		await wait_process_frames(1)
		assert_eq(s.get_global_rect(), CENTER, "%s in der Mitte" % view)
		var win := s.get_node_or_null("Window") as Control
		if win:
			var r := win.get_global_rect()
			assert_true(CENTER.encloses(r), "%s: Fenster %s passt in die Mitte" % [view, r])
		assert_true(layout.party_bar.is_visible_in_tree(), "%s: Party bleibt" % view)
		assert_true(layout.bottom.is_visible_in_tree(), "%s: unterer Rand bleibt" % view)
		layout.screens.close_all()


func test_view_blocks_movement_and_closes() -> void:
	layout.open_inventory()
	assert_true(Game.is_input_blocked())
	layout.screens.close_all()
	assert_false(Game.is_input_blocked())
	assert_true(layout.move_pad.is_visible_in_tree())


func test_journal_in_center() -> void:
	assert_eq(layout.journal.get_parent(), layout.overlay_host)
	layout.open_journal()
	var panel: Control = layout.journal.get_node("Panel")
	assert_true(CENTER.encloses(panel.get_global_rect()), "Journal-Panel in der Mitte")
	layout.journal.call("close")


func test_combat_ui_uses_frame() -> void:
	var cui: Node = layout.combat_ui
	assert_not_null(cui)
	assert_eq(cui.get("view_rect"), VIEW)
	var menu: Rect2 = cui.get("menu_rect")
	var log_r: Rect2 = cui.get("log_rect")
	var bottom := layout.bottom.get_global_rect()
	assert_true(bottom.encloses(menu), "Befehlsmenü im unteren Rand")
	assert_true(bottom.encloses(log_r), "Kampf-Log im unteren Rand")
	assert_false(menu.intersects(log_r), "Menü und Log überlappen nicht")


func test_combat_party_rect_matches_slot() -> void:
	var members := UiData.members()
	var unit := CombatUnit.from_character(members[0])
	var r := layout.combat_party_rect(unit)
	var slot := layout.party_bar.slot_for(members[0])
	assert_true(slot.get_global_rect().encloses(r), "Kampf-Feld im Party-Slot")
	assert_true(r.position.y >= slot.global_position.y + UiPartySlot.PORTRAIT, "Portrait frei")
	assert_eq(layout.combat_party_rect(null), Rect2())


func test_combat_mode_hides_controls_keeps_party() -> void:
	Game.mode = Game.Mode.COMBAT
	assert_eq(layout.bottom.mode, UiBottomBar.Mode.COMBAT)
	assert_false(layout.move_pad.is_visible_in_tree())
	assert_true(layout.party_bar.is_visible_in_tree())
	Game.mode = Game.Mode.EXPLORE
	assert_eq(layout.bottom.mode, UiBottomBar.Mode.CONTROLS)
	assert_true(layout.move_pad.is_visible_in_tree())
