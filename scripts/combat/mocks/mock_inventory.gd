class_name CombatMockInventory
extends RefCounted
## Mock für `Party.inventory` (Item-Vertrag): add_item, remove_item, count.
## Genutzt, solange der Bereich Klassen & Party kein Inventar liefert.

var items: Dictionary = {}


static func starter() -> CombatMockInventory:
	var inv := CombatMockInventory.new()
	inv.items = {"potion": 3, "antidote": 1}
	return inv


func add_item(item_id: String, n: int = 1) -> void:
	items[item_id] = int(items.get(item_id, 0)) + n


func remove_item(item_id: String, n: int = 1) -> bool:
	if count(item_id) < n:
		return false
	items[item_id] = count(item_id) - n
	if items[item_id] <= 0:
		items.erase(item_id)
	return true


func count(item_id: String) -> int:
	return int(items.get(item_id, 0))
