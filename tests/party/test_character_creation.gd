extends GutTest
## Charakter-Generator-Szene (#31).

var scene: Control


func before_each() -> void:
	Party.reset()
	scene = load("res://scenes/party/character_creation.tscn").instantiate()
	add_child_autofree(scene)
	await wait_process_frames(1)


func after_each() -> void:
	Party.reset()


func test_starts_with_preset() -> void:
	assert_eq(scene.drafts.size(), 4)
	assert_true(scene.validate()["ok"])


func test_confirm_creates_party() -> void:
	watch_signals(scene)
	assert_true(scene.confirm())
	assert_signal_emitted(scene, "party_created")
	assert_eq(Party.size(), 4)
	assert_eq(Party.members[0].display_name, "Brann")
	assert_eq(Party.members[0].race_id, "dwarf")
	assert_gt(Party.gold, 0)


func test_no_commit_mode() -> void:
	scene.commit_to_party = false
	assert_true(scene.confirm())
	assert_eq(Party.size(), 0)


func test_empty_name_blocks() -> void:
	scene.select(1)
	scene.set_draft_name("  ")
	watch_signals(scene)
	assert_false(scene.confirm())
	assert_signal_not_emitted(scene, "party_created")
	assert_true(scene._confirm_button.disabled)


func test_add_remove_limits() -> void:
	assert_true(scene.add_draft())
	assert_true(scene.add_draft())
	assert_false(scene.add_draft())
	assert_eq(scene.drafts.size(), 6)
	# Neue Charaktere landen hinten, wenn vorne voll
	assert_eq(scene.drafts[5]["row"], 1)
	for i in 10:
		scene.remove_selected()
	assert_eq(scene.drafts.size(), 1)


func test_attribute_points() -> void:
	scene.select(0)
	var d: Dictionary = scene.current()
	d["spent"] = {}
	var before: int = scene.attributes_of(d)["cha"]
	assert_true(scene.change_attribute("cha", 1))
	assert_eq(scene.attributes_of(d)["cha"], before + 1)
	assert_eq(scene.free_points(), d["bonus"] - 1)
	assert_true(scene.change_attribute("cha", -1))
	assert_false(scene.change_attribute("cha", -1))
	d["spent"] = {"str": d["bonus"]}
	assert_false(scene.change_attribute("dex", 1))


func test_reroll_and_auto() -> void:
	scene.rng.seed = 3
	scene.reroll()
	var d: Dictionary = scene.current()
	assert_between(d["bonus"], 6, 18)
	assert_eq(scene.free_points(), d["bonus"])
	scene.auto_assign()
	assert_eq(scene.free_points(), 0)


func test_class_change_updates_row_and_requirements() -> void:
	scene.select(0)
	scene.set_draft_class("mage")
	assert_eq(scene.current()["row"], 1)
	scene.cycle_portrait(1)
	assert_eq(scene.current()["portrait"], 2)
	var members: Array = scene.build_members()
	assert_eq(members[0].portrait_id, "mage_2")


func test_cancel_signal() -> void:
	watch_signals(scene)
	scene.cancel()
	assert_signal_emitted(scene, "cancelled")


func test_every_portrait_choice_has_a_file() -> void:
	for class_id: String in ["warrior", "rogue", "cleric", "mage"]:
		for i in range(1, int(scene.PORTRAITS_PER_CLASS) + 1):
			var path := "res://assets/gfx/portraits/%s_%d.png" % [class_id, i]
			assert_true(ResourceLoader.exists(path), path)
