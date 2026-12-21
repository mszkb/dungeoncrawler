class_name CombatSfx
extends RefCounted
## Wählt den Kampf-SFX (IDs aus docs/assets.md) für ein Ereignis der Engine.
## "" = kein Sound (z. B. Zauber über Spells.cast, die selbst klingen).
## Monster mit eigenem Laut (assets/sfx/monster/<id>.ogg) klingen bei Tod/Schaden
## über Zeit damit, sonst generisch monster_die/monster_hurt.

const MONSTER_SFX := "res://assets/sfx/monster/%s.ogg"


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
					id = "party_die" if party_target else monster_sfx(t, "monster_die")
				elif id.is_empty():
					id = "hit_crit" if hit.get("crit", false) else "hit"
					if str(ev.get("type", "")) == "tick":
						id = "party_hurt" if party_target else monster_sfx(t, "monster_hurt")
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


## SFX-ID des eigenen Monsterlauts ("monster/<id>") oder `fallback`, wenn es keinen gibt.
static func monster_sfx(unit: CombatUnit, fallback: String) -> String:
	if unit == null:
		return fallback
	var mid := str(unit.data.get("id", ""))
	if mid.is_empty() or not ResourceLoader.exists(MONSTER_SFX % mid):
		return fallback
	return "monster/" + mid
