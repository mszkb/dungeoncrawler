extends GutTest
## Begegnungen auf der Karte (#36): sichtbare Gegner, Verfolgung, Zonen.

const MAP := {
	"id": "enc_test",
	"biome": "cellar",
	"width": 6,
	"height": 3,
	"layout":
	[
		"+-+-+-+-+-+-+",
		"|. . . . . .|",
		"+ + + + + + +",
		"|. . .|. . .|",
		"+ + + + + + +",
		"|. . . . . .|",
		"+-+-+-+-+-+-+",
	],
	"start": {"x": 0, "y": 0, "facing": "E"},
	"entities":
	[
		{
			"id": "rats_1",
			"type": "monster_spawn",
			"x": 4,
			"y": 0,
			"props":
			{
				"group": "cellar_rats",
				"sprite": "res://assets/gfx/placeholder/monster.png",
				"move": "chase"
			}
		},
		{
			"id": "guard_1",
			"type": "monster_spawn",
			"x": 3,
			"y": 1,
			"props": {"group": "cellar_ghouls"}
		},
		{
			"id": "zone_1",
			"type": "encounter_zone",
			"x": 0,
			"y": 2,
			"props": {"table": "cellar_random", "chance": 1.0, "w": 3, "h": 1}
		},
	],
}

var map: DungeonMap
var d: EncounterDirector


func before_each() -> void:
	map = MapLoader.from_dict(MAP)
	d = EncounterDirector.new()
	d.rng.seed = 1


func test_setup_moves_sprite_and_blocks() -> void:
	var changed := d.setup_map(map)
	assert_true("rats_1" in changed)
	var props: Dictionary = map.get_entity("rats_1")["props"]
	assert_false(props.has("sprite"), "Renderer soll nicht doppelt zeichnen")
	assert_eq(props["actor_sprite"], "res://assets/gfx/placeholder/monster.png")
	assert_true(map.has_blocking_entity(Vector2i(4, 0)))
	assert_eq(
		EncounterDirector.sprite_of(map.get_entity("guard_1")),
		CombatData.group_sprite("cellar_ghouls")
	)


func test_chaser_steps_one_tile_towards_player() -> void:
	d.setup_map(map)
	var res := d.on_player_moved(Vector2i(1, 0))
	assert_eq(res[0], ["rats_1"])
	var e := map.get_entity("rats_1")
	assert_eq(Vector2i(e["x"], e["y"]), Vector2i(3, 0), "genau ein Tile, ohne Tween")
	assert_true(res[1].is_empty())
	res = d.on_player_moved(Vector2i(1, 0))
	assert_eq(res[1]["entity_id"], "rats_1", "benachbart → Kampf")
	assert_eq(res[1]["group"], "cellar_rats")
	assert_eq(res[1]["source"], "map")


func test_chaser_ignores_player_out_of_range() -> void:
	map.get_entity("rats_1")["props"]["aggro"] = 2
	d.setup_map(map)
	var res := d.on_player_moved(Vector2i(0, 0))
	assert_true(res[0].is_empty())


func test_wall_prevents_contact() -> void:
	map.remove_entity("rats_1")
	d.setup_map(map)
	# guard_1 bei (3,1), Wand östlich von (2,1)
	assert_true(d.contact(Vector2i(2, 1)).is_empty())
	assert_eq(d.contact(Vector2i(3, 2))["entity_id"], "guard_1")


func test_paused_roamer_does_not_engage() -> void:
	map.remove_entity("rats_1")
	d.setup_map(map)
	d.pause("guard_1", 2)
	var res := d.on_player_moved(Vector2i(3, 2))
	assert_true(res[1].is_empty())
	res = d.on_player_moved(Vector2i(3, 2))
	assert_eq(res[1]["entity_id"], "guard_1", "Pause nach 2 Schritten vorbei")


func test_zone_triggers_after_rest() -> void:
	d.rules = {"min_steps": 5}
	d.setup_map(map)
	d.combat_finished()
	assert_true(d.on_cell_entered(Vector2i(1, 2)).is_empty(), "Ruhephase nach Kampf")
	d.steps_since_combat = d.min_steps()
	var enc := d.on_cell_entered(Vector2i(1, 2))
	assert_eq(enc["source"], "random")
	assert_true(str(enc["group"]).begins_with("cellar_"))
	assert_true(d.on_cell_entered(Vector2i(5, 2)).is_empty(), "außerhalb der Zone")


func test_defeat_removes_and_persists() -> void:
	d.setup_map(map)
	assert_true(d.defeat("guard_1"))
	assert_true(map.get_entity("guard_1").is_empty())
	var saved := d.save_data()
	var fresh := MapLoader.from_dict(MAP)
	var d2 := EncounterDirector.new()
	d2.load_data(saved)
	d2.setup_map(fresh)
	assert_true(fresh.get_entity("guard_1").is_empty())


func test_respawn_returns_on_reentry() -> void:
	map.get_entity("guard_1")["props"]["respawn"] = true
	d.setup_map(map)
	d.defeat("guard_1")
	assert_true(map.get_entity("guard_1").is_empty())
	d.setup_map(map, true)
	assert_false(map.get_entity("guard_1").is_empty())


func _with_rules(rules: Dictionary) -> void:
	d.rules = rules
	d.setup_map(map)
	d.steps_since_combat = d.min_steps()


func test_map_entry_starts_grace_period() -> void:
	d.steps_since_combat = 99
	d.setup_map(map)
	assert_true(d.on_cell_entered(Vector2i(1, 2)).is_empty())


func test_area_rule_covers_map_outside_zones() -> void:
	_with_rules({"areas": {"enc_test": {"table": "cellar_rats", "chance": 1.0}}})
	var enc := d.on_cell_entered(Vector2i(5, 2))
	assert_eq(enc["group"], "cellar_rats")
	assert_eq(enc["source"], "random")
	assert_eq(d.random_source_at(Vector2i(1, 2))["entity_id"], "zone_1", "Zone hat Vorrang")


func test_zone_scale_zero_switches_zones_off() -> void:
	_with_rules({"areas": {"enc_test": {"zone_scale": 0.0}}})
	for i in 50:
		assert_true(d.on_cell_entered(Vector2i(1, 2)).is_empty())


func test_no_random_fights_near_npcs() -> void:
	map.add_entity({"id": "n", "type": "npc", "x": 5, "y": 2, "props": {}})
	_with_rules({"npc_safe_radius": 2, "areas": {"enc_test": {"table": "x", "chance": 1.0}}})
	assert_true(d.random_source_at(Vector2i(4, 1)).is_empty())
	assert_false(d.random_source_at(Vector2i(2, 0)).is_empty())


func test_modifiers_multiply_chance() -> void:
	var area := {"table": "x", "chance": 0.1, "modifiers": {"time:night": 2.0}}
	_with_rules({"areas": {"enc_test": area}})
	var cell := Vector2i(5, 2)
	assert_almost_eq(float(d.random_source_at(cell)["chance"]), 0.1, 0.001)
	var night := PackedStringArray(["time:night", "weather:clear"])
	assert_almost_eq(float(d.random_source_at(cell, night)["chance"]), 0.2, 0.001)


func test_tension_rises_after_grace_period() -> void:
	d.rules = {"min_steps": 10, "ramp_steps": 20, "ramp_max": 2.0}
	d.steps_since_combat = 9
	assert_eq(d.tension(), 0.0)
	d.steps_since_combat = 19
	assert_almost_eq(d.tension(), 0.5, 0.001)
	d.steps_since_combat = 29
	assert_almost_eq(d.tension(), 1.0, 0.001)
	d.steps_since_combat = 500
	assert_eq(d.tension(), 2.0)


## Schritte bis zu jedem von `count` Kämpfen auf einem Feld.
func _fight_gaps(map_id: String, cell: Vector2i, count: int, seed_value: int) -> Array[int]:
	var director := EncounterDirector.new()
	director.rng.seed = seed_value
	director.setup_map(MapLoader.load_map(map_id))
	var gaps: Array[int] = []
	while gaps.size() < count and director.steps_since_combat < 1000:
		director.steps_since_combat += 1
		if not director.on_cell_entered(cell).is_empty():
			gaps.append(director.steps_since_combat)
			director.combat_finished()
	return gaps


## Soll: seltener als in Wizardry 7, aber spürbar – im Schnitt alle 45–75 Schritte.
func test_shipped_pace() -> void:
	for id: String in ["cellar_1", "cellar_2", "vault_1"]:
		d = EncounterDirector.new()
		d.setup_map(MapLoader.load_map(id))
		var seen := {}
		for y in d.map.height:
			for x in d.map.width:
				var cell := Vector2i(x, y)
				var s := d.random_source_at(cell)
				if not d.map.is_walkable(cell) or s.is_empty() or seen.has(s["chance"]):
					continue
				seen[s["chance"]] = true
				var gaps := _fight_gaps(id, cell, 400, 7)
				assert_eq(gaps.size(), 400)
				var sum := 0
				for g in gaps:
					sum += g
				var mean := sum / 400.0
				gaps.sort()
				gut.p(
					(
						"%s chance %.3f: Schnitt %.0f, 10%% %d, 90%% %d, max %d"
						% [id, s["chance"], mean, gaps[40], gaps[360], gaps[-1]]
					)
				)
				assert_between(mean, 45.0, 75.0, id)
				assert_true(gaps[0] >= d.min_steps(), "Mindestabstand")
		assert_false(seen.is_empty(), id)


func test_same_seed_same_fights() -> void:
	var cell := Vector2i(6, 15)
	assert_eq(_fight_gaps("cellar_1", cell, 20, 3), _fight_gaps("cellar_1", cell, 20, 3))
	assert_ne(_fight_gaps("cellar_1", cell, 20, 3), _fight_gaps("cellar_1", cell, 20, 4))


## Ausgelieferte Daten: Chancen sind Anteile (0..1), Tabellen existieren, der Wald
## (erstes Gebiet) hat nur sichtbare Gegner, die späteren Karten beides.
func test_shipped_rules() -> void:
	var r := RandomNumberGenerator.new()
	var totals := {}
	for id: String in ["forest_1", "crypt_1", "cellar_1", "cellar_2", "vault_1"]:
		d = EncounterDirector.new()
		d.setup_map(MapLoader.load_map(id))
		totals[id] = 0.0
		for y in d.map.height:
			for x in d.map.width:
				if not d.map.is_walkable(Vector2i(x, y)):
					continue
				var s := d.random_source_at(Vector2i(x, y))
				if s.is_empty():
					continue
				totals[id] += float(s["chance"])
				assert_between(float(s["chance"]), 0.0, 0.2)
				assert_ne(CombatData.pick_group(str(s["table"]), r), "", str(s))
	assert_eq(totals["forest_1"], 0.0)
	assert_eq(totals["crypt_1"], 0.0)
	assert_gt(totals["cellar_1"], 0.0)
	assert_gt(totals["cellar_2"], totals["cellar_1"])
	assert_gt(totals["vault_1"], totals["cellar_1"])
