extends Resource
## Mock nach Vertrag "Charakter" (docs/interfaces.md), bis scripts/party/character.gd existiert.

var id: String = "hero"
var display_name: String = "Held"
var class_id: String = "mage"
var level: int = 1
var xp: int = 0
var hp: int = 20
var hp_max: int = 20
var mp: int = 20
var mp_max: int = 20
var attributes: Dictionary = {"str": 10, "dex": 10, "con": 10, "int": 10, "wis": 10, "cha": 10}
var skills: Dictionary = {}
var row: int = 0
var status: Dictionary = {}
var equipment: Dictionary = {}


static func make(p_id: String, p_class: String, p_level := 1) -> Resource:
	var c: Resource = load("res://tests/spells/mocks/mock_character.gd").new()
	c.id = p_id
	c.display_name = p_id.capitalize()
	c.class_id = p_class
	c.level = p_level
	return c


func is_alive() -> bool:
	return hp > 0


func take_damage(amount: int, _type: String) -> int:
	var dealt := mini(hp, maxi(0, amount))
	hp -= dealt
	return dealt


func heal(amount: int) -> int:
	if not is_alive():
		return 0
	var healed := mini(hp_max - hp, maxi(0, amount))
	hp += healed
	return healed


func get_stat(stat_name: String) -> int:
	match stat_name:
		"defense":
			return 0
		"magic":
			return 0
	return 0
