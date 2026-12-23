extends GutTest
## Dialog-Engine (#45): Ablauf, Verzweigungen, Bedingungen, Effekte, Stichworte.

const MockParty := preload("res://tests/dialog/mocks/mock_party.gd")

const TEST_QUEST := {
	"id": "t_quest",
	"title": "Testaufgabe",
	"stages": ["Stufe 0", "Stufe 1"],
	"rewards": {"gold": 10, "items": [{"id": "potion", "count": 2}]},
}

const TEST_DIALOG := {
	"id": "t_dialog",
	"start": "root",
	"speaker": "npc",
	"speakers": {"npc": {"name": "Testwirt", "portrait": "res://x.png"}},
	"keywords": {"name|wer": "name"},
	"nodes":
	{
		"root":
		{
			"branch":
			[
				{"if": {"flag": "t_met"}, "node": "again"},
				{"node": "hello"},
			]
		},
		"hello":
		{
			"text": "Willkommen!",
			"effects": [{"set_flag": "t_met"}],
			"choices":
			[
				{"text": "Aufgabe?", "next": "quest", "effects": [{"quest_start": "t_quest"}]},
				{"text": "Nur für Magier", "if": {"class": "mage"}, "next": "end"},
				{
					"text": "Gold (gesperrt)",
					"if": {"gold": 999},
					"show_disabled": true,
					"next": "end"
				},
				{"text": "Tschüss", "next": "end"},
			]
		},
		"again": {"text": "Schon wieder du. {gold} Gold?", "next": "end"},
		"quest":
		{
			"text": "Bring mir Kraut.",
			"choices":
			[
				{
					"text": "Hier ist es.",
					"if": {"item": "herb", "count": 2},
					"effects": [{"take_item": "herb", "count": 2}, {"quest_complete": "t_quest"}],
					"next": "thanks",
				},
				{"text": "Einmalig", "once": true, "effects": [{"give_gold": 5}], "next": "quest"},
				{"text": "Später.", "next": "end"},
			]
		},
		"thanks": {"text": "Danke!"},
		"name": {"text": "Ich bin der Testwirt.", "next": "hello"},
	},
}

var party: RefCounted


func before_each() -> void:
	Game.reset()
	Game.mode = Game.Mode.EXPLORE
	Dialog.reset()
	Quests.reset()
	party = MockParty.new()
	Dialog.party = party
	Quests.party = party
	Quests.register_quest(TEST_QUEST)
	Dialog.register_dialog(TEST_DIALOG)


func after_each() -> void:
	Dialog.reset()
	Dialog.party = null
	Quests.party = null
	Quests.reset()
	Game.reset()


func _texts() -> Array:
	return Dialog.current_node().choices.map(func(c: Dictionary) -> String: return c.text)


func test_start_sets_mode_and_signals() -> void:
	watch_signals(Events)
	assert_true(Dialog.start("t_dialog", "npc_test"))
	assert_true(Dialog.is_active())
	assert_eq(Game.mode, Game.Mode.DIALOG)
	assert_true(Game.is_input_blocked())
	assert_signal_emitted_with_parameters(Events, "dialog_started", ["t_dialog"])
	var node := Dialog.current_node()
	assert_eq(node.text, "Willkommen!")
	assert_eq(node.speaker, "Testwirt")
	assert_eq(node.portrait, "res://x.png")
	assert_eq(Dialog.current_speaker_id(), "npc_test")


func test_second_start_rejected_while_active() -> void:
	Dialog.start("t_dialog")
	assert_false(Dialog.start("t_dialog"))


func test_unknown_dialog() -> void:
	assert_false(Dialog.start("gibt_es_nicht"))
	assert_false(Dialog.is_active())
	assert_eq(Game.mode, Game.Mode.EXPLORE)


func test_conditions_hide_and_disable_choices() -> void:
	Dialog.start("t_dialog")
	assert_eq(_texts(), ["Aufgabe?", "Gold (gesperrt)", "Tschüss"])
	assert_false(Dialog.current_node().choices[1].enabled)
	assert_false(Dialog.choose(1), "gesperrte Antwort nicht wählbar")
	party.add_member_of_class("mage")
	Dialog.end()
	Game.set_flag("t_met", false)
	Dialog.start("t_dialog")
	assert_has(_texts(), "Nur für Magier")


func test_end_restores_mode_and_emits() -> void:
	watch_signals(Events)
	Dialog.start("t_dialog")
	assert_true(Dialog.choose(2))  # Tschüss
	assert_false(Dialog.is_active())
	assert_eq(Game.mode, Game.Mode.EXPLORE)
	assert_false(Game.is_input_blocked())
	assert_signal_emitted_with_parameters(Events, "dialog_ended", ["t_dialog"])
	assert_eq(Dialog.current_node(), {})


func test_branch_uses_flag_from_effect() -> void:
	Dialog.start("t_dialog")
	assert_true(Game.get_flag("t_met"))
	Dialog.end()
	party.gold = 7
	Dialog.start("t_dialog")
	assert_eq(Dialog.current_node().text, "Schon wieder du. 7 Gold?")
	var choices: Array = Dialog.current_node().choices
	assert_eq(choices.size(), 1)
	assert_true(choices[0].auto)
	assert_eq(choices[0].text, "Ende")


func test_quest_flow_with_items_and_rewards() -> void:
	Dialog.start("t_dialog")
	Dialog.choose(0)
	assert_true(Quests.is_active("t_quest"))
	assert_eq(_texts(), ["Einmalig", "Später."])
	party.inventory.add_item("herb", 3)
	Dialog.choose(0)  # Einmalig -> zurück zu quest, Gold +5
	assert_eq(party.gold, 5)
	assert_eq(_texts(), ["Hier ist es.", "Später."], "once-Antwort verschwindet")
	Dialog.choose(0)
	assert_eq(party.inventory.count("herb"), 1)
	assert_true(Quests.is_done("t_quest"))
	assert_eq(party.gold, 15, "Belohnung 10 Gold")
	assert_eq(party.inventory.count("potion"), 2)
	assert_eq(Dialog.current_node().text, "Danke!")
	Dialog.choose(0)
	assert_false(Dialog.is_active())


func test_keywords() -> void:
	Dialog.start("t_dialog")
	assert_true(Dialog.current_node().can_ask)
	assert_true(Dialog.ask("  WER "))
	assert_eq(Dialog.current_node().text, "Ich bin der Testwirt.")
	assert_false(Dialog.ask("Drachen"))
	assert_string_contains(Dialog.current_node().text, "fällt mir nichts ein")
	Dialog.choose(0)
	assert_eq(Dialog.current_node().text, "Ich bin der Testwirt.", "zurück zum Knoten")


func test_encounter_effect_ends_dialog_then_triggers() -> void:
	(
		Dialog
		. register_dialog(
			{
				"id": "t_boss",
				"start": "a",
				"nodes":
				{
					"a":
					{
						"text": "Kampf!",
						"choices":
						[
							{
								"text": "Los",
								"effects":
								[
									{
										"encounter": "boss_group",
										"on_victory": [{"set_flag": "boss_dead"}],
									}
								],
							}
						],
					}
				},
			}
		)
	)
	watch_signals(Events)
	Dialog.start("t_boss", "npc_boss")
	Dialog.choose(0)
	assert_false(Dialog.is_active())
	assert_signal_emitted_with_parameters(
		Events,
		"encounter_triggered",
		[{"group": "boss_group", "source": "dialog", "entity_id": "npc_boss"}]
	)
	Events.combat_ended.emit({"result": "fled", "entity_id": "npc_boss"})
	assert_false(Game.get_flag("boss_dead"))
	Events.combat_ended.emit({"result": "victory", "entity_id": "npc_boss"})
	assert_true(Game.get_flag("boss_dead"))


func test_start_dialog_effect_chains() -> void:
	(
		Dialog
		. register_dialog(
			{
				"id": "t_chain",
				"start": "a",
				"nodes":
				{
					"a":
					{
						"text": "A",
						"choices": [{"text": "B", "effects": [{"start_dialog": "t_dialog"}]}]
					}
				},
			}
		)
	)
	Dialog.start("t_chain")
	Dialog.choose(0)
	assert_true(Dialog.is_active())
	assert_eq(Dialog.current_dialog_id(), "t_dialog")


func test_seen_condition_and_save_roundtrip() -> void:
	Dialog.start("t_dialog")
	Dialog.end()
	assert_true(Dialog.evaluate({"seen": "t_dialog:hello"}))
	var data := Dialog.save_data()
	Dialog.reset()
	assert_false(Dialog.evaluate({"seen": "t_dialog:hello"}))
	Dialog.load_data(JSON.parse_string(JSON.stringify(data)))
	assert_true(Dialog.evaluate({"seen": "t_dialog:hello"}))


func test_evaluate_composites() -> void:
	Game.set_flag("a", 3)
	assert_true(Dialog.evaluate(null))
	assert_true(Dialog.evaluate({"flag": "a", "min": 2}))
	assert_false(Dialog.evaluate({"flag": "a", "eq": 2}))
	assert_true(Dialog.evaluate({"not": {"flag": "b"}}))
	assert_true(Dialog.evaluate({"any": [{"flag": "b"}, {"flag": "a"}]}))
	assert_false(Dialog.evaluate({"all": [{"flag": "b"}, {"flag": "a"}]}))
	assert_true(Dialog.evaluate([{"flag": "a"}, {"quest": "t_quest", "state": "inactive"}]))


func test_heal_party_effect() -> void:
	var c: RefCounted = party.add_member_of_class("cleric")
	Dialog.apply_effect({"heal_party": true})
	assert_eq(c.hp, c.hp_max)
	assert_eq(c.mp, c.mp_max)


func test_show_text_mini_dialog() -> void:
	assert_true(Dialog.show_text("Hier ruht Ulf.", "Inschrift"))
	var node := Dialog.current_node()
	assert_eq(node.text, "Hier ruht Ulf.")
	assert_eq(node.speaker, "Inschrift")
	Dialog.choose(0)
	assert_false(Dialog.is_active())


func test_dialog_requested_event_starts() -> void:
	Events.dialog_requested.emit("t_dialog", "npc_x")
	assert_true(Dialog.is_active())
	assert_eq(Dialog.current_speaker_id(), "npc_x")


func test_localized_text() -> void:
	var old := TranslationServer.get_locale()
	TranslationServer.set_locale("de")
	assert_eq(DialogData.localize({"de": "Hallo", "en": "Hello"}), "Hallo")
	assert_eq(DialogData.localize({"en": "Hello"}), "Hello")
	assert_eq(DialogData.localize("x"), "x")
	TranslationServer.set_locale("en")
	assert_eq(DialogData.localize({"de": "Hallo", "en": "Hello"}), "Hello")
	TranslationServer.set_locale(old)
