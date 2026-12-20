class_name CombatLoot
extends RefCounted
## Belohnung nach einem Sieg (#37): XP, Gold, Loot mit Seltenheit, Materialien
## (Idle-Ressourcen). Würfeln ist rein; Anwenden auf Party/Inventar/Idle macht
## der Combat-Autoload (apply_rewards), damit Simulation optional bleibt.

const RARITIES := ["common", "uncommon", "rare", "epic"]


## Würfelt die Belohnung aller (besiegten) Gegner.
## Ergebnis: {"xp", "xp_share", "gold", "loot": [{"item", "count", "rarity"}], "materials": {}}
static func roll(enemies: Array, party: Array, rng: RandomNumberGenerator) -> Dictionary:
	var xp := 0
	var gold := 0
	var loot_map := {}
	var materials := {}
	for e: CombatUnit in enemies:
		xp += int(e.data.get("xp", 0))
		var g: Variant = e.data.get("gold", [0, 0])
		if g is Array and g.size() >= 2:
			gold += rng.randi_range(int(g[0]), int(g[1]))
		elif g is float or g is int:
			gold += int(g)
		for entry: Dictionary in e.data.get("loot", []):
			if rng.randf() >= float(entry.get("chance", 1.0)):
				continue
			var n := _roll_count(entry.get("count", 1), rng)
			if n <= 0:
				continue
			if entry.has("material"):
				var mid := str(entry["material"])
				materials[mid] = int(materials.get(mid, 0)) + n
			elif entry.has("item"):
				var iid := str(entry["item"])
				if not loot_map.has(iid):
					loot_map[iid] = {
						"item": iid,
						"id": iid,
						"count": 0,
						"rarity": str(entry.get("rarity", "common")),
					}
				loot_map[iid]["count"] += n
	var receivers := 0
	for p: CombatUnit in party:
		if p.is_alive():
			receivers += 1
	return {
		"xp": xp,
		"xp_share": xp / maxi(1, receivers),
		"gold": gold,
		"loot": loot_map.values(),
		"materials": materials,
	}


static func _roll_count(v: Variant, rng: RandomNumberGenerator) -> int:
	if v is Array and v.size() >= 2:
		return rng.randi_range(int(v[0]), int(v[1]))
	return int(v)


## XP gleichmäßig an lebende Charaktere: add_xp(n) falls vorhanden, sonst xp += n.
## Gibt die Liste der Empfänger zurück.
static func distribute_xp(characters: Array, total_xp: int) -> Array:
	var receivers: Array = []
	for c in characters:
		if c == null:
			continue
		var is_alive: bool = c.is_alive() if c.has_method("is_alive") else int(c.hp) > 0
		if is_alive and not c.status.has("dead"):
			receivers.append(c)
	if receivers.is_empty() or total_xp <= 0:
		return receivers
	var share := total_xp / receivers.size()
	for c in receivers:
		if c.has_method("add_xp"):
			c.add_xp(share)
		else:
			c.xp = int(c.xp) + share
	return receivers
