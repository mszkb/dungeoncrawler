extends GutTest
## Paket D: Fackeln, Dunkelheit, Proviant, Rasten mit Überfallrisiko, Speicherstände.

const SAVE_DIR := "user://test_survival/"
const DARK := Vector2i(12, 3)  # cellar_1, außerhalb der Rast-Zone
const SAFE := Vector2i(2, 9)  # cellar_1, Rast-Zone

var _encounters: Array = []
var _log: Array[String] = []


func before_each() -> void:
	Game.reset()
	Spells.reset()
	Combat.reset()
	Idle.reset()
	Party.start_new_party(CharacterGenerator.build_preset("classic"))
	Survival.load_config()
	Survival.rng.seed = 1
	SaveSystem.save_dir = SAVE_DIR
	_encounters.clear()
	_log.clear()
	# Kämpfe nur mitschreiben, nicht starten
	Events.encounter_triggered.disconnect(Combat.start_encounter)
	Events.encounter_triggered.connect(_on_encounter)
	Events.message_logged.connect(_on_log)


func after_each() -> void:
	Events.encounter_triggered.disconnect(_on_encounter)
	Events.message_logged.disconnect(_on_log)
	Events.encounter_triggered.connect(Combat.start_encounter)
	SaveSystem.delete_save(5)
	SaveSystem.save_dir = SaveSystem.SAVE_DIR
	Party.reset()
	Game.reset()
	Spells.reset()
	Idle.reset()
	Combat.reset()


func _on_encounter(e: Dictionary) -> void:
	_encounters.append(e)


func _on_log(text: String, _category: String) -> void:
	_log.append(text)


func _enter(map_id: String, pos: Vector2i) -> void:
	Game.mode = Game.Mode.EXPLORE
	Game.load_map(map_id, pos, Dir.E)


func _steps(n: int) -> void:
	for i in n:
		Events.player_moved.emit(Game.mover.pos, Game.mover.facing)


func _no_food() -> void:
	Party.inventory.remove_item("ration", Party.inventory.count("ration"))


func _no_torches() -> void:
	Party.inventory.remove_item("torch", Party.inventory.count("torch"))


# --- Fackeln --------------------------------------------------------------------------


func test_start_supplies() -> void:
	assert_eq(Party.inventory.count("torch"), 4)
	assert_eq(Party.inventory.count("ration"), 8)


func test_torch_lights_itself_on_dark_map() -> void:
	_enter("cellar_1", DARK)
	assert_true(Survival.torch_lit)
	assert_eq(Party.inventory.count("torch"), 3)
	assert_eq(Game.light_bonus, 1.5)
	assert_eq(Game.sight_limit, Game.MAX_SIGHT)


func test_torch_burns_down_and_next_is_lit() -> void:
	_enter("cellar_1", DARK)
	_steps(Survival.torch_left - 24)
	assert_almost_eq(Game.light_bonus, 0.7, 0.001, "brennt schwächer aus")
	_steps(24)
	assert_true(Survival.torch_lit, "nächste Fackel")
	assert_eq(Survival.torch_left, Survival.burn_steps())
	assert_eq(Party.inventory.count("torch"), 2)
	assert_eq(Game.light_bonus, 1.5)


func test_last_torch_leaves_darkness() -> void:
	_enter("cellar_1", DARK)
	_no_torches()
	_steps(Survival.torch_left)
	assert_false(Survival.torch_lit)
	assert_has(_log, "Letzte Fackel abgebrannt.")
	assert_eq(Game.light_bonus, 0.0)
	assert_lt(Game.sight_limit, 3.0)
	assert_eq(Game.mover.sight_depth, 2, "Karte zeichnet weniger mit")
	assert_true(Game.mover.can_step(Dir.E) or Game.mover.can_step(Dir.S), "Laufen geht weiter")


func test_no_burning_in_daylight_or_safe_zone() -> void:
	_enter("forest_1", Vector2i(8, 1))
	_steps(10)
	assert_false(Survival.torch_lit, "am Tag keine Fackel")
	assert_eq(Game.sight_limit, Game.MAX_SIGHT)
	_enter("cellar_1", DARK)
	Game.mover.place(SAFE, Dir.E)
	var left := Survival.torch_left
	_steps(10)
	assert_eq(Survival.torch_left, left)
	Survival.douse_torch()
	assert_eq(Game.sight_limit, Game.MAX_SIGHT, "Rast-Zone ist beleuchtet")


func test_forest_night_torch_is_manual() -> void:
	_enter("forest_1", Vector2i(8, 1))
	World.set_time_of_day(23.0)
	_steps(1)
	assert_false(Survival.torch_lit)
	Survival.toggle_torch()
	assert_true(Survival.torch_lit)
	assert_eq(Game.light_bonus, 1.5)
	World.set_time_of_day(12.0)
	var left := Survival.torch_left
	_steps(5)
	assert_eq(Survival.torch_left, left)
	assert_eq(Game.light_bonus, 0.0, "bei Tag weggesteckt")


func test_toggle_keeps_the_rest() -> void:
	_enter("cellar_1", DARK)
	_steps(50)
	var left := Survival.torch_left
	Survival.toggle_torch()
	_steps(5)
	assert_false(Survival.torch_lit, "von Hand gelöscht bleibt gelöscht")
	assert_eq(Survival.torch_left, left)
	Survival.toggle_torch()
	assert_true(Survival.torch_lit)
	assert_eq(Survival.torch_left, left)
	assert_eq(Party.inventory.count("torch"), 3, "keine neue Fackel verbraucht")


func test_use_item_from_inventory() -> void:
	_enter("forest_1", Vector2i(8, 1))
	assert_false(Party.use_item("torch")["ok"], "am Tag nicht verschwenden")
	assert_eq(Party.inventory.count("torch"), 4)
	_enter("cellar_1", DARK)
	assert_false(Party.use_item("torch")["ok"], "brennt schon")
	Survival.douse_torch()
	assert_true(Party.use_item("torch")["ok"])
	assert_eq(Party.inventory.count("torch"), 3, "angebrannte zuerst")


func test_spell_light_spares_the_torch() -> void:
	_enter("cellar_1", DARK)
	var left := Survival.torch_left
	Game.set_light_bonus(2.0, "spell")
	_steps(10)
	assert_eq(Survival.torch_left, left)
	Survival.douse_torch()
	assert_eq(Game.sight_limit, Game.MAX_SIGHT)
	Game.set_light_bonus(0.0, "spell")
	assert_lt(Game.sight_limit, 3.0)


func test_combat_rounds_burn() -> void:
	_enter("cellar_1", DARK)
	var left := Survival.torch_left
	Events.combat_ended.emit({"result": "fled", "rounds": 6})
	assert_eq(Survival.torch_left, left - 6)


func test_map_meta_overrides_darkness() -> void:
	var m := MapLoader.load_map("cellar_1")
	assert_true(Survival.is_dark_map(m))
	m.meta["dark"] = false
	assert_false(Survival.is_dark_map(m))


# --- Idle -----------------------------------------------------------------------------


func test_idle_and_offline_cost_nothing() -> void:
	_enter("cellar_1", DARK)
	var left := Survival.torch_left
	Game.mode = Game.Mode.IDLE
	_steps(600)
	assert_eq(Survival.torch_left, left)
	Game.mode = Game.Mode.EXPLORE
	Events.idle_report_ready.emit({"seconds": 72 * 3600.0})
	_steps(1)
	assert_eq(Party.inventory.count("ration"), 8)
	assert_eq(Survival.hunger_state(), Survival.Hunger.SATED)


# --- Proviant -------------------------------------------------------------------------


func test_party_eats_on_its_own() -> void:
	_enter("forest_1", Vector2i(8, 1))
	_steps(545)
	assert_eq(Party.inventory.count("ration"), 4)
	assert_eq(Survival.hunger_state(), Survival.Hunger.SATED)


func test_shared_meal_reduces_hunger_partly() -> void:
	_enter("forest_1", Vector2i(8, 1))
	_no_food()
	Party.inventory.add_item("ration", 2)
	_steps(541)
	assert_eq(Party.inventory.count("ration"), 0)
	assert_almost_eq(float(Survival.hunger_minutes), 540.0, 5.0)


func test_starving_never_kills() -> void:
	_enter("forest_1", Vector2i(8, 1))
	_no_food()
	_steps(545)
	assert_eq(Survival.hunger_state(), Survival.Hunger.HUNGRY)
	var c := Party.members[0]
	assert_eq(c.hp, c.hp_max, "hungrig ist nur eine Warnung")
	_steps(545)
	assert_eq(Survival.hunger_state(), Survival.Hunger.STARVING)
	_steps(1500)
	for m in Party.members:
		assert_eq(m.hp, ceili(m.hp_max * 0.5))


# --- Rasten ---------------------------------------------------------------------------


func test_safe_rest_restores_everything() -> void:
	_enter("cellar_1", SAFE)
	var c := Party.members[0]
	c.hp = 1
	assert_eq(Survival.rest_info()["risk"], "sicher")
	var before := World.minutes
	for i in 20:
		Party.inventory.add_item("ration", 4)
		assert_false(Survival.rest()["ambush"])
	assert_eq(c.hp, c.hp_max)
	assert_eq(World.minutes, before + 20 * 480)
	assert_eq(Survival.hunger_minutes, 0)
	assert_true(_encounters.is_empty())


func test_rest_without_food_is_limited_but_possible() -> void:
	_enter("cellar_1", SAFE)
	_no_food()
	var c := Party.members[0]
	c.hp = 1
	assert_true(Survival.rest()["ok"])
	assert_eq(c.hp, ceili(c.hp_max * 0.5))
	c.hp = c.hp_max
	Survival.rest()
	assert_eq(c.hp, c.hp_max, "Rast senkt nie TP")
	assert_gt(Survival.hunger_minutes, 900)


func test_ambush_interrupts_and_starts_fight() -> void:
	_enter("cellar_1", DARK)
	Survival.config["rest"]["chance_max"] = 1.0
	Survival.config["rest"]["biomes"]["cellar"]["chance"] = 1.0
	var c := Party.members[0]
	c.hp = 1
	var before := World.minutes
	var res := Survival.rest()
	assert_true(res["ambush"])
	assert_between(int(res["hours"]), 2, 6)
	assert_eq(World.minutes, before + int(res["hours"]) * 60)
	assert_eq(_encounters.size(), 1)
	assert_false(CombatData.group(_encounters[0]["group"]).is_empty())
	assert_eq(_encounters[0]["source"], "rest")
	assert_eq(int(_encounters[0]["level"]), 2)
	assert_between(c.hp, 2, c.hp_max - 1)


func test_risk_depends_on_place_time_and_enemies() -> void:
	_enter("forest_1", Vector2i(8, 1))
	var spawns := Game.map.get_entities_of_type("monster_spawn")
	for e in spawns:
		Game.map.remove_entity(str(e["id"]))
	assert_almost_eq(float(Survival.rest_info()["chance"]), 0.15, 0.001)
	World.set_time_of_day(23.0)
	assert_almost_eq(float(Survival.rest_info()["chance"]), 0.225, 0.001)
	Game.map.add_entity({"id": "x", "type": "monster_spawn", "x": 8, "y": 3, "props": {}})
	assert_almost_eq(float(Survival.rest_info()["chance"]), 0.475, 0.001)
	assert_eq(Survival.rest_info()["risk"], "hoch")


func test_cleared_map_is_safe() -> void:
	_enter("vault_1", Vector2i(13, 1))
	assert_gt(float(Survival.rest_info()["chance"]), 0.0)
	Game.set_flag("velmor_defeated")
	assert_eq(float(Survival.rest_info()["chance"]), 0.0)


## Jede Rast-Zone jeder Karte: kein Überfall, und der Text sagt es ohne Vorwissen.
func test_every_safe_place_is_safe_and_says_why() -> void:
	add_child_autofree(DungeonObjects.new())
	for id: String in ["forest_1", "cellar_1", "cellar_2", "crypt_1", "vault_1"]:
		var zones := MapLoader.load_map(id).get_entities_of_type("safe_zone")
		assert_gte(zones.size(), 2, "%s: mehrere sichere Orte" % id)
		for z in zones:
			var pos := Vector2i(int(z["x"]), int(z["y"]))
			_log.clear()
			_enter(id, pos)
			World.set_time_of_day(23.0)
			assert_eq(float(Survival.rest_info()["chance"]), 0.0, z["id"])
			assert_true(Combat.director.random_source_at(pos).is_empty(), z["id"])
			assert_string_contains(Survival.safety_text(), "Sicherer Rastplatz")
			assert_eq(Survival.safety_text(), str(z["props"]["text"]))
			assert_has(_log, Survival.safety_text(), "%s beim Betreten" % z["id"])


## Lagerfeuer stehen in Rast-Zonen, sind sichtbar und haben ein freies Feld daneben.
func test_campfires_stand_in_safe_zones() -> void:
	for id: String in ["forest_1", "cellar_1", "cellar_2", "crypt_1", "vault_1"]:
		var m := MapLoader.load_map(id)
		var reach: Dictionary = MapValidator.check(m)["reachable"]
		var fires := m.get_entities_of_type("campfire")
		assert_gte(fires.size(), 2, id)
		for f in fires:
			var c := Vector2i(int(f["x"]), int(f["y"]))
			assert_true(LevelRules.is_safe(m, c), f["id"])
			var free := range(4).filter(
				func(d: int) -> bool:
					var n := c + Dir.vec(d)
					return reach.has(n) and LevelRules.is_safe(m, n)
			)
			assert_gt(free.size(), 0, "%s erreichbar" % f["id"])


func test_text_repeats_on_every_visit_and_unsafe_rest_explains() -> void:
	add_child_autofree(DungeonObjects.new())
	_enter("vault_1", Vector2i(12, 13))
	assert_string_contains(Survival.safety_text(), "Gasthaus")
	for i in 2:
		_log.clear()
		Game.mover.place(Vector2i(12, 13), Dir.W)
		Events.cell_entered.emit(Vector2i(12, 13))
		Game.mover.perform(GridMover.Action.FORWARD)
		assert_eq(Game.mover.pos, Vector2i(11, 13))
		assert_eq(_log.count(Survival.safety_text()), 1)


func test_passing_a_camp_gives_a_hint() -> void:
	add_child_autofree(DungeonObjects.new())
	_enter("cellar_1", Vector2i(13, 10))
	Game.mover.place(Vector2i(13, 10), Dir.N)
	_log.clear()
	Game.mover.perform(GridMover.Action.FORWARD)
	assert_eq(Game.mover.pos, Vector2i(13, 9))
	assert_eq(_log.filter(func(t: String) -> bool: return "Feuerschein" in t).size(), 1)


func test_inn_is_safe() -> void:
	_enter("cellar_1", Vector2i(3, 3))
	assert_eq(float(Survival.rest_info()["chance"]), 0.0)
	assert_string_contains(Survival.safety_text(), "Gasthaus")


func test_ambush_tables_exist() -> void:
	for biome: String in Survival.config["rest"]["biomes"]:
		var table := str(Survival.config["rest"]["biomes"][biome]["table"])
		assert_ne(CombatData.pick_group(table, Survival.rng), "", biome)


func test_no_rest_in_combat() -> void:
	_enter("cellar_1", DARK)
	Game.mode = Game.Mode.COMBAT
	assert_false(Survival.rest()["ok"])
	assert_false(Party.rest({"cost": 0})["ok"])


# --- Speicherstände -------------------------------------------------------------------


func test_save_roundtrip() -> void:
	_enter("cellar_1", DARK)
	_steps(40)
	var left := Survival.torch_left
	var hunger := Survival.hunger_minutes
	assert_eq(SaveSystem.save_game(5), OK)
	Game.reset()
	assert_eq(Game.light_bonus, 0.0)
	assert_eq(SaveSystem.load_game(5), OK)
	assert_true(Survival.torch_lit)
	assert_eq(Survival.torch_left, left)
	assert_eq(Survival.hunger_minutes, hunger)
	assert_eq(Game.light_bonus, 1.5)
	assert_eq(Party.inventory.count("torch"), 3)


func test_old_save_without_section_gets_torches() -> void:
	_enter("cellar_1", DARK)
	_no_torches()
	SaveSystem.save_game(5)
	var data := SaveSystem.read_slot(5)
	(data["sections"] as Dictionary).erase("survival")
	var f := FileAccess.open(SaveSystem.slot_path(5), FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()
	Survival.hunger_minutes = 5000
	Game.reset()
	assert_eq(SaveSystem.load_game(5), OK)
	assert_eq(Survival.hunger_minutes, 0)
	assert_true(Survival.torch_lit, "steht nicht im Dunkeln")
	assert_eq(Party.inventory.count("torch"), 3)
