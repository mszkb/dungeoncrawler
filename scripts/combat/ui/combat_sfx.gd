class_name CombatSfx
extends RefCounted
## Wählt den Kampf-SFX (IDs aus docs/assets.md) für ein Ereignis der Engine.
## "" = kein Sound (z. B. Zauber über Spells.cast, die selbst klingen).


static func for_event(engine: CombatEngine, ev: Dictionary) -> String:
	if ev.get("logged", false):
		return ""
	if ev.get("item", "") != "":
		return "potion"
	var id := ""
	for hit: Dictionary in ev.get("hits", []):
		var t := engine.get_unit(str(hit["target"])) if engine else null
		var party_target := t != null and t.is_party()
		match str(hit["kind"]):
			"damage":
				if hit.get("dead", false) or hit.get("down", false):
					id = "party_die" if party_target else "monster_die"
				elif id.is_empty():
					id = "hit_crit" if hit.get("crit", false) else "hit"
					if str(ev.get("type", "")) == "tick":
						id = "party_hurt" if party_target else "monster_hurt"
			"miss":
				if id.is_empty():
					id = "miss"
			"block":
				if id.is_empty():
					id = "block"
			"heal":
				if id.is_empty():
					id = "spell_heal"
	return id
