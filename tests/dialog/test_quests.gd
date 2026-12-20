extends GutTest
## Quest-System & Journal (#47).

const MockParty := preload("res://tests/dialog/mocks/mock_party.gd")

var party: RefCounted


func before_each() -> void:
	Game.reset()
	Quests.reset()
	party = MockParty.new()
	party.add_member_of_class("warrior")
	Quests.party = party
	(
		Quests
		. register_quest(
			{
				"id": "t_q",
				"title": {"de": "Testquest", "en": "Test quest"},
				"description": "Beschreibung",
				"stages": ["Anfang", {"text": "Mitte"}, "Schluss"],
				"done_text": "Fertig.",
				"rewards":
				{
					"gold": 30,
					"xp": 40,
					"items": ["key_a", {"id": "potion", "count": 3}],
					"flags": {"t_done": 2}
				},
			}
		)
	)
	Quests.register_quest({"id": "t_main", "title": "Haupt", "main": true, "stages": ["H"]})


func after_each() -> void:
	Quests.reset()
	Quests.party = null
	Game.reset()


func test_lifecycle() -> void:
	watch_signals(Events)
	assert_eq(Quests.get_state("t_q"), Quests.INACTIVE)
	assert_true(Quests.start("t_q"))
	assert_false(Quests.start("t_q"), "doppelter Start")
	assert_signal_emitted_with_parameters(Events, "quest_updated", ["t_q"])
	assert_true(Quests.is_active("t_q"))
	assert_eq(Quests.get_stage("t_q"), 0)
	Quests.advance("t_q")
	assert_eq(Quests.get_stage("t_q"), 1)
	Quests.set_stage("t_q", 2)
	assert_eq(Quests.get_stage("t_q"), 2)
	Quests.advance("t_q")
	assert_true(Quests.is_done("t_q"), "nach letzter Stufe erledigt")
	assert_false(Quests.advance("t_q"))


func test_rewards() -> void:
	Quests.complete("t_q")
	assert_eq(party.gold, 30)
	assert_eq(party.inventory.count("key_a"), 1)
	assert_eq(party.inventory.count("potion"), 3)
	assert_eq(party.members[0].xp, 40)
	assert_eq(Game.get_flag("t_done"), 2)


func test_fail() -> void:
	assert_false(Quests.fail("t_q"), "nicht aktiv")
	Quests.start("t_q")
	assert_true(Quests.fail("t_q"))
	assert_eq(Quests.get_state("t_q"), Quests.FAILED)
	assert_false(Quests.complete("t_q"))
	assert_eq(party.gold, 0)


func test_unknown_quest() -> void:
	assert_false(Quests.start("gibt_es_nicht"))
	assert_false(Quests.complete("gibt_es_nicht"))


func test_journal_entries_order_and_history() -> void:
	Quests.start("t_q")
	Quests.start("t_main")
	Quests.advance("t_q")
	var entries := Quests.journal_entries()
	assert_eq(entries.size(), 2)
	assert_eq(entries[0].id, "t_main", "Hauptquest zuerst")
	assert_eq(entries[1].history, ["Anfang", "Mitte"] as Array[String])
	assert_eq(entries[1].current, "Mitte")
	Quests.complete("t_main")
	entries = Quests.journal_entries()
	assert_eq(entries[0].id, "t_q", "erledigte nach unten")
	assert_eq(entries[1].state, Quests.DONE)
	assert_eq(Quests.active_quests(), ["t_q"] as Array[String])
	assert_eq(Quests.done_quests(), ["t_main"] as Array[String])


func test_save_roundtrip() -> void:
	Quests.start("t_q")
	Quests.advance("t_q")
	var data: Dictionary = JSON.parse_string(JSON.stringify(Quests.save_data()))
	Quests.reset()
	assert_eq(Quests.get_state("t_q"), Quests.INACTIVE)
	Quests.load_data(data)
	assert_eq(Quests.get_state("t_q"), Quests.ACTIVE)
	assert_eq(Quests.get_stage("t_q"), 1)
	assert_eq(Quests.journal_entries()[0].history.size(), 2)


func test_quest_via_save_system() -> void:
	var old_dir := SaveSystem.save_dir
	SaveSystem.save_dir = "user://test_saves/"
	Quests.start("t_q")
	SaveSystem.save_game(8)
	Quests.reset()
	SaveSystem.load_game(8)
	assert_true(Quests.is_active("t_q"))
	SaveSystem.delete_save(8)
	SaveSystem.save_dir = old_dir


func test_shipped_quests_load() -> void:
	for id: String in Quests.all_quest_ids():
		assert_true(Quests.has_quest(id), id)
		assert_gt(Quests.stage_count(id), 0, id)
