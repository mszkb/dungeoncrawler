class_name SpellUtility
extends RefCounted
## Erkundungs-Wirkungen (Issue #43): Licht, Detektion, Teleport/Rückkehr, Schweben.
##
## Arbeitet auf dem Autoload `Game` (Karte, Position, Licht, Kanten) und auf einem
## Zustands-Dictionary des Spells-Autoloads:
##   state["effects"] = {"light": {"steps", "tiles"}, "levitate": {"steps"}}
##   state["mark"]    = {"map", "x", "y", "facing"}   (Teleport-Anker)
## Jede Funktion gibt ein Ergebnis-Dictionary mit "ok" und "text" zurück.


## Licht: hebt Game.light_bonus für `steps` Schritte an (Sicht bleibt max. 5 Tiles).
static func light(e: Dictionary, state: Dictionary) -> Dictionary:
	var tiles := float(e.get("tiles", 1.5))
	var steps := int(e.get("steps", 100))
	var effects: Dictionary = state["effects"]
	var cur: Dictionary = effects.get("light", {})
	tiles = maxf(tiles, float(cur.get("tiles", 0.0)))
	steps = maxi(steps, int(cur.get("steps", 0)))
	effects["light"] = {"tiles": tiles, "steps": steps}
	Game.set_light_bonus(tiles, "spell")
	return {"ok": true, "text": "Ein magisches Licht erhellt die Umgebung.", "light": tiles}


## Schweben: Party schwebt `steps` Schritte (Levels fragt Spells.is_levitating()).
static func levitate(e: Dictionary, state: Dictionary) -> Dictionary:
	var effects: Dictionary = state["effects"]
	var steps := maxi(int(e.get("steps", 50)), int(effects.get("levitate", {}).get("steps", 0)))
	effects["levitate"] = {"steps": steps}
	return {"ok": true, "text": "Die Gruppe schwebt über dem Boden.", "levitate": steps}


## Ein Schritt ist vergangen: Laufzeiten herunterzählen. Gibt abgelaufene Effekte zurück.
static func step(state: Dictionary) -> Array[String]:
	var expired: Array[String] = []
	var effects: Dictionary = state["effects"]
	for key in effects.keys():
		var eff: Dictionary = effects[key]
		eff["steps"] = int(eff.get("steps", 0)) - 1
		if int(eff["steps"]) <= 0:
			effects.erase(key)
			expired.append(key)
			if key == "light":
				Game.set_light_bonus(0.0, "spell")
	return expired


## Detektion im Umkreis `radius` (Chebyshev) um die Party:
## - `secrets` (Standard true): Geheimtüren (Edge.SECRET) werden zu Türen.
## - `traps` (Standard true): versteckte Fallen (type "trap" oder props.hidden)
##   bekommen props.hidden = false, props.detected = true -> Events.entity_changed.
static func detect(e: Dictionary) -> Dictionary:
	var m: DungeonMap = Game.map
	if m == null:
		return {"ok": false, "text": "Hier gibt es nichts aufzuspüren."}
	var radius := int(e.get("radius", 3))
	var center: Vector2i = Game.mover.pos
	var secrets := 0
	var traps: Array[String] = []
	for y in range(center.y - radius, center.y + radius + 1):
		for x in range(center.x - radius, center.x + radius + 1):
			var p := Vector2i(x, y)
			if not m.in_bounds(p):
				continue
			if e.get("secrets", true):
				for d in [Dir.N, Dir.E, Dir.S, Dir.W]:
					if m.get_edge(p, d) == DungeonMap.Edge.SECRET:
						Game.set_edge(p, d, DungeonMap.Edge.DOOR)
						secrets += 1
			if e.get("traps", true):
				for ent in m.get_entities_at(p):
					if _reveal_trap(ent):
						traps.append(str(ent.get("id", "")))
	for tid in traps:
		Events.entity_changed.emit(tid)
	var parts: Array[String] = []
	if secrets > 0:
		parts.append("%d Geheimtür%s" % [secrets, "" if secrets == 1 else "en"])
	if not traps.is_empty():
		parts.append("%d Falle%s" % [traps.size(), "" if traps.size() == 1 else "n"])
	var text := "Nichts Verborgenes in der Nähe."
	if not parts.is_empty():
		text = "Aufgespürt: %s." % ", ".join(parts)
	return {"ok": true, "text": text, "secrets": secrets, "traps": traps}


static func _reveal_trap(ent: Dictionary) -> bool:
	var props: Dictionary = ent.get("props", {})
	var is_trap := str(ent.get("type", "")) == "trap"
	var hidden := bool(props.get("hidden", false))
	if not hidden or props.get("detected", false):
		return false
	if not is_trap and not props.has("hidden"):
		return false
	props["hidden"] = false
	props["detected"] = true
	ent["props"] = props
	return true


## Teleport. `mode`:
##   "entrance" – Startpunkt der aktuellen Karte (Rückkehr zum Eingang)
##   "home"     – Startpunkt der Heimatkarte (ProjectSettings game/home_map, sonst start_map)
##   "mark"     – aktuelle Position als Anker merken
##   "recall"   – zum gemerkten Anker springen
## Kartenwechsel über Events.map_change_requested (Game lädt verzögert).
static func teleport(e: Dictionary, state: Dictionary) -> Dictionary:
	var mode := str(e.get("mode", "entrance"))
	var m: DungeonMap = Game.map
	match mode:
		"mark":
			if m == null:
				return {"ok": false, "text": "Hier lässt sich kein Anker setzen."}
			state["mark"] = {
				"map": m.id,
				"x": Game.mover.pos.x,
				"y": Game.mover.pos.y,
				"facing": Game.mover.facing
			}
			return {"ok": true, "text": "Dieser Ort ist nun magisch markiert."}
		"recall":
			var mk: Dictionary = state.get("mark", {})
			if mk.is_empty():
				return {"ok": false, "text": "Es wurde noch kein Ort markiert."}
			return _jump(str(mk["map"]), Vector2i(int(mk["x"]), int(mk["y"])), int(mk["facing"]))
		"home":
			var start: Variant = ProjectSettings.get_setting("game/start_map", "")
			var home := str(ProjectSettings.get_setting("game/home_map", start))
			if home.is_empty():
				return {"ok": false, "text": "Kein Heimatort bekannt."}
			return _jump(home, Vector2i(-1, -1), -1)
		_:
			if m == null:
				return {"ok": false, "text": "Der Zauber findet keinen Eingang."}
			return _jump(m.id, m.start_pos, m.start_facing)


static func _jump(map_id: String, pos: Vector2i, facing: int) -> Dictionary:
	Events.map_change_requested.emit(map_id, pos, facing)
	return {
		"ok": true,
		"text": "Die Gruppe steht an einem anderen Ort.",
		"teleport": {"map": map_id, "pos": pos, "facing": facing}
	}
