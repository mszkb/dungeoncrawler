extends GutTest
## Inhaltliche Kartenprüfung (#4, #50) – für alle ausgelieferten Karten und Negativfälle.

const LEVEL_MAPS := [
	"forest_1",
	"cellar_1",
	"cellar_2",
	"vault_1",
	"crypt_1",
	"tower_1",
	"inn_1",
	"town_1",
	"pass_1",
	"moor_1",
	"bridge_1"
]
const BIOMES := {
	"forest_1": "forest",
	"cellar_1": "cellar",
	"cellar_2": "cellar",
	"vault_1": "vault",
	"crypt_1": "vault",
	"tower_1": "tower",
	"inn_1": "inn",
	"town_1": "town",
	"pass_1": "pass",
	"moor_1": "moor",
	"bridge_1": "bridge",
}

## Kleine Karte: Start links, Ausgang rechts hinter verschlossener Tür.
const LOCKED := {
	"id": "locked",
	"blocks": ["#######", "#..L.>#", "#c#####"],
	"start": {"x": 1, "y": 1, "facing": "E"},
	"legend":
	{
		"L": {"type": "door", "id": "d", "cell": "D", "props": {"locked": true, "key": "k1"}},
		"c": {"type": "chest", "id": "c", "props": {"blocks": true, "loot": []}},
	},
	"entities":
	[
		{
			"id": "exit",
			"type": "stairs",
			"x": 5,
			"y": 1,
			"props": {"target_map": "forest_1", "target_x": 3, "target_y": 20}
		}
	],
}
## Sichtbare Gegner, die einen Weg versperren (#83): [Feld des Gegners, Feld dahinter].
const BLOCKERS := {
	"pass_1": [[Vector2i(4, 6), Vector2i(3, 2)]],
	"moor_1": [[Vector2i(5, 9), Vector2i(5, 15)]],
	"forest_1":
	[
		[Vector2i(1, 6), Vector2i(1, 2)],
		[Vector2i(12, 7), Vector2i(20, 2)],
		[Vector2i(16, 11), Vector2i(20, 12)],
	],
	"cellar_1": [[Vector2i(8, 3), Vector2i(13, 8)], [Vector2i(7, 15), Vector2i(3, 16)]],
	"cellar_2": [[Vector2i(14, 8), Vector2i(9, 12)], [Vector2i(4, 10), Vector2i(3, 13)]],
	"vault_1":
	[
		[Vector2i(8, 10), Vector2i(14, 15)],
		[Vector2i(8, 18), Vector2i(3, 18)],
		[Vector2i(15, 21), Vector2i(12, 23)],
	],
	"crypt_1":
	[
		[Vector2i(10, 10), Vector2i(12, 10)],
		[Vector2i(2, 5), Vector2i(1, 3)],
		[Vector2i(7, 3), Vector2i(7, 2)],
	],
}


func _locked_map(loot: Array) -> DungeonMap:
	var src := LOCKED.duplicate(true)
	src["legend"]["c"]["props"]["loot"] = loot
	return MapLoader.from_dict(BlockMap.convert_source(src))


func test_level_maps_exist_and_load() -> void:
	for id in LEVEL_MAPS:
		var m := MapLoader.load_map(id)
		assert_not_null(m, id)
		assert_eq(MapLoader.last_errors.size(), 0, "%s: %s" % [id, MapLoader.last_errors])
		assert_eq(m.biome, BIOMES[id], id)


func test_level_maps_pass_validator() -> void:
	for id in LEVEL_MAPS:
		var r := MapValidator.check(MapLoader.load_map(id))
		assert_eq(r["errors"].size(), 0, "%s: %s" % [id, r["errors"]])
		assert_eq(r["warnings"].size(), 0, "%s: %s" % [id, r["warnings"]])


func test_all_shipped_maps_pass_validator() -> void:
	for f in DirAccess.get_files_at(MapLoader.MAP_DIR):
		if f.ends_with(".json"):
			var r := MapValidator.check(MapLoader.load_map(MapLoader.MAP_DIR + f))
			assert_eq(r["errors"].size(), 0, "%s: %s" % [f, r["errors"]])


func test_level_sizes_follow_design() -> void:
	# docs/level-design.md: Hauptebenen 24x24 .. 32x32, Gewölbe am größten
	for id in ["forest_1", "cellar_1", "vault_1"]:
		var m := MapLoader.load_map(id)
		assert_between(m.width, 24, 32, id)
		assert_between(m.height, 24, 32, id)
	assert_eq(MapLoader.load_map("vault_1").width, 32)


func test_progression_chain() -> void:
	# Wald -> Keller -> Kanäle -> Gewölbe und jeweils zurück
	var chain := [["forest_1", "cellar_1"], ["cellar_1", "cellar_2"], ["cellar_2", "vault_1"]]
	for pair in chain:
		assert_true(_has_stairs_to(pair[0], pair[1]), "%s -> %s" % pair)
		assert_true(_has_stairs_to(pair[1], pair[0]), "%s -> %s" % [pair[1], pair[0]])


func _has_stairs_to(from_id: String, to_id: String) -> bool:
	for e in MapLoader.load_map(from_id).get_entities_of_type("stairs"):
		if e.get("props", {}).get("target_map", "") == to_id:
			return true
	return false


func test_each_level_has_boss_npc_and_safe_zone() -> void:
	for id in ["forest_1", "cellar_1"]:
		var m := MapLoader.load_map(id)
		var bosses := m.get_entities_of_type("monster_spawn").filter(
			func(e: Dictionary) -> bool: return e.get("props", {}).get("boss", false)
		)
		assert_eq(bosses.size(), 1, "%s: genau ein Boss" % id)
	# Endboss Velmor ist ein NPC (Dialog startet die Begegnung, docs/story.md)
	var boss := MapLoader.load_map("vault_1").get_entity("npc_vault_boss")
	assert_eq(boss["props"]["hidden_flag"], "velmor_defeated")
	for id in ["forest_1", "cellar_1", "vault_1"]:
		var m := MapLoader.load_map(id)
		assert_gt(m.get_entities_of_type("npc").size(), 0, id)
		assert_gt(m.get_entities_of_type("safe_zone").size(), 0, id)
	var forest := MapLoader.load_map("forest_1")
	assert_true(LevelRules.is_safe(forest, forest.start_pos))


## NPC-Liste aus docs/story.md (Bereich Dialoge): Entity-ID = NPC-ID, Dialog-ID, Flags.
func test_story_npcs_placed() -> void:
	var expected := {
		"forest_1":
		{
			"npc_forest_signpost": ["forest_signpost", {}],
			"npc_forest_hermit": ["forest_hermit", {"hidden_flag": "hermit_gone"}],
			"npc_ferryman": ["forest_ferryman", {"hidden_flag": "ferryman_gone"}],
			"npc_forest_prisoner": ["forest_prisoner", {"hidden_flag": "prisoner_freed"}],
		},
		"cellar_1":
		{
			"npc_cellar_innkeeper": ["cellar_innkeeper", {}],
			"npc_cellar_merchant": ["cellar_merchant", {"requires_flag": "prisoner_freed"}],
			"npc_cellar_ghost": ["cellar_ghost", {}],
			"npc_cellar_guard": ["cellar_guard", {}],
		},
		"vault_1":
		{
			"npc_vault_chronicler": ["vault_chronicler", {}],
			"npc_vault_boss": ["vault_boss", {"hidden_flag": "velmor_defeated"}],
		},
	}
	for id: String in expected:
		var m := MapLoader.load_map(id)
		var npcs: Dictionary = expected[id]
		assert_eq(m.get_entities_of_type("npc").size(), npcs.size(), "%s: Anzahl NPCs" % id)
		for nid: String in npcs:
			var e := m.get_entity(nid)
			assert_false(e.is_empty(), "%s fehlt auf %s" % [nid, id])
			if e.is_empty():
				continue
			assert_eq(e["props"]["dialog"], npcs[nid][0], nid)
			assert_true(e["props"].get("blocks", false), nid)
			var flags: Dictionary = npcs[nid][1]
			for k: String in flags:
				assert_eq(e["props"].get(k, ""), flags[k], "%s.%s" % [nid, k])


func test_area_clear_markers() -> void:
	for id in ["forest_1", "cellar_1", "cellar_2"]:
		var found := false
		for e in MapLoader.load_map(id).get_entities_of_type("stairs"):
			found = found or e["props"].get("clears_area", false)
		assert_true(found, "%s: Abstiegstreppe setzt area_cleared" % id)
	assert_eq(MapLoader.load_map("vault_1").meta.get("clear_on_flag"), "velmor_defeated")


func test_group_ids_follow_schema() -> void:
	for id in LEVEL_MAPS:
		var m := MapLoader.load_map(id)
		for e in m.get_entities_of_type("monster_spawn"):
			var g := str(e["props"]["group"])
			assert_true(g.begins_with(m.biome + "_"), "%s: Gruppe %s" % [id, g])


func test_locked_exit_needs_key() -> void:
	var r := MapValidator.check(_locked_map([]))
	assert_gt(r["errors"].size(), 0, "Ausgang ohne Schlüssel unerreichbar")
	var r2 := MapValidator.check(_locked_map(["k1"]))
	assert_eq(r2["errors"].size(), 0, str(r2["errors"]))
	assert_true(r2["items"].has("k1"))


func test_assume_items_from_previous_level() -> void:
	var m := _locked_map([])
	m.meta["assume_items"] = ["k1"]
	assert_eq(MapValidator.check(m)["errors"].size(), 0)


func test_switch_opens_gate_in_simulation() -> void:
	var src := {
		"id": "gate",
		"blocks": ["######", "#.G.>#", "######"],
		"start": {"x": 1, "y": 1, "facing": "E"},
		"legend": {"G": {"type": "gate", "id": "g", "cell": "G"}},
		"entities":
		[
			{"id": "l", "type": "lever", "x": 1, "y": 1, "facing": "N", "props": {"targets": []}},
			{
				"id": "exit",
				"type": "stairs",
				"x": 4,
				"y": 1,
				"props": {"target_map": "forest_1", "target_x": 3, "target_y": 20}
			},
		],
	}
	assert_gt(
		MapValidator.check(MapLoader.from_dict(BlockMap.convert_source(src)))["errors"].size(), 0
	)
	src["entities"][0]["props"]["targets"] = ["g"]
	var r := MapValidator.check(MapLoader.from_dict(BlockMap.convert_source(src)))
	assert_eq(r["errors"].size(), 0, str(r["errors"]))


func test_missing_targets_reported() -> void:
	var m := _locked_map(["k1"])
	m.add_entity(
		{
			"id": "sw",
			"type": "switch",
			"x": 1,
			"y": 1,
			"facing": "N",
			"props": {"targets": ["nope"]}
		}
	)
	m.add_entity(
		{"id": "st", "type": "stairs", "x": 2, "y": 1, "props": {"target_map": "gibt_es_nicht"}}
	)
	m.add_entity({"id": "np", "type": "npc", "x": 2, "y": 1, "props": {}})
	var errs := "\n".join(MapValidator.check(m)["errors"])
	assert_string_contains(errs, "'nope'")
	assert_string_contains(errs, "gibt_es_nicht")
	assert_string_contains(errs, "npc ohne props.dialog")


func test_edge_entity_must_match_edge() -> void:
	var m := _locked_map(["k1"])
	m.add_entity({"id": "g2", "type": "door", "x": 1, "y": 1, "facing": "N"})
	assert_string_contains("\n".join(MapValidator.check(m)["errors"]), "'g2'")


func test_stairs_targets_walkable() -> void:
	for id in LEVEL_MAPS:
		var m := MapLoader.load_map(id)
		for e in m.get_entities_of_type("stairs") + m.get_entities_of_type("teleporter"):
			var p: Dictionary = e["props"]
			var target := MapLoader.load_map(str(p.get("target_map", id)))
			var cell := Vector2i(int(p["target_x"]), int(p["target_y"]))
			assert_true(target.is_walkable(cell), "%s.%s -> %s" % [id, e["id"], cell])
			# Ankunft nicht direkt auf einer Treppe (sonst Ping-Pong)
			for te in target.get_entities_at(cell):
				assert_ne(te.get("type"), "stairs", "%s.%s landet auf Treppe" % [id, e["id"]])


func test_visible_enemies_block_the_way() -> void:
	for id: String in BLOCKERS:
		var m := MapLoader.load_map(id)
		for pair: Array in BLOCKERS[id]:
			var cell: Vector2i = pair[0]
			var types := m.get_entities_at(cell).map(
				func(e: Dictionary) -> String: return e["type"]
			)
			assert_has(types, "monster_spawn", "%s %s" % [id, cell])
			assert_true(_reachable(m, Vector2i(-1, -1)).has(pair[1]), "%s: Weg frei nach Sieg" % id)
			assert_false(_reachable(m, cell).has(pair[1]), "%s %s umgehbar" % [id, cell])


## Felder ab Start, alle Türen offen, Teleporter inklusive, `banned` gesperrt.
func _reachable(m: DungeonMap, banned: Vector2i) -> Dictionary:
	var seen := {m.start_pos: true}
	var queue: Array[Vector2i] = [m.start_pos]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		var next: Array[Vector2i] = []
		for d in 4:
			if m.get_edge(c, d) != DungeonMap.Edge.WALL:
				next.append(c + Dir.vec(d))
		for e in m.get_entities_at(c):
			var p: Dictionary = e.get("props", {})
			if e["type"] == "teleporter" and not p.has("target_map"):
				next.append(Vector2i(int(p["target_x"]), int(p["target_y"])))
		for n in next:
			if n != banned and m.is_walkable(n) and not seen.has(n):
				seen[n] = true
				queue.append(n)
	return seen
