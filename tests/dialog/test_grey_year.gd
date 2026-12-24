extends GutTest
## Paket B „Das Graue Jahr“: Fährmann, drei Nebenquests, Notizen auf den Karten.

const MockParty := preload("res://tests/dialog/mocks/mock_party.gd")
const NOTES := {
	"forest_1": ["note_jorun"],
	"cellar_1": ["note_hemmo"],
	"cellar_2": ["note_oda", "note_line"],
	"vault_1": ["note_novices", "note_abbot"],
}

var party: RefCounted


func before_each() -> void:
	Game.reset()
	Game.mode = Game.Mode.EXPLORE
	Dialog.reset()
	Dialog.clear_cache()
	Quests.reset()
	party = MockParty.new()
	Dialog.party = party
	Quests.party = party


func after_each() -> void:
	Dialog.reset()
	Dialog.party = null
	Quests.party = null
	Quests.reset()
	Game.reset()


func _node_id() -> String:
	return str(Dialog.current_node().get("id", ""))


func _has(fragment: String) -> bool:
	return Dialog.current_node().get("choices", []).any(
		func(c: Dictionary) -> bool: return fragment in str(c.text)
	)


## Wählt die Antwort mit `fragment` und klickt danach alle „Weiter“ durch.
func _pick(fragment: String) -> void:
	var choices: Array = Dialog.current_node().get("choices", [])
	for i in choices.size():
		if fragment in str(choices[i].text):
			assert_true(Dialog.choose(i))
			_skip()
			return
	fail_test("Antwort '%s' fehlt in Knoten %s" % [fragment, _node_id()])


func _skip() -> void:
	for _i in 20:
		var choices: Array = Dialog.current_node().get("choices", [])
		if choices.size() != 1 or not choices[0].auto:
			return
		Dialog.choose(0)


func _talk(dialog_id: String) -> void:
	Dialog.end()
	assert_true(Dialog.start(dialog_id, ""), dialog_id)
	_skip()


func test_ferryman_calls_three_names() -> void:
	_talk("forest_ferryman")
	Dialog.ask("Jorun")
	assert_eq(_node_id(), "call_early", "Vor der Quest ruft niemand")
	_skip()
	_pick("Worauf wartest")
	_pick("finden ihre Namen")
	assert_true(Quests.is_active("forest_ferryman"))
	assert_false(_has("Jorun"), "ohne Brief keine Antwort zum Rufen")
	party.inventory.add_item("note_jorun")
	_talk("forest_ferryman")
	_pick("Jorun")
	assert_eq(Quests.get_stage("forest_ferryman"), 1)
	assert_true(Dialog.ask("Jorun Aschenbrandt"))
	assert_eq(_node_id(), "call_again")
	assert_eq(Quests.get_stage("forest_ferryman"), 1, "zweimal rufen zählt nicht")
	_skip()
	assert_true(Dialog.ask("hemmo"), "Stichwort genügt")
	_skip()
	assert_true(Dialog.ask("Oda Sommerlicht"))
	_skip()
	assert_true(Quests.is_done("forest_ferryman"))
	assert_true(Game.get_flag("traverse_water"))
	assert_eq(party.inventory.count("scroll_revive"), 1)
	assert_eq(_node_id(), "farewell")
	_pick("nachsehen")
	assert_true(Game.get_flag("ferryman_gone"))
	assert_false(Dialog.is_active())


func test_barge_leaves_with_ferryman() -> void:
	Game.load_map("forest_1")
	Dialog.sync_npcs()
	assert_false(Game.map.get_entity("deco_barge").is_empty(), "Kahn liegt am Ufer")
	Game.set_flag("ferryman_gone", true)
	Dialog.sync_npcs()
	assert_true(Game.map.get_entity("npc_ferryman").is_empty())
	assert_true(Game.map.get_entity("deco_barge").is_empty(), "Kahn fährt mit")


func test_ferryman_pledge_reaches_velmor_and_is_returned() -> void:
	_talk("forest_ferryman")
	_pick("übers Wasser")
	_pick("flüstern")
	assert_true(Game.get_flag("traverse_water"))
	Dialog.end()
	assert_true(Dialog.start("vault_boss", ""))
	assert_eq(_node_id(), "hello_named")
	Dialog.end()
	Quests.start("forest_ferryman")
	_talk("forest_ferryman")
	for n in ["jorun", "hemmo", "oda"]:
		Dialog.ask(n)
		_skip()
	assert_false(Game.get_flag("ferryman_has_name"), "Pfand zurück")
	Dialog.end()
	assert_true(Dialog.start("vault_boss", ""))
	assert_eq(_node_id(), "hello")


func _hermit_with_list() -> void:
	Quests.complete("forest_herbs")
	_talk("forest_hermit")
	_pick("Wie alt")
	_pick("suchen sie")
	assert_true(Quests.is_active("hermit_name"))
	party.inventory.add_item("note_novices")
	_talk("forest_hermit")
	_pick("Novizenliste")


func test_hermit_truth_lets_him_go() -> void:
	_hermit_with_list()
	_pick("Aurel Lindgrund")
	assert_true(Quests.is_done("hermit_name"))
	# Abbruch per Escape: Moos verabschiedet sich beim nächsten Mal, die Tränke gibt es einmal.
	var potions: int = party.inventory.count("healing_potion")
	_talk("forest_hermit")
	assert_eq(_node_id(), "goodbye")
	_pick("gehen lassen")
	assert_true(Game.get_flag("hermit_gone"))
	assert_eq(party.inventory.count("healing_potion"), potions)


func test_hermit_lie_keeps_healing() -> void:
	_hermit_with_list()
	_pick("unleserlich")
	assert_true(Quests.is_done("hermit_name"))
	assert_true(_has("heilen"))
	assert_false(_has("Novizenliste"))
	assert_false(Game.get_flag("hermit_gone", false))


func test_empty_bed_truth_after_silence() -> void:
	_talk("cellar_innkeeper")
	_pick("bedrückt")
	_pick("wem es gehört")
	party.inventory.add_item("note_line")
	_talk("cellar_innkeeper")
	_pick("Holzschild")
	_pick("Nur altes Holz")
	assert_eq(Quests.get_stage("cellar_empty_bed"), 1)
	_pick("Holzschild")
	_pick("deine Tochter")
	assert_true(Quests.is_done("cellar_empty_bed"))
	assert_eq(party.inventory.count("ring_vigor"), 1)


func test_empty_bed_resolved_after_victory() -> void:
	Quests.start("cellar_empty_bed")
	Game.set_flag("velmor_defeated")
	_talk("cellar_innkeeper")
	_pick("kleine Bett")
	assert_true(Quests.is_done("cellar_empty_bed"))
	assert_string_contains(Dialog.current_node().text, "Knurrhahn")
	assert_true(_has("Line"))


func test_outro_variants_reach_the_end() -> void:
	assert_eq(_play_outro(), ["p1", "p2", "p3"])
	assert_true(Game.get_flag("game_won"))


func test_berta_tells_of_line_in_the_first_night_once() -> void:
	Quests.start("cellar_empty_bed")
	Game.set_flag("velmor_defeated")
	Game.set_flag("tower_open")
	Dialog.start("cellar_innkeeper", "")
	var seen := []
	for _i in 4:
		seen.append(_node_id())
		Dialog.choose(0)
	assert_eq(seen, ["back", "back_dog", "back_line", "after_win"])
	Dialog.end()
	_talk("cellar_innkeeper")
	assert_eq(_node_id(), "after_win")


func _play_outro() -> Array:
	assert_true(Dialog.start("outro", ""))
	var seen := []
	while Dialog.is_active():
		seen.append(_node_id())
		Dialog.choose(0)
	return seen


func test_notes_on_maps_are_picked_up_once() -> void:
	var objs := DungeonObjects.new()
	add_child_autofree(objs)
	for map_id: String in NOTES:
		assert_true(Game.load_map(map_id))
		for note: String in NOTES[map_id]:
			var e := Game.map.get_entity(note)
			assert_false(e.is_empty(), note)
			Game.mode = Game.Mode.EXPLORE
			Events.cell_entered.emit(Vector2i(int(e.x), int(e.y)))
			assert_eq(Dialog.current_dialog_id(), note)
			Dialog.end()
			assert_eq(party.inventory.count(note), 1, note)
			assert_true(Game.map.get_entity(note).is_empty(), "%s liegt nicht mehr da" % note)


func test_note_waits_when_combat_starts_on_same_step() -> void:
	var objs := DungeonObjects.new()
	add_child_autofree(objs)
	assert_true(Game.load_map("cellar_2"))
	Game.mode = Game.Mode.COMBAT
	Events.cell_entered.emit(Vector2i(18, 14))
	assert_false(Dialog.is_active())
	Game.mode = Game.Mode.EXPLORE
	Events.cell_entered.emit(Vector2i(18, 14))
	assert_eq(Dialog.current_dialog_id(), "note_oda")


func test_map_dialogs_exist() -> void:
	for f in DirAccess.get_files_at(MapLoader.MAP_DIR):
		if not f.ends_with(".json"):
			continue
		for e in MapLoader.load_map(MapLoader.MAP_DIR + f).entities:
			var id := str(e.get("props", {}).get("dialog", ""))
			if not id.is_empty():
				assert_false(DialogData.load_dialog(id).is_empty(), "%s: Dialog %s" % [f, id])


func test_loot_messages_use_item_names() -> void:
	assert_eq(DialogData.item_name("healing_potion"), "Heiltrank")
	assert_eq(DialogData.item_name("gibt_es_nicht"), "gibt_es_nicht")
