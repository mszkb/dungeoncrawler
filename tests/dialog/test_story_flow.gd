extends GutTest
## Durchspiel-Test der Story-Dialoge Level 1–3 (#49) mit Party-Mock.

const MockParty := preload("res://tests/dialog/mocks/mock_party.gd")

var party: RefCounted


func before_each() -> void:
	Game.reset()
	Game.mode = Game.Mode.EXPLORE
	Dialog.reset()
	Dialog.clear_cache()
	Quests.reset()
	Research.reset()
	party = MockParty.new()
	party.add_member_of_class("mage")
	Dialog.party = party
	Quests.party = party


func after_each() -> void:
	Dialog.reset()
	Dialog.party = null
	Quests.party = null
	Quests.reset()
	Game.reset()


## Wählt die Antwort, deren Text `fragment` enthält. Schlägt fehl, wenn es keine gibt.
func _pick(fragment: String) -> void:
	var choices: Array = Dialog.current_node().get("choices", [])
	for i in choices.size():
		if fragment in str(choices[i].text):
			assert_true(Dialog.choose(i), "Antwort '%s' wählbar" % fragment)
			return
	fail_test(
		(
			"Antwort '%s' fehlt in %s (Knoten %s)"
			% [fragment, choices, Dialog.current_node().get("id")]
		)
	)


## Klickt „Weiter“ bis der Dialog endet oder Antworten erscheinen.
func _skip() -> void:
	for _i in 20:
		var choices: Array = Dialog.current_node().get("choices", [])
		if choices.size() != 1 or not choices[0].auto:
			return
		Dialog.choose(0)


func _talk(dialog_id: String, speaker := "") -> void:
	assert_true(Dialog.start(dialog_id, speaker), "Dialog %s startet" % dialog_id)
	_skip()


func test_full_story() -> void:
	# Kein Intro: Der Aushang am Weg ist der erste Fund und startet die Zusage
	Game.load_map("forest_1")
	assert_false(Quests.is_active("main_names"))
	Events.entity_examined.emit("sign_notice")
	assert_true(Quests.is_active("main_names"))
	# Wald: Wegweiser (höflich), Einsiedler-Quest
	_talk("forest_signpost")
	_pick("werter Herr Pfahl")
	assert_true(Game.get_flag("forest_way_known"))
	Dialog.end()
	_talk("forest_hermit")
	_pick("helfen")
	_pick("kümmern")
	assert_true(Quests.is_active("forest_herbs"))
	_skip()
	party.inventory.add_item("fog_herb", 3)
	_talk("forest_hermit")
	_pick("drei Büschel")
	assert_true(Quests.is_done("forest_herbs"))
	assert_eq(party.inventory.count("healing_potion"), 2)
	assert_eq(Quests.get_stage("main_names"), 1)
	_skip()
	_pick("heilen")
	Dialog.end()
	# Wald: Gefangener
	_talk("forest_prisoner", "npc_forest_prisoner")
	_pick("holen dich raus")
	assert_true(Quests.is_active("forest_prisoner"))
	Dialog.end()
	party.inventory.add_item("cage_key")
	_talk("forest_prisoner", "npc_forest_prisoner")
	_pick("aufschließen")
	assert_true(Game.get_flag("prisoner_freed"))
	assert_true(Quests.is_done("forest_prisoner"))
	_skip()
	assert_false(Dialog.is_active())
	# Keller: Wirtin (Hinweis), Händler (Rabatt), Geist, Wache
	party.gold = 100
	_talk("cellar_innkeeper")
	_pick("Keller")
	assert_eq(Quests.get_stage("main_names"), 2)
	_skip()
	_pick("rasten")
	assert_eq(party.gold, 90)
	Dialog.end()
	_talk("cellar_merchant")
	_pick("Waren")
	_pick("Brecheisen – 32 Gold")
	assert_eq(party.inventory.count("crowbar"), 1)
	assert_eq(party.gold, 58)
	Dialog.end()
	_talk("cellar_ghost")
	_pick("spukst")
	_pick("suchen ihn")
	party.inventory.add_item("ulf_ring")
	_skip()
	_talk("cellar_ghost")
	_pick("Hier, Ulf")
	assert_true(Game.get_flag("vault_seal_password"))
	_skip()
	_talk("cellar_guard")
	_pick("helfen dir")
	_pick("Brecheisen")
	assert_true(Quests.is_done("cellar_guard"))
	assert_eq(party.inventory.count("vault_key"), 1)
	_skip()
	assert_eq(Quests.get_stage("main_names"), 3)
	# Gewölbe: Chronistin, Boss
	_talk("vault_chronicler")
	_pick("besiegen")
	assert_true(Game.get_flag("knows_true_name"))
	assert_eq(Quests.get_stage("main_names"), 4)
	Dialog.end()
	watch_signals(Events)
	_talk("vault_boss", "npc_vault_boss")
	_pick("Wendelin")
	assert_true(Game.get_flag("velmor_weakened"))
	_skip()
	assert_false(Dialog.is_active())
	assert_signal_emitted(Events, "encounter_triggered")
	Events.combat_ended.emit({"result": "victory", "entity_id": "npc_vault_boss"})
	assert_true(Game.get_flag("velmor_defeated"))
	assert_eq(party.inventory.count("names_book"), 1)
	await wait_physics_frames(2)
	assert_false(Dialog.is_active(), "nach dem Sieg spricht niemand")
	assert_eq(party.inventory.count("iron_ruler"), 1)
	assert_eq(Quests.get_stage("main_names"), 5)
	assert_false(bool(Game.get_flag("game_won")))
	# Turm offen, erste Nacht: Berta freiwillig, Anselm zahlt in der Stadt
	Game.set_flag("tower_open")
	Dialog.end()
	Dialog.start("cellar_innkeeper", "")
	assert_string_contains(Dialog.current_node().text, "schwarz")
	Dialog.end()
	assert_false(Quests.is_done("main_names"))
	_talk("town_mayor")
	_pick("dunkel")
	assert_string_contains(Dialog.current_node().text, "wieder an", "die Nacht ist neu")
	_pick("Ende")
	assert_true(Quests.is_done("main_names"))
	assert_eq(party.gold, 58 + 300)
	assert_true(Game.get_flag("game_won"))
	# Nach dem Sieg: Wirtin erinnert sich
	_talk("cellar_innkeeper")
	assert_string_contains(Dialog.current_node().text, "Knurrhahn")


func test_guard_freed_by_warrior_without_crowbar() -> void:
	party.add_member_of_class("warrior")
	_talk("cellar_guard")
	_pick("helfen dir")
	_pick("Krieger")
	assert_true(Quests.is_done("cellar_guard"))


func test_keyword_wendelin_without_hint() -> void:
	_talk("vault_boss", "npc_vault_boss")
	assert_true(Dialog.ask("Wendelin Krötenfuß"))
	assert_true(Game.get_flag("velmor_weakened"))
