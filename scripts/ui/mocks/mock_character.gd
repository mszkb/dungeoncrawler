class_name UiMockCharacter
extends Resource
## Mock eines Charakters nach docs/interfaces.md (Vertrag v0), bis Klassen & Party
## `Character` liefert. Felder/Methoden identisch, plus `attribute_points` für den
## Level-Up-Dialog.

var id: String = ""
var display_name: String = ""
var class_id: String = "warrior"
var level: int = 1
var xp: int = 0
var hp: int = 10
var hp_max: int = 10
var mp: int = 0
var mp_max: int = 0
var attributes: Dictionary = {"str": 10, "dex": 10, "con": 10, "int": 10, "wis": 10, "cha": 10}
var skills: Dictionary = {}
var row: int = 0
var status: Dictionary = {}
var portrait: Texture2D = null
var equipment: Dictionary = {}
var attribute_points: int = 0


static func make(
	p_id: String, p_name: String, p_class: String, p_hp: int, p_mp: int, p_row: int
) -> UiMockCharacter:
	var c := UiMockCharacter.new()
	c.id = p_id
	c.display_name = p_name
	c.class_id = p_class
	c.hp = p_hp
	c.hp_max = p_hp
	c.mp = p_mp
	c.mp_max = p_mp
	c.row = p_row
	return c


func is_alive() -> bool:
	return hp > 0


func take_damage(amount: int, _type: String = "physical") -> int:
	var dealt := mini(maxi(amount, 0), hp)
	hp -= dealt
	return dealt


func heal(amount: int) -> int:
	var healed := mini(maxi(amount, 0), hp_max - hp)
	hp += healed
	return healed


func get_stat(stat_name: String) -> int:
	match stat_name:
		"attack":
			return int(attributes.get("str", 10)) / 2 + level
		"defense":
			return int(attributes.get("con", 10)) / 2
		"speed":
			return int(attributes.get("dex", 10)) / 2
		"magic":
			return int(attributes.get("int", 10)) / 2
	return 0


func to_dict() -> Dictionary:
	return {
		"id": id,
		"display_name": display_name,
		"class_id": class_id,
		"level": level,
		"xp": xp,
		"hp": hp,
		"hp_max": hp_max,
		"mp": mp,
		"mp_max": mp_max,
		"attributes": attributes.duplicate(),
		"skills": skills.duplicate(),
		"row": row,
		"status": status.duplicate(true),
		"equipment": equipment.duplicate(),
		"attribute_points": attribute_points,
	}


static func from_dict(d: Dictionary) -> UiMockCharacter:
	var c := UiMockCharacter.new()
	for key in d:
		if key in c:
			c.set(key, d[key])
	return c
