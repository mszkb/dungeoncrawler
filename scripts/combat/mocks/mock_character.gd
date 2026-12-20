class_name CombatMockCharacter
extends Resource
## Mock für den Charakter-Vertrag (docs/interfaces.md, Bereich Klassen & Party).
## Wird genutzt, solange `Party` keine echten Charaktere liefert (Tests,
## eigenständige Kampf-UI, Simulation). Gleiche Felder/Methoden wie `Character`.

var id: String = ""
var display_name: String = ""
var class_id: String = "warrior"
var level: int = 1
var xp: int = 0
var hp: int = 20
var hp_max: int = 20
var mp: int = 0
var mp_max: int = 0
var attributes: Dictionary = {"str": 10, "dex": 10, "con": 10, "int": 10, "wis": 10, "cha": 10}
var skills: Dictionary = {}
var row: int = 0
var status: Dictionary = {}
var portrait: Texture2D = null
var equipment: Dictionary = {}
## Nur Mock: bekannte Zauber (echte Daten liefert Spells.known_spells()).
var spells: Array = []
## Nur Mock: feste Werte überschreiben die Ableitung aus Attributen.
var stat_overrides: Dictionary = {}


static func create(
	p_id: String, p_name: String, p_class: String, p_row: int, p_attrs: Dictionary
) -> CombatMockCharacter:
	var c := CombatMockCharacter.new()
	c.id = p_id
	c.display_name = p_name
	c.class_id = p_class
	c.row = p_row
	for k in p_attrs:
		c.attributes[k] = p_attrs[k]
	c.hp_max = 10 + int(c.attributes["con"])
	c.hp = c.hp_max
	if p_class in ["mage", "cleric"]:
		c.mp_max = 6 + int(c.attributes["int" if p_class == "mage" else "wis"]) / 2
		c.mp = c.mp_max
	return c


func is_alive() -> bool:
	return hp > 0 and not status.has("dead")


func take_damage(amount: int, _type: String = "physical") -> int:
	var dealt := mini(maxi(amount, 0), hp)
	hp -= dealt
	return dealt


func heal(amount: int) -> int:
	if status.has("dead"):
		return 0
	var healed := mini(maxi(amount, 0), hp_max - hp)
	hp += healed
	return healed


func get_stat(stat_name: String) -> int:
	if stat_overrides.has(stat_name):
		return int(stat_overrides[stat_name])
	match stat_name:
		"attack":
			return int(attributes.get("str", 10)) / 2 + level + 2
		"defense":
			return int(attributes.get("con", 10)) / 3 + 1
		"speed":
			return int(attributes.get("dex", 10))
		"magic":
			return maxi(int(attributes.get("int", 10)), int(attributes.get("wis", 10)))
	return 0


func add_xp(amount: int) -> void:
	xp += amount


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
		"row": row,
		"status": status.duplicate(true),
		"spells": spells.duplicate(),
	}


static func from_dict(d: Dictionary) -> CombatMockCharacter:
	var c := CombatMockCharacter.new()
	for k in d:
		if k in c:
			c.set(k, d[k])
	return c


## Standard-Testparty: zwei Kämpfer vorne, Magier und Kleriker hinten.
static func default_party() -> Array:
	var war := create("hero_1", "Brannoc", "warrior", 0, {"str": 16, "con": 16, "dex": 10})
	var rog := create("hero_2", "Wisp", "rogue", 0, {"str": 12, "con": 12, "dex": 16})
	var mag := create("hero_3", "Ysolde", "mage", 1, {"int": 16, "con": 9, "dex": 11})
	mag.spells = ["fire_bolt", "sleep", "frost_wave"]
	var cle := create("hero_4", "Bruder Odo", "cleric", 1, {"wis": 15, "con": 12, "dex": 9})
	cle.spells = ["heal", "bless", "cure"]
	return [war, rog, mag, cle]
