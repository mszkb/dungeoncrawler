extends RefCounted
## Mock-Inventar: add_item / remove_item / count.

var items: Dictionary = {}


func add_item(item_id: String, n: int = 1) -> void:
	items[item_id] = int(items.get(item_id, 0)) + n


func remove_item(item_id: String, n: int = 1) -> bool:
	if count(item_id) < n:
		return false
	items[item_id] = count(item_id) - n
	return true


func count(item_id: String) -> int:
	return int(items.get(item_id, 0))
