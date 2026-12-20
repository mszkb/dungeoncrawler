extends RefCounted
## Mock nach Vertrag "Charakter" (docs/interfaces.md) – nur was Levels braucht.

var id := "c"
var display_name := "Testheld"
var class_id := "warrior"
var hp := 20
var hp_max := 20
var row := 0
var skills: Dictionary = {}
var status: Dictionary = {}


func _init(p_name := "Testheld", p_class := "warrior", p_row := 0) -> void:
	display_name = p_name
	class_id = p_class
	row = p_row


func is_alive() -> bool:
	return hp > 0


func take_damage(amount: int, _type: String) -> int:
	var dealt := mini(amount, hp)
	hp -= dealt
	return dealt
