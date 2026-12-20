class_name UiMockParty
extends RefCounted
## Mock des Party-Autoloads (docs/interfaces.md), solange `Party` ein Stub ist.
## Nur für UI-Entwicklung, Tests und Screenshots.

var members: Array = []
var inventory := UiMockInventory.new()
var gold: int = 0


static func create_default() -> UiMockParty:
	var p := UiMockParty.new()
	p.members = [
		UiMockCharacter.make("c1", "Brann", "warrior", 34, 0, 0),
		UiMockCharacter.make("c2", "Ilsa", "rogue", 22, 4, 0),
		UiMockCharacter.make("c3", "Odo", "cleric", 24, 18, 1),
		UiMockCharacter.make("c4", "Mira", "mage", 16, 26, 1),
	]
	var brann: UiMockCharacter = p.members[0]
	brann.attributes = {"str": 15, "dex": 11, "con": 14, "int": 7, "wis": 8, "cha": 10}
	brann.skills = {"sword": 3, "shield": 2}
	brann.equipment = {"hand_r": "short_sword", "body": "leather_armor"}
	brann.hp = 27
	brann.attribute_points = 3
	brann.xp = 120
	var ilsa: UiMockCharacter = p.members[1]
	ilsa.attributes = {"str": 10, "dex": 16, "con": 11, "int": 10, "wis": 9, "cha": 12}
	ilsa.skills = {"dagger": 3, "locks": 2}
	ilsa.equipment = {"hand_r": "dagger"}
	ilsa.status = {"poison": {"turns": 3, "power": 2, "source": "spinne"}}
	var odo: UiMockCharacter = p.members[2]
	odo.attributes = {"str": 12, "dex": 9, "con": 12, "int": 9, "wis": 15, "cha": 11}
	odo.mp = 11
	var mira: UiMockCharacter = p.members[3]
	mira.attributes = {"str": 7, "dex": 12, "con": 9, "int": 16, "wis": 12, "cha": 10}
	mira.status = {"shield": {"turns": 5, "power": 2, "source": "zauber"}}
	p.gold = 75
	p.inventory.items = {
		"healing_potion": 3,
		"mana_potion": 1,
		"long_sword": 1,
		"wooden_shield": 1,
		"leather_cap": 1,
		"rusty_key": 1,
		"torch": 2,
	}
	return p


func get_alive() -> Array:
	return members.filter(func(c: Object) -> bool: return c.is_alive())


func get_front_row() -> Array:
	return members.filter(func(c: Object) -> bool: return c.row == 0)


func get_back_row() -> Array:
	return members.filter(func(c: Object) -> bool: return c.row == 1)


func add_member(c: Object) -> void:
	members.append(c)
	Events.party_changed.emit()


func remove_member(member_id: String) -> void:
	members = members.filter(func(c: Object) -> bool: return c.id != member_id)
	Events.party_changed.emit()


func rest() -> void:
	for c: Object in members:
		if c.is_alive():
			c.hp = c.hp_max
			c.mp = c.mp_max
			Events.character_changed.emit(c)
	Events.log_message("Die Gruppe rastet und erholt sich.", "info")
