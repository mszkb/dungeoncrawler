class_name DialogPartyAccess
extends RefCounted
## Zugriff von Dialog/Quests auf die Party, nur über den Vertrag „Charakter“/„Item“
## (docs/interfaces.md) und per Duck-Typing, weil der Party-Bereich parallel entsteht.
## Fehlende Felder/Methoden führen nie zum Absturz: Abfragen liefern 0/false,
## Änderungen werden mit Warnung im Log übersprungen.


## Liefert `override` oder den Autoload "Party".
static func resolve(override: Object = null) -> Object:
	if override != null:
		return override
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	return tree.root.get_node_or_null("Party")


static func get_gold(party: Object) -> int:
	if party != null and "gold" in party:
		return int(party.get("gold"))
	return 0


static func add_gold(party: Object, amount: int) -> bool:
	if party == null or not "gold" in party:
		push_warning("DialogPartyAccess: Party hat kein 'gold'")
		return false
	party.set("gold", maxi(0, int(party.get("gold")) + amount))
	Events.party_changed.emit()
	return true


static func _inventory(party: Object) -> Object:
	if party == null:
		return null
	if "inventory" in party:
		var inv: Variant = party.get("inventory")
		if inv is Object and (inv as Object).has_method("count"):
			return inv
	if party.has_method("count") and party.has_method("add_item"):
		return party
	return null


static func count_item(party: Object, item_id: String) -> int:
	var inv := _inventory(party)
	if inv == null:
		return 0
	return int(inv.call("count", item_id))


static func add_item(party: Object, item_id: String, amount: int = 1) -> bool:
	var inv := _inventory(party)
	if inv == null:
		push_warning("DialogPartyAccess: kein Inventar – Item '%s' nicht vergeben" % item_id)
		return false
	inv.call("add_item", item_id, amount)
	Events.item_picked_up.emit(item_id, amount)
	return true


static func remove_item(party: Object, item_id: String, amount: int = 1) -> bool:
	var inv := _inventory(party)
	if inv == null:
		return false
	return bool(inv.call("remove_item", item_id, amount))


static func members(party: Object) -> Array:
	if party != null and "members" in party:
		var m: Variant = party.get("members")
		if m is Array:
			return m
	return []


static func has_class(party: Object, class_id: String) -> bool:
	for c: Object in members(party):
		if c != null and "class_id" in c and str(c.get("class_id")) == class_id:
			if not c.has_method("is_alive") or c.call("is_alive"):
				return true
	return false


## Heilt alle lebenden Mitglieder vollständig (Heiler/Tempel/Herberge).
static func heal_all(party: Object, restore_mp: bool = true) -> void:
	for c: Object in members(party):
		if c == null:
			continue
		if c.has_method("is_alive") and not c.call("is_alive"):
			continue
		if c.has_method("heal") and "hp_max" in c:
			c.call("heal", int(c.get("hp_max")))
		if restore_mp and "mp" in c and "mp_max" in c:
			c.set("mp", c.get("mp_max"))
		Events.character_changed.emit(c)


## Erfahrung vergeben: Party.add_xp(n), sonst gleichmäßig auf lebende Mitglieder.
static func give_xp(party: Object, amount: int) -> void:
	if party == null or amount <= 0:
		return
	if party.has_method("add_xp"):
		party.call("add_xp", amount)
		return
	var alive: Array = []
	for c: Object in members(party):
		if c != null and "xp" in c and (not c.has_method("is_alive") or c.call("is_alive")):
			alive.append(c)
	if alive.is_empty():
		return
	var share := maxi(1, amount / alive.size())
	for c: Object in alive:
		c.set("xp", int(c.get("xp")) + share)
		Events.character_changed.emit(c)
