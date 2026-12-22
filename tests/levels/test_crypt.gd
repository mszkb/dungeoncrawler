extends GutTest
## Paket A (docs/gruft-entwurf.md): Friedhof im Wald und Gruft der Totenwache, mit den
## echten Karten über DungeonObjects gespielt.

const GATES := ["gate_front", "gate_middle", "gate_back"]
const LEVERS := ["lever_first", "lever_second", "lever_third"]
const NICHE := "res://assets/gfx/deco/vault/niche.png"

var objs: DungeonObjects


func before_each() -> void:
	Game.reset()
	Party.reset()
	Game.mode = Game.Mode.EXPLORE
	objs = DungeonObjects.new()
	add_child_autofree(objs)
	objs.ambience.fade_enabled = false


func after_each() -> void:
	Game.pop_input_block(LevelAmbience.INPUT_BLOCK)
	Game.reset()
	Party.reset()


func _interact(cell: Vector2i, dir: int) -> void:
	Game.mover.place(cell, dir)
	Events.interact_requested.emit(cell + Dir.vec(dir), dir)


func _open_gates() -> int:
	var n := 0
	for id: String in GATES:
		var ed := LevelRules.entity_edge(Game.map.get_entity(id))
		n += int(LevelRules.is_open_edge(Game.map.get_edge(ed[0], ed[1])))
	return n


func test_graveyard_behind_thicket_leads_to_crypt_and_back() -> void:
	Game.load_map("forest_1")
	assert_eq(Game.map.get_edge(Vector2i(1, 9), Dir.E), DungeonMap.Edge.SECRET)
	Game.mover.place(Vector2i(1, 9), Dir.E)
	assert_false(Game.mover.step(Dir.E), "Dickicht versperrt den Weg")
	_interact(Vector2i(1, 9), Dir.E)
	for i in 2:
		assert_true(Game.mover.step(Dir.E))
	assert_true(Game.get_flag("forest_crypt_found"))
	Game.mover.place(Vector2i(5, 8), Dir.N)
	assert_true(Game.mover.step(Dir.N))
	await wait_process_frames(2)
	assert_eq(Game.map.id, "crypt_1")
	assert_eq(Game.mover.pos, Vector2i(7, 14))
	assert_true(Game.mover.step(Dir.S))
	await wait_process_frames(2)
	assert_eq(Game.map.id, "forest_1")
	assert_eq(Game.mover.pos, Vector2i(5, 8))


## Der Friedhof liegt innen: Ringsum bleibt mindestens eine Baumreihe, der Rand ist Fels.
func test_graveyard_keeps_the_forest_closed() -> void:
	var m := MapLoader.load_map("forest_1")
	for y in range(6, 12):
		for x in range(2, 8):
			if x == 2 or x == 7 or y == 6 or y == 11:
				if Vector2i(x, y) != Vector2i(2, 9):
					assert_true(m.is_solid(Vector2i(x, y)), "Lücke bei %d,%d" % [x, y])
	for i in m.width:
		for p in [Vector2i(i, 0), Vector2i(i, m.height - 1), Vector2i(0, i), Vector2i(23, i)]:
			assert_true(m.is_solid(p), "Kartenrand offen: %s" % p)


## Genau eine Kombination öffnet alle Gitter: Hebel 1 und 3, ohne den mittleren.
func test_only_first_and_third_lever_open_all_gates() -> void:
	for mask in 8:
		Game.reset()
		Game.load_map("crypt_1")
		for i in 3:
			if mask & (1 << i):
				_interact(Vector2i(1, 9 + i), Dir.W)
		assert_eq(_open_gates() == 3, mask == 5, "Hebel-Kombination %d" % mask)


func test_puzzle_can_always_be_corrected() -> void:
	Game.load_map("crypt_1")
	for i in 3:
		_interact(Vector2i(1, 9 + i), Dir.W)
	assert_eq(_open_gates(), 2, "alle drei gezogen: Mitte zu")
	_interact(Vector2i(1, 10), Dir.W)
	assert_eq(_open_gates(), 3)


func test_key_opens_burial_chamber() -> void:
	Game.load_map("crypt_1")
	_interact(Vector2i(7, 8), Dir.N)
	assert_eq(Game.map.get_edge(Vector2i(7, 8), Dir.N), DungeonMap.Edge.OPEN, "Gang vor der Tür")
	_interact(Vector2i(7, 7), Dir.N)
	assert_eq(Game.map.get_edge(Vector2i(7, 7), Dir.N), DungeonMap.Edge.DOOR, "ohne Schlüssel zu")
	_interact(Vector2i(2, 4), Dir.N)
	assert_eq(Party.inventory.count("crypt_key"), 1, "Schlüssel aus der Truhe")
	_interact(Vector2i(7, 7), Dir.N)
	assert_eq(Game.map.get_edge(Vector2i(7, 7), Dir.N), DungeonMap.Edge.DOOR_OPEN)
	assert_eq(Party.inventory.count("crypt_key"), 0, "Schlüssel verbraucht")


func test_only_the_watching_niche_opens_the_secret_door() -> void:
	Game.load_map("crypt_1")
	var wall := Vector2i(13, 8)
	var niches := Game.map.entities.filter(
		func(e: Dictionary) -> bool: return e["props"].get("wall_sprite", "") == NICHE
	)
	assert_eq(niches.size(), 7, "sieben Knochennischen")
	_interact(wall, Dir.N)
	assert_eq(Game.map.get_edge(wall, Dir.N), DungeonMap.Edge.SECRET, "Abtasten hilft nicht")
	for e: Dictionary in niches:
		if e["id"] != "niche_watcher":
			_interact(Vector2i(int(e["x"]), int(e["y"])), int(e["facing"]))
	assert_eq(Game.map.get_edge(wall, Dir.N), DungeonMap.Edge.SECRET)
	_interact(Vector2i(13, 11), Dir.S)
	assert_eq(Game.map.get_edge(wall, Dir.N), DungeonMap.Edge.OPEN)


func test_unique_loot_exists_and_can_be_used() -> void:
	Game.load_map("crypt_1")
	_interact(Vector2i(7, 2), Dir.N)
	_interact(Vector2i(13, 3), Dir.N)
	for id in ["crypt_mace", "crypt_ring"]:
		assert_eq(Party.inventory.count(id), 1, id)
		assert_true(ItemDB.is_equippable(id), id)
		assert_not_null(ItemDB.get_icon(id), id)


func test_crypt_groups_exist() -> void:
	for e in MapLoader.load_map("crypt_1").get_entities_of_type("monster_spawn"):
		var g := str(e["props"]["group"])
		assert_false(CombatData.group(g).is_empty(), g)
