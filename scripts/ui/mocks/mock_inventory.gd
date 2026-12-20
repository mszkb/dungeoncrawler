class_name UiMockInventory
extends RefCounted
## Mock des Party-Inventars (docs/interfaces.md: add_item/remove_item/count),
## plus `get_items()` für die Inventar-Ansicht.

var items: Dictionary = {}  # Item-ID -> Anzahl (Einfügereihenfolge = Anzeige)


func add_item(item_id: String, n: int = 1) -> void:
	items[item_id] = int(items.get(item_id, 0)) + n
	Events.party_changed.emit()


func remove_item(item_id: String, n: int = 1) -> bool:
	var have := int(items.get(item_id, 0))
	if have < n:
		return false
	if have == n:
		items.erase(item_id)
	else:
		items[item_id] = have - n
	Events.party_changed.emit()
	return true


func count(item_id: String) -> int:
	return int(items.get(item_id, 0))


func get_items() -> Array:
	var out := []
	for item_id in items:
		out.append({"id": item_id, "count": items[item_id]})
	return out
