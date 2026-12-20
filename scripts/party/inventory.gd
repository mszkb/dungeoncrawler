class_name Inventory
extends RefCounted
## Gemeinsames Party-Inventar: Item-ID → Anzahl (Vertrag: docs/interfaces.md).
## Ausgerüstete Gegenstände liegen NICHT hier, sondern in `Character.equipment`.

## Anzahl eines Items hat sich geändert (new_count 0 = entfernt).
signal changed(item_id: String, new_count: int)

var items: Dictionary = {}


func add_item(id: String, n: int = 1) -> void:
	if n <= 0 or id == "":
		return
	id = ItemDB.canonical(id)
	if not ItemDB.has_item(id):
		push_warning("Inventory: unbekanntes Item %s" % id)
	items[id] = int(items.get(id, 0)) + n
	changed.emit(id, items[id])


## Entfernt n Stück; false (und keine Änderung), wenn nicht genug vorhanden.
func remove_item(id: String, n: int = 1) -> bool:
	if n <= 0:
		return true
	id = ItemDB.canonical(id)
	var have := count(id)
	if have < n:
		return false
	if have == n:
		items.erase(id)
	else:
		items[id] = have - n
	changed.emit(id, count(id))
	return true


func count(id: String) -> int:
	return int(items.get(ItemDB.canonical(id), 0))


func has(id: String, n: int = 1) -> bool:
	return count(id) >= n


## Item-IDs (sortiert), optional gefiltert nach Typ ("weapon", "consumable" …).
func list_ids(type: String = "") -> Array:
	var ids := items.keys()
	if type != "":
		ids = ids.filter(func(k: String) -> bool: return ItemDB.get_item(k).get("type") == type)
	ids.sort()
	return ids


func is_empty() -> bool:
	return items.is_empty()


func clear() -> void:
	var ids := items.keys()
	items.clear()
	for id: String in ids:
		changed.emit(id, 0)


func total_weight() -> float:
	var w := 0.0
	for id: String in items:
		w += float(ItemDB.get_item(id).get("weight", 0)) * int(items[id])
	return w


func total_value() -> int:
	var v := 0
	for id: String in items:
		v += int(ItemDB.get_item(id).get("value", 0)) * int(items[id])
	return v


func to_dict() -> Dictionary:
	return items.duplicate()


func from_dict(d: Dictionary) -> void:
	items.clear()
	for id: String in d:
		var n := int(d[id])
		if n > 0:
			items[id] = n
