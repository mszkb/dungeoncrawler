class_name IdleCombatMock
extends RefCounted
## Ersatz für `Combat.simulate(encounter, party)` (#39, Bereich Kampf), solange
## dieser fehlt. Gleiches Ergebnisformat wie `Events.combat_ended`:
## {"result": "victory"|"defeat"|"fled", "xp": int, "loot": [], "entity_id": String}
## Deterministisch: Party-Stärke gegen `encounter.power` (Standard 10).


static func simulate(encounter: Dictionary, party: Object) -> Dictionary:
	var power := party_power(party)
	var enemy := float(encounter.get("power", 10.0))
	var won := power >= enemy
	return {
		"result": "victory" if won else "defeat",
		"xp": int(encounter.get("xp", 10)) if won else 0,
		"loot": encounter.get("loot", []) if won else [],
		"gold": int(encounter.get("gold", 5)) if won else 0,
		"entity_id": str(encounter.get("entity_id", "")),
	}


## Grobe Stärke: Summe (Level * 5 + HP) aller lebenden Mitglieder; ohne Party 40.
static func party_power(party: Object) -> float:
	var members := IdleCombatMock.members_of(party)
	if members.is_empty():
		return 40.0
	var total := 0.0
	for m: Object in members:
		if m.has_method("is_alive") and not m.call("is_alive"):
			continue
		total += float(m.get("level") if m.get("level") != null else 1) * 5.0
		total += float(m.get("hp") if m.get("hp") != null else 10)
	return total


## Party-Mitglieder (Vertrag Charakter: `Party.members`), [] wenn nicht verfügbar.
static func members_of(party: Object) -> Array:
	if party == null:
		return []
	var m: Variant = party.get("members")
	return m if m is Array else []


## HP-Anteil der Party (0..1); 1.0 wenn keine Daten.
static func party_hp_ratio(party: Object) -> float:
	var hp := 0.0
	var hp_max := 0.0
	for m: Object in members_of(party):
		var h: Variant = m.get("hp")
		var hm: Variant = m.get("hp_max")
		if h == null or hm == null:
			continue
		hp += float(h)
		hp_max += float(hm)
	return hp / hp_max if hp_max > 0.0 else 1.0
