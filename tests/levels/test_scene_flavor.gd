extends GutTest
## Beobachtungen im Wald: Gegner erblicken, sparsam unterwegs, Tag/Nacht, Textregeln.

var objects: DungeonObjects
var flavor: SceneFlavor
var texts: PackedStringArray


func before_each() -> void:
	_end_combat()  # falls eine andere Suite einen Kampf offen lässt
	World.reset(1)
	Game.reset()
	Party.start_new_party(CharacterGenerator.build_preset("classic"))
	objects = DungeonObjects.new()
	add_child_autofree(objects)
	objects.ambience.fade_enabled = false
	flavor = objects.flavor
	flavor.rng.seed = 3
	texts = []
	Events.scene_text.connect(_on_text)
	Game.mode = Game.Mode.EXPLORE
	Game.load_map("forest_1")
	texts.clear()  # Lagerfeuer am Start


func after_each() -> void:
	Events.scene_text.disconnect(_on_text)
	_end_combat()
	Party.reset()
	World.reset(1)
	Game.reset()


func _on_text(t: String, _enemy: bool) -> void:
	texts.append(t)


func _end_combat() -> void:
	Combat.win_now()
	Combat.finish()


func _put(cell: Vector2i, facing: int) -> void:
	Game.mover.place(cell, facing)
	flavor._on_player_moved(cell, facing)


func _all(group: String) -> Array:
	var out: Array = []
	for list: Array in flavor.data["sight"][group].values():
		out.append_array(list)
	return out


func test_enemy_in_view_is_described_once() -> void:
	_put(Vector2i(11, 19), Dir.N)
	assert_eq(texts.size(), 1)
	assert_has(_all("forest_wolves"), texts[0])
	for i in 6:
		_put(Vector2i(11, 19), Dir.N)
	assert_eq(texts.size(), 1, "wer im Blick bleibt, wird nicht neu beschrieben")


func test_enemy_behind_or_far_is_not_described() -> void:
	_put(Vector2i(11, 19), Dir.S)
	_put(Vector2i(11, 21), Dir.N)
	assert_eq(texts.size(), 0)
	Game.mover.place(Vector2i(11, 19), Dir.S)
	Game.mover.perform(GridMover.Action.TURN_LEFT)
	Game.mover.perform(GridMover.Action.TURN_LEFT)
	assert_eq(texts.size(), 1, "Umdrehen genügt")


func test_random_fight_brings_its_text_once() -> void:
	var enc := {"group": "forest_boars", "source": "random"}
	Combat.start_encounter(enc)
	assert_eq(texts.size(), 1)
	assert_has(_all("forest_boars"), texts[0])
	_end_combat()
	Game.mode = Game.Mode.EXPLORE
	Combat.start_encounter(enc)
	assert_eq(texts.size(), 1, "dieselbe Art nicht bei jedem Kampf")


func test_seen_enemy_does_not_repeat_in_combat() -> void:
	_put(Vector2i(11, 19), Dir.N)
	Combat.start_encounter(
		{"group": "forest_wolves", "source": "map", "entity_id": "monster_spawn_11_16"}
	)
	assert_eq(texts.size(), 1)


func test_camp_and_places_open_once_per_save() -> void:
	Game.load_map("forest_1", Vector2i(3, 17), Dir.S)
	texts.clear()
	Game.set_flag("scene_seen/forest_1/safe_camp", false)
	objects._on_cell_entered(Vector2i(3, 18))
	assert_eq(texts.size(), 1)
	assert_string_contains(texts[0], "Lagerfeuer")
	objects._on_cell_entered(Vector2i(3, 17))
	objects._on_cell_entered(Vector2i(3, 18))
	assert_eq(texts.size(), 1, "zweites Mal nur im Log")
	assert_string_contains(objects.last_messages[-1], "Lagerfeuer")
	objects._on_cell_entered(Vector2i(3, 9))
	assert_eq(texts.size(), 2)
	assert_string_contains(texts[1], "Grabsteine")


func test_walking_is_sparse() -> void:
	flavor.data["walk_chance"] = 1.0
	for i in 80:
		_put(Vector2i(3, 13), Dir.N)
	assert_eq(texts.size(), 2, "höchstens alle walk_min_steps Schritte")


func test_no_walk_text_at_the_camp() -> void:
	flavor.data["walk_chance"] = 1.0
	for i in 40:
		_put(Vector2i(3, 20), Dir.N)
	assert_eq(texts.size(), 0)


func test_day_and_night_differ() -> void:
	var lists := {"any": [], "time:day": ["Tag"], "time:night": ["Nacht"]}
	assert_eq(flavor.pick("t", lists), "Tag")
	World.release_night()
	assert_eq(World.phase(), "night")
	assert_eq(flavor.pick("t", lists), "Nacht")


func test_every_text_once_before_repeating() -> void:
	var lists := {"any": ["a", "b", "c"]}
	var got := {}
	for i in 3:
		got[flavor.pick("x", lists)] = true
	assert_eq(got.size(), 3)


func test_no_enemy_texts_without_file() -> void:
	Game.load_map("cellar_1")
	assert_true(flavor.data.is_empty())


## Jede Gruppe, der man im Wald begegnen kann, hat genug Varianten für Tag und Nacht.
func test_all_forest_groups_have_texts() -> void:
	for f in DirAccess.get_files_at("res://data/encounters"):
		if not f.begins_with("forest_"):
			continue
		var id := f.get_basename()
		if not CombatData.group(id).has("monsters"):
			continue  # Zufallstabelle
		var lists: Dictionary = flavor.data["sight"].get(id, {})
		assert_gte(lists.get("any", []).size(), 3, id)
		assert_gte(lists.get("time:day", []).size(), 1, id)
		assert_gte(lists.get("time:night", []).size(), 2, id)


func test_texts_are_short() -> void:
	var lists: Array = flavor.data["sight"].values()
	lists.append(flavor.data["walk"])
	for l: Dictionary in lists:
		for t: Array in l.values():
			for s: String in t:
				assert_lte(s.length(), 125, s)
