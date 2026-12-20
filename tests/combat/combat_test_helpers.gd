extends RefCounted
## Hilfen für Kampftests: Einheiten/Engines mit festen Werten bauen.


static func hero(
	id: String, row: int = 0, attack: int = 8, defense: int = 2, speed: int = 10, hp: int = 30
) -> CombatMockCharacter:
	var c := CombatMockCharacter.create(id, id.capitalize(), "warrior", row, {})
	c.hp_max = hp
	c.hp = hp
	c.stat_overrides = {"attack": attack, "defense": defense, "speed": speed, "magic": 6}
	return c


static func monster(
	id: String, hp: int = 10, attack: int = 4, defense: int = 0, speed: int = 5, extra := {}
) -> Dictionary:
	var d := {
		"id": id,
		"name": id.capitalize(),
		"hp": hp,
		"attack": attack,
		"defense": defense,
		"speed": speed,
		"xp": 10,
		"gold": [1, 1],
		"row": 0,
	}
	d.merge(extra, true)
	return d


static func enemy(mon: Dictionary, index: int = 1, group: String = "") -> CombatUnit:
	var g := group if not group.is_empty() else "%s#0" % mon["id"]
	return CombatUnit.from_monster(mon, "%s_%d" % [g, index], g)


static func engine(heroes: Array, enemies: Array, seed_value: int = 1) -> CombatEngine:
	var units: Array = []
	for h in heroes:
		units.append(CombatUnit.from_character(h))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var e := CombatEngine.new()
	e.setup({"group": "test", "source": "map", "entity_id": "spawn_1"}, units, enemies, rng)
	return e
