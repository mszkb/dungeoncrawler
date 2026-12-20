class_name PartyAccess
extends RefCounted
## Zugriff des Levels-Bereichs auf Party, Inventar und Gold – tolerant gegenüber
## dem parallel entstehenden Party-Autoload (Vertrag: docs/interfaces.md).
## Alles wird per `has_method`/`in` geprüft. Fehlt `Party.inventory`, landen
## Gegenstände/Gold in einem eigenen Fallback-Vorrat (wird von DungeonObjects
## gespeichert), damit Schlüssel und Türen schon jetzt spielbar sind.

## Skill-IDs: der erste Eintrag ist die Party-ID (`Party.skill_check`, interfaces.md
## "Klassen & Party – Erweiterungen v1"), die übrigen gelten für Mocks/ältere Daten.
const SKILL_DISARM := ["disarm_traps", "disarm", "traps"]
const SKILL_LOCKPICK := ["pick_locks", "lockpick", "lockpicking"]
const SKILL_PERCEPTION := ["find_secret", "perception", "search"]
## Fallback-Probe ohne Party.skill_check: Basis + Skill * Faktor - Schwierigkeit * Faktor
const FALLBACK_BASE := 0.35
const FALLBACK_FACTOR := 0.08
## Schwierigkeit in Karten (1..5) -> Abzug in Prozent für Party.skill_check.
const DIFFICULTY_PERCENT := 10

## Fallback-Inventar (ID -> Anzahl) und -Gold, solange Party.inventory fehlt.
var fallback_items: Dictionary = {}
var fallback_gold: int = 0
## Für Tests: statt des Autoloads ein beliebiges Objekt mit gleicher Schnittstelle.
var party_override: Object = null


func _party() -> Object:
	if party_override != null:
		return party_override
	var loop := Engine.get_main_loop() as SceneTree
	if loop == null or loop.root == null:
		return null
	return loop.root.get_node_or_null("Party")


func _inventory() -> Object:
	var p := _party()
	if p == null or not "inventory" in p:
		return null
	var inv: Variant = p.get("inventory")
	if inv is Object and (inv as Object).has_method("count"):
		return inv
	return null


func count(item_id: String) -> int:
	var inv := _inventory()
	if inv != null:
		return int(inv.call("count", item_id))
	return int(fallback_items.get(item_id, 0))


func has_item(item_id: String) -> bool:
	return count(item_id) > 0


## Gegenstand/Gold gutschreiben. true = die Party hat selbst geloggt (Party.pick_up).
func add_item(item_id: String, amount: int = 1) -> bool:
	var p := _party()
	if p != null and p.has_method("pick_up"):
		p.call("pick_up", item_id, amount)
		return true
	if item_id == "gold":
		add_gold(amount)
		return false
	var inv := _inventory()
	if inv != null and inv.has_method("add_item"):
		inv.call("add_item", item_id, amount)
	else:
		fallback_items[item_id] = int(fallback_items.get(item_id, 0)) + amount
	Events.item_picked_up.emit(item_id, amount)
	return false


func remove_item(item_id: String, amount: int = 1) -> bool:
	var inv := _inventory()
	if inv != null and inv.has_method("remove_item"):
		return bool(inv.call("remove_item", item_id, amount))
	var n := int(fallback_items.get(item_id, 0))
	if n < amount:
		return false
	if n == amount:
		fallback_items.erase(item_id)
	else:
		fallback_items[item_id] = n - amount
	return true


func add_gold(amount: int) -> void:
	var p := _party()
	if p != null and "gold" in p:
		p.set("gold", int(p.get("gold")) + amount)
	else:
		fallback_gold += amount
	Events.item_picked_up.emit("gold", amount)


## Lebende Charaktere (Array von Objekten mit Character-Schnittstelle).
func alive_members() -> Array:
	var p := _party()
	var out: Array = []
	if p == null or not "members" in p:
		return out
	for c: Variant in p.get("members"):
		if not c is Object:
			continue
		if (c as Object).has_method("is_alive") and not c.call("is_alive"):
			continue
		out.append(c)
	return out


static func member_name(c: Object) -> String:
	if "display_name" in c:
		return str(c.get("display_name"))
	return "Jemand"


## Schaden an die Party. mode: "all" (alle), "front" (vordere Reihe), "one" (zufällig).
## Gibt die Log-Zeilen zurück (für Tests); loggt selbst.
func damage(amount: int, dmg_type: String, mode: String = "all") -> PackedStringArray:
	var lines := PackedStringArray()
	var victims := alive_members()
	if mode == "front":
		var front: Array = victims.filter(func(c: Object) -> bool: return int(c.get("row")) == 0)
		if not front.is_empty():
			victims = front
	elif mode == "one" and not victims.is_empty():
		victims = [victims[Game.rng.randi_range(0, victims.size() - 1)]]
	if victims.is_empty():
		lines.append("Die Gruppe erleidet %d Schaden." % amount)
	for c: Object in victims:
		var dealt := amount
		if c.has_method("take_damage"):
			dealt = int(c.call("take_damage", amount, dmg_type))
			Events.character_changed.emit(c)
		lines.append("%s erleidet %d Schaden." % [member_name(c), dealt])
	for l in lines:
		Events.log_message(l, "combat")
	return lines


## Bester Skillwert in der Party für eine Skill-Gruppe (z. B. SKILL_DISARM) und
## wer ihn hat. Schurken (class_id "rogue") ohne Skill-Eintrag zählen mit 1.
## Rückgabe: [wert, charakter-oder-null]
func best_skill(skill_ids: Array) -> Array:
	var best := 0
	var who: Object = null
	for c: Object in alive_members():
		var v := 0
		var skills: Variant = c.get("skills") if "skills" in c else {}
		if skills is Dictionary:
			for sid in skill_ids:
				if (skills as Dictionary).has(sid):
					v = maxi(v, int(skills[sid]))
		if v == 0 and "class_id" in c and str(c.get("class_id")) == "rogue":
			v = 1
		if v > best:
			best = v
			who = c
	return [best, who]


## Fertigkeitsprobe der Party. difficulty = Karten-Schwierigkeit (1..5).
## Nutzt `Party.skill_check` (Prozent), sonst eigene Formel mit best_skill().
## Rückgabe: [erfolg: bool, charakter-oder-null]; charakter null = niemand kann es.
func check(skill_ids: Array, difficulty: int) -> Array:
	var p := _party()
	if p != null and p.has_method("skill_check"):
		var r: Dictionary = p.call(
			"skill_check", str(skill_ids[0]), difficulty * DIFFICULTY_PERCENT, Game.rng
		)
		return [bool(r.get("success", false)), r.get("character", null)]
	var best := best_skill(skill_ids)
	if int(best[0]) <= 0:
		return [false, null]
	var chance := clampf(
		FALLBACK_BASE + int(best[0]) * FALLBACK_FACTOR - difficulty * FALLBACK_FACTOR, 0.05, 0.95
	)
	return [Game.rng.randf() < chance, best[1]]


func save_data() -> Dictionary:
	return {"items": fallback_items.duplicate(), "gold": fallback_gold}


func load_data(d: Dictionary) -> void:
	fallback_items = {}
	var raw: Dictionary = d.get("items", {})
	for k in raw:
		fallback_items[str(k)] = int(raw[k])
	fallback_gold = int(d.get("gold", 0))
