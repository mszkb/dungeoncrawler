extends RefCounted
## Mock-Charakter mit den Feldern, die Dialog/Quests nutzen.

var class_id := "warrior"
var hp := 5
var hp_max := 20
var mp := 0
var mp_max := 10
var xp := 0


func is_alive() -> bool:
	return hp > 0


func heal(amount: int) -> int:
	var before := hp
	hp = mini(hp_max, hp + amount)
	return hp - before
