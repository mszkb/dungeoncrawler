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
			"props": {"table": "cellar_random", "chance": 100, "w": 3, "h": 1}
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
	d.setup_map(map)
	d.combat_finished()
	assert_true(d.on_cell_entered(Vector2i(1, 2)).is_empty(), "Ruhephase nach Kampf")
	d.steps_since_combat = EncounterDirector.REST_STEPS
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
