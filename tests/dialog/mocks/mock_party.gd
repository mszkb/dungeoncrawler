extends RefCounted
## Mock der Party nach Vertrag „Charakter“/„Item“ (docs/interfaces.md).

const MockCharacter := preload("res://tests/dialog/mocks/mock_character.gd")
const MockInventory := preload("res://tests/dialog/mocks/mock_inventory.gd")

var gold := 0
var members: Array = []
var inventory := MockInventory.new()


func add_member_of_class(class_id: String) -> RefCounted:
	var c := MockCharacter.new()
	c.class_id = class_id
	members.append(c)
	return c
