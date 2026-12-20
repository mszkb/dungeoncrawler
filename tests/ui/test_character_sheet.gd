extends GutTest
## Charakterbogen & Level-Up (#19).

var host: UiScreenHost
var brann: Object


func before_all() -> void:
	UiData.force_mocks = true


func after_all() -> void:
	UiData.force_mocks = false
	UiData.reset_mocks()


func before_each() -> void:
	UiData.reset_mocks()
	brann = UiData.members()[0]
	host = UiScreenHost.new()
	add_child_autofree(host)


func test_sheet_rows() -> void:
	var rows := UiCharacterScreen.attribute_rows(brann)
	assert_eq(rows.size(), 6)
	assert_eq(rows[0], ["Stärke", 15])
	var derived := UiCharacterScreen.derived_rows(brann)
	# Angriff = str/2 + level (Mock) + Kurzschwert (+3)
	assert_eq(derived[0], ["Angriff", 7 + 1 + 3])
	assert_string_contains(UiCharacterScreen.equipment_text(brann), "Kurzschwert")
	assert_string_contains(UiCharacterScreen.skills_text(brann), "Sword 3")
	assert_eq(UiCharacterScreen.resistance_rows(brann).size(), 3)


func test_status_text() -> void:
	var ilsa: Object = UiData.members()[1]
	assert_string_contains(UiCharacterScreen.status_text(ilsa), "Vergiftet")
	ilsa.hp = 0
	assert_string_contains(UiCharacterScreen.status_text(ilsa), "tot")


func test_sheet_opens_with_level_button() -> void:
	var scr: UiCharacterScreen = host.open("character", 0)
	assert_true(scr.is_open)
	assert_true(scr._btn_level.visible)
	scr.setup(1)
	scr.refresh()
	assert_false(scr._btn_level.visible, "Ilsa hat keine freien Punkte")
	scr.close()


func test_level_up_allocation() -> void:
	var dlg: UiLevelUpDialog = host.open("level_up", 0)
	assert_eq(dlg.remaining_attr(), 3)
	dlg.add_attr("str", 1)
	dlg.add_attr("str", 1)
	dlg.add_attr("con", 1)
	dlg.add_attr("dex", 1)  # keine Punkte mehr
	assert_eq(dlg.remaining_attr(), 0)
	assert_false(dlg.attr_alloc.has("dex") and dlg.attr_alloc.dex > 0)
	dlg.add_attr("str", -1)
	assert_eq(dlg.remaining_attr(), 1)
	dlg.apply()
	assert_eq(brann.attributes.str, 16)
	assert_eq(brann.attributes.con, 15)
	assert_eq(brann.attribute_points, 1)
	assert_false(dlg.is_open)


func test_level_up_cannot_go_negative() -> void:
	var dlg: UiLevelUpDialog = host.open("level_up", 0)
	dlg.add_attr("str", -1)
	assert_eq(int(dlg.attr_alloc.get("str", 0)), 0)
	dlg.close()
