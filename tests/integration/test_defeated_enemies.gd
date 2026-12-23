extends GutTest
## #85: Besiegte sichtbare Gegner verschwinden im echten Spiel (echte Party, Hauptszene)
## und geben den Weg frei – auch nach Kartenwechsel und Speichern/Laden.

const SLOT := 9
const RATS := "monster_spawn_8_3"
const CELL := Vector2i(8, 3)

var main: Node


func before_each() -> void:
	Game.reset()
	Combat.reset()
	Party.reset()
	for spec: Array in [["Brann", "warrior", 0], ["Oswin", "cleric", 1]]:
		Party.add_member(CharacterGenerator.create(spec[0], spec[1], "human", {}, spec[2]))
	main = load("res://scenes/main/main.tscn").instantiate()
	add_child_autofree(main)
	await wait_process_frames(2)
	Game.load_map("cellar_1", Vector2i(6, 3), Dir.E)
	await wait_process_frames(2)
	Dialog.end()  # Beobachtung am Startplatz schließen


func after_each() -> void:
	if Combat.in_combat():
		Combat.engine.state = CombatEngine.State.FLED
		Combat.finish()
	SaveSystem.delete_save(SLOT)
	Combat.reset()
	Party.reset()
	Game.reset()


func _view() -> DungeonView:
	return DungeonView.find_in(get_tree())


func _fight(state: CombatEngine.State) -> void:
	assert_true(Game.mover.perform(GridMover.Action.FORWARD), "bis vor die Ratten")
	assert_true(Combat.in_combat(), "Kontakt startet den Kampf")
	assert_eq(str(Combat.encounter.get("entity_id", "")), RATS)
	Combat.engine.state = state
	Combat.finish()
	await wait_process_frames(2)


func _assert_gone(when: String) -> void:
	assert_true(Game.map.get_entity(RATS).is_empty(), when + ": Entity entfernt")
	assert_false(Game.map.has_blocking_entity(CELL), when + ": Weg frei")
	assert_false(_view()._actors.has(RATS), when + ": Bild weg")


func test_victory_removes_enemy_and_frees_the_way() -> void:
	assert_true(Combat.party_awards_rewards(), "echter Pfad: Party vergibt die Belohnung")
	assert_true(_view()._actors.has(RATS), "vorher sichtbar")
	await _fight(CombatEngine.State.VICTORY)
	_assert_gone("nach Sieg")
	assert_true(Game.mover.perform(GridMover.Action.FORWARD))
	assert_eq(Game.mover.pos, CELL)


func test_enemy_stays_gone_after_map_change_and_load() -> void:
	await _fight(CombatEngine.State.VICTORY)
	Game.load_map("forest_1")
	await wait_process_frames(2)
	Game.load_map("cellar_1", Vector2i(6, 3), Dir.E)
	await wait_process_frames(2)
	_assert_gone("nach Kartenwechsel")
	assert_eq(SaveSystem.save_game(SLOT), OK)
	Combat.reset()
	Game.reset()
	assert_eq(SaveSystem.load_game(SLOT), OK)
	await wait_process_frames(2)
	assert_eq(Game.map.id, "cellar_1")
	_assert_gone("nach Laden")


func test_enemy_stays_after_fleeing() -> void:
	await _fight(CombatEngine.State.FLED)
	assert_false(Game.map.get_entity(RATS).is_empty())
	assert_true(_view()._actors.has(RATS), "wieder sichtbar")
