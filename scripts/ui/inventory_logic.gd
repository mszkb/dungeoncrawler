class_name UiInventoryLogic
extends RefCounted
## Inventar-/Ausrüstungslogik der UI (#18) auf Basis des Vertrags in docs/interfaces.md
## (Character.equipment: Slot -> Item-ID, Party.inventory.add_item/remove_item).
## Bietet der echte Charakter/die Party eigene Methoden (`equip`, `unequip`,
## `use_item`), werden diese bevorzugt.

const HAND_SLOTS := ["hand_r", "hand_l"]
const RING_SLOTS := ["ring_1", "ring_2"]


## Passt das Item in diesen Slot? (Waffen/Schilde in beide Hände, Ringe in beide Ringslots)
static func slot_accepts(slot: String, item: Dictionary) -> bool:
	var item_slot := str(item.get("slot", ""))
	if item_slot.is_empty():
		return false
	if item_slot == slot:
		return true
	if UiData.has_real_party():
		return false  # echte Items haben genau einen Slot
	if item_slot in ["hand", "hand_r", "hand_l"] and slot in HAND_SLOTS:
		return true
	if item_slot.begins_with("ring") and slot in RING_SLOTS:
		return true
	return false


## Erster passender Slot für ein Item (freie bevorzugt), "" wenn keiner.
static func default_slot(c: Object, item: Dictionary) -> String:
	var candidates := []
	for slot: String in UiData.slots():
		if slot_accepts(slot, item):
			candidates.append(slot)
	var eq: Dictionary = c.equipment
	for slot: String in candidates:
		if str(eq.get(slot, "")).is_empty():
			return slot
	return candidates[0] if not candidates.is_empty() else ""


## Grund, warum `c` das Item nicht ausrüsten kann ("" = geht).
static func equip_problem(c: Object, item: Dictionary, slot: String = "") -> String:
	if str(item.get("slot", "")).is_empty():
		return "Kann nicht ausgerüstet werden."
	if not slot.is_empty() and not slot_accepts(slot, item):
		return "Passt nicht in diesen Platz."
	if c.has_method("can_equip") and item.has("id"):
		if not c.can_equip(str(item.id)):
			return "%s kann das nicht tragen." % UiData.class_name_of(c)
		return ""
	var req: Dictionary = item.get("requires", {})
	var attrs: Dictionary = c.attributes
	for attr: String in req:
		if attr == "class":
			var classes: Array = req[attr] if req[attr] is Array else [req[attr]]
			if not classes.has(c.class_id):
				return "Nur für: %s" % ", ".join(classes)
		elif int(attrs.get(attr, 0)) < int(req[attr]):
			return "%s zu niedrig (%d nötig)." % [UiData.attribute_name(attr), int(req[attr])]
	return ""


static func equip(c: Object, item_id: String, slot: String = "") -> bool:
	var item := UiData.item_data(item_id)
	if slot.is_empty():
		slot = default_slot(c, item)
	if slot.is_empty() or not equip_problem(c, item, slot).is_empty():
		return false
	var inv := UiData.inventory()
	if inv == null or int(inv.count(item_id)) <= 0:
		return false
	var party := UiData.party()
	if party.has_method("equip"):
		var ok := bool(party.call("equip", c, item_id))
		Events.character_changed.emit(c)
		return ok
	if not inv.remove_item(item_id, 1):
		return false
	var old := str(c.equipment.get(slot, ""))
	if not old.is_empty():
		inv.add_item(old, 1)
	c.equipment[slot] = item_id
	Events.character_changed.emit(c)
	return true


static func unequip(c: Object, slot: String) -> bool:
	var item_id := str(c.equipment.get(slot, ""))
	if item_id.is_empty():
		return false
	var party := UiData.party()
	if party.has_method("unequip"):
		var ok := bool(party.call("unequip", c, slot))
		Events.character_changed.emit(c)
		return ok
	var inv := UiData.inventory()
	if inv == null:
		return false
	c.equipment.erase(slot)
	inv.add_item(item_id, 1)
	Events.character_changed.emit(c)
	return true


## Verschiebt ein ausgerüstetes Item in einen anderen (kompatiblen) Slot, tauscht ggf.
static func move_equipped(c: Object, from_slot: String, to_slot: String) -> bool:
	var a := str(c.equipment.get(from_slot, ""))
	if a.is_empty() or from_slot == to_slot or not slot_accepts(to_slot, UiData.item_data(a)):
		return false
	var b := str(c.equipment.get(to_slot, ""))
	if not b.is_empty() and not slot_accepts(from_slot, UiData.item_data(b)):
		return false
	c.equipment[to_slot] = a
	if b.is_empty():
		c.equipment.erase(from_slot)
	else:
		c.equipment[from_slot] = b
	Events.character_changed.emit(c)
	return true


static func can_use(item: Dictionary) -> bool:
	return item.get("use", {}) is Dictionary and not item.get("use", {}).is_empty()


## Benutzt ein Item auf `c` (Trank, Fackel ...). Gibt true bei Erfolg.
static func use_item(c: Object, item_id: String) -> bool:
	var item := UiData.item_data(item_id)
	var party := UiData.party()
	var inv := UiData.inventory()
	if not can_use(item) or inv == null or int(inv.count(item_id)) <= 0:
		return false
	if party.has_method("use_item"):
		var res: Variant = party.call("use_item", item_id, c)
		var ok: bool = res.get("ok", false) if res is Dictionary else res != false
		if not ok and res is Dictionary:
			Events.log_message(str(res.get("text", "")), "warning")
		Events.character_changed.emit(c)
		return ok
	var use: Dictionary = item.use
	var amount := int(use.get("amount", 0))
	var msg := ""
	match str(use.get("effect", "")):
		"heal":
			if not c.is_alive():
				return false
			msg = "%s heilt %d TP." % [c.display_name, c.heal(amount)]
		"mana":
			var before := int(c.mp)
			c.mp = mini(int(c.mp_max), int(c.mp) + amount)
			msg = "%s erhält %d MP." % [c.display_name, int(c.mp) - before]
		"light":
			Game.set_light_bonus(maxf(Game.light_bonus, float(amount)))
			msg = "Eine Fackel erhellt die Umgebung."
		_:
			msg = "%s benutzt %s." % [c.display_name, item.get("name", item_id)]
	inv.remove_item(item_id, 1)
	Events.log_message(msg, "info")
	Events.character_changed.emit(c)
	return true


static func drop_item(item_id: String, n: int = 1) -> bool:
	var inv := UiData.inventory()
	if inv == null:
		return false
	var item := UiData.item_data(item_id)
	if str(item.get("type", "")) == "key" or bool(item.get("quest", false)):
		Events.log_message("Das sollte man besser behalten.", "warning")
		return false
	if inv.remove_item(item_id, n):
		Events.log_message("%s abgelegt." % item.get("name", item_id), "info")
		return true
	return false


## Verkauft ein Item (halber Wert) – nur im Händler-Modus des Inventars.
static func sell_item(item_id: String) -> bool:
	var inv := UiData.inventory()
	var party := UiData.party()
	var item := UiData.item_data(item_id)
	var price := int(item.get("value", 0)) / 2
	if inv == null or price <= 0 or str(item.get("type", "")) == "key" or item.get("quest", false):
		return false
	if party.has_method("sell_item"):
		return party.call("sell_item", item_id) != false
	if not inv.remove_item(item_id, 1):
		return false
	if party.has_method("add_gold"):
		party.call("add_gold", price)
	else:
		party.gold = int(party.gold) + price
	Events.log_message("%s für %d Gold verkauft." % [item.get("name", item_id), price], "loot")
	Events.party_changed.emit()
	return true
