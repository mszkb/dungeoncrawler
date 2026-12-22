extends GutTest
## Alte Spielstände bekommen neue Karteninhalte und behalten den Fortschritt.
## Die Fixtures hat das Spiel in v0.9.5 bzw. v0.9.1 selbst gespeichert (Wald: Geheimgang
## und Lagertor offen, Banditen (5,3) besiegt, Banditentruhe leer).

var _old_dir: String


func before_each() -> void:
	_old_dir = SaveSystem.save_dir
	SaveSystem.save_dir = "user://test_saves/"
	DirAccess.make_dir_recursive_absolute(SaveSystem.save_dir)
	Game.reset()


func after_each() -> void:
	SaveSystem.delete_save(7)
	SaveSystem.save_dir = _old_dir
	Combat.reset()
	Party.reset()
	Game.reset()


func _load_fixture(version: String) -> void:
	var text := FileAccess.get_file_as_string("res://tests/fixtures/save_v%s.json" % version)
	var f := FileAccess.open(SaveSystem.slot_path(7), FileAccess.WRITE)
	f.store_string(text)
	f.close()
	assert_eq(SaveSystem.load_game(7), OK)


func _assert_forest_updated_with_progress() -> void:
	var m := Game.map
	assert_eq(m.id, "forest_1")
	assert_eq(Game.mover.pos, Vector2i(1, 9))
	# Neu: Friedhof mit Geheimgang und Treppe in die Gruft
	assert_true(m.is_walkable(Vector2i(4, 9)), "Friedhof begehbar")
	assert_eq(m.get_edge(Vector2i(1, 9), Dir.E), DungeonMap.Edge.SECRET)
	for e in MapLoader.load_map("forest_1").get_entities_of_type("stairs"):
		assert_false(m.get_entity(e["id"]).is_empty(), str(e["id"]))
	assert_eq(str(m.get_entity("deco_1_22")["type"]), "campfire", "altes Feuer ist Rastplatz")
	# Fortschritt bleibt
	assert_eq(m.get_edge(Vector2i(3, 15), Dir.E), DungeonMap.Edge.OPEN, "Geheimgang offen")
	assert_eq(m.get_edge(Vector2i(1, 4), Dir.S), DungeonMap.Edge.DOOR_OPEN, "Tor offen")
	assert_true(m.get_entity("monster_spawn_5_3").is_empty(), "besiegt bleibt besiegt")
	assert_true(bool(m.get_entity("chest_bandits")["props"]["opened"]), "Truhe leer")
	assert_eq(m.get_entity("chest_bandits")["props"]["loot"], [], "keine neue Beute darin")
	assert_has(m.get_entity("chest_ruin")["props"]["loot"], "torch:2", "volle Truhe ergänzt")
	assert_eq(m.get_explored(Vector2i(3, 15)), 2)
	assert_true(Game.get_flag("test_progress"))


func test_save_from_0_9_5() -> void:
	_load_fixture("0.9.5")
	_assert_forest_updated_with_progress()
	assert_false(Game.map.get_entity("monster_spawn_1_6").is_empty())


func test_save_from_0_9_1_gets_moved_enemies() -> void:
	_load_fixture("0.9.1")
	_assert_forest_updated_with_progress()
	assert_true(Game.map.get_entity("monster_spawn_3_2").is_empty(), "alter Platz leer")
	assert_false(Game.map.get_entity("monster_spawn_1_6").is_empty(), "neuer Platz")


func test_saving_again_keeps_everything() -> void:
	_load_fixture("0.9.5")
	Game.map.remove_entity("monster_spawn_12_7")
	Game.set_edge(Vector2i(1, 9), Dir.E, DungeonMap.Edge.OPEN)
	assert_eq(SaveSystem.save_game(7), OK)
	assert_eq(SaveSystem.load_game(7), OK)
	assert_true(Game.map.get_entity("monster_spawn_12_7").is_empty())
	assert_eq(Game.map.get_edge(Vector2i(1, 9), Dir.E), DungeonMap.Edge.OPEN)
	_assert_layers_equal_except_progress()


## Vorräte (Paket D) gibt es auch dort, wo kein Händler ist.
func test_supplies_in_areas_without_shop() -> void:
	for id: String in ["forest_1", "vault_1", "crypt_1"]:
		var loot: Array = []
		for e in MapLoader.load_map(id).get_entities_of_type("chest"):
			loot.append_array(e["props"].get("loot", []))
		var text := ",".join(PackedStringArray(loot))
		assert_string_contains(text, "torch")
		assert_string_contains(text, "ration")


func _assert_layers_equal_except_progress() -> void:
	assert_eq(Game.map.cells, MapLoader.load_map("forest_1").cells)


func test_merge_takes_only_changed_fields() -> void:
	var layers := {"cells": "AAE=", "h_edges": "AAA=", "v_edges": "AAA="}
	var base := layers.duplicate()
	base["entities"] = [
		{"id": "a", "x": 1, "y": 1, "props": {"text": "alt", "opened": false}},
		{"id": "gone", "x": 0, "y": 0},
		{"id": "taken", "x": 2, "y": 0},
	]
	var saved := layers.duplicate()
	saved["entities"] = [
		{"id": "a", "x": 1, "y": 1, "props": {"text": "alt", "opened": true}},
		{"id": "gone", "x": 0, "y": 0},
		{"id": "dropped", "x": 3, "y": 3},
	]
	var shipped := layers.duplicate()
	shipped["cells"] = "AQE="
	shipped["entities"] = [
		{"id": "a", "x": 1, "y": 1, "props": {"text": "neu", "opened": false}},
		{"id": "taken", "x": 2, "y": 0},
		{"id": "new", "x": 5, "y": 5},
	]
	var out := MapMigration.merge(base, saved, shipped)
	assert_eq(out["cells"], "AQE=")
	var ids: Array = out["entities"].map(func(e: Dictionary) -> String: return e["id"])
	assert_eq(ids, ["a", "dropped", "new"])
	assert_eq(out["entities"][0]["props"], {"text": "neu", "opened": true})


func test_changed_map_size_starts_map_fresh() -> void:
	var base := {"cells": "AAE=", "h_edges": "AAA=", "v_edges": "AAA=", "entities": []}
	var shipped := {"cells": "AAEA", "h_edges": "AAAA", "v_edges": "AAAA", "entities": []}
	var out := MapMigration.merge(base, base, shipped)
	assert_eq(out["cells"], "AAEA")
	assert_eq(Marshalls.base64_to_raw(out["explored"]).size(), 3)


## Stand aus v0.10.1, in dem der Fährmann schon abgefahren ist: Der später ergänzte Kahn
## taucht nicht auf, neue Grafiken kommen trotzdem an.
func test_barge_stays_away_when_ferryman_is_gone() -> void:
	_load_fixture("0.10.1")
	await wait_process_frames(2)
	_assert_forest_updated_with_progress()
	assert_true(Game.get_flag("ferryman_gone"))
	assert_true(Game.map.get_entity("npc_ferryman").is_empty())
	assert_true(Game.map.get_entity("deco_barge").is_empty(), "kein Kahn ohne Fährmann")
	assert_string_contains(Game.map.get_entity("note_jorun")["props"]["sprite"], "deco/common/note")


func test_barge_arrives_in_old_save_with_ferryman() -> void:
	_load_fixture("0.9.5")
	await wait_process_frames(2)
	assert_false(Game.map.get_entity("npc_ferryman").is_empty())
	assert_false(Game.map.get_entity("deco_barge").is_empty())


## Alle neuen Objekte (Paket A und B) kommen auf beiden schon besuchten Karten an.
func test_all_new_entities_arrive_in_old_save() -> void:
	_load_fixture("0.9.5")
	for id: String in ["forest_1", "cellar_1"]:
		var old := {}
		for c: Dictionary in MapMigration._legacy[id][-1]["entities"]:
			old[c["id"]] = true
		var added := 0
		for e in MapLoader.load_map(id).entities:
			var props: Dictionary = e.get("props", {})
			if old.has(e["id"]) or props.has("requires_flag") or props.has("hidden_flag"):
				continue
			added += 1
			assert_false(Game.map_states[id].get_entity(e["id"]).is_empty(), str(e["id"]))
		assert_gt(added, 3, id)
