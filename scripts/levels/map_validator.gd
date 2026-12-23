class_name MapValidator
extends RefCounted
## Inhaltliche Prüfung von Karten (Bereich Levels, #4/#50). Ergänzt
## MapLoader.validate() (Format) um Spiel-Logik:
## - Treppen/Teleporter: Zielkarte existiert, Zielfeld begehbar
## - Schalter/Platten/Sequenzen: Ziele existieren
## - Kanten-Entities liegen auf passenden Kanten (Tür auf Tür, Gitter auf Gitter ...)
## - NPCs/Spawns/Zonen haben ihre IDs (Dialog, Gruppe, Tabelle)
## - Fortschritts-Simulation: Start -> alle Ausgänge erreichbar, wenn man Schlüssel
##   einsammelt, Hebel zieht und Geheimtüren findet. Nicht erreichbare Truhen,
##   Hebel und Gegenstände werden als Warnung gemeldet.
##
## Nutzung: `var r := MapValidator.check(map)` -> {"errors", "warnings", "assets",
## "reachable", "items"}; `assets` = fehlende Bild-/Audio-Pfade (nur Hinweis, da
## Grafik & Audio parallel entsteht).

const TRAP_KINDS := ["pit", "arrow", "spikes", "gas", "fire", "alarm"]
const WALL_OBJECT_TYPES := ["switch", "lever"]
const EXIT_TYPES := ["stairs", "teleporter"]


static func check(m: DungeonMap, map_dir := MapLoader.MAP_DIR) -> Dictionary:
	var errors := PackedStringArray()
	var warnings := PackedStringArray()
	var assets := PackedStringArray()
	var ids := {}
	for e in m.entities:
		ids[str(e.get("id", ""))] = e

	for e in m.entities:
		var eid := str(e.get("id", ""))
		var t := str(e.get("type", ""))
		var p: Dictionary = e.get("props", {})
		var cell := Vector2i(int(e.get("x", -1)), int(e.get("y", -1)))
		for key in ["sprite", "wall_sprite", "sprite_on", "sprite_open"]:
			if p.has(key) and not ResourceLoader.exists(str(p[key])):
				assets.append("%s.%s: %s" % [eid, key, p[key]])
		match t:
			"stairs", "teleporter":
				_check_transport(m, e, map_dir, errors)
			"switch", "lever", "plate":
				_check_targets(m, e, ids, errors)
				if t in WALL_OBJECT_TYPES and not e.has("facing"):
					warnings.append(
						"'%s': Wand-Schalter ohne facing (wird vom Feld davor bedient)" % eid
					)
				if p.has("sequence"):
					var seq: Dictionary = ids.get(str(p["sequence"]), {})
					if seq.get("type", "") != "sequence":
						errors.append("'%s': sequence '%s' existiert nicht" % [eid, p["sequence"]])
			"sequence":
				_check_targets(m, e, ids, errors)
				var inputs: Array = p.get("order", [])
				if inputs.is_empty():
					errors.append("'%s': sequence ohne order" % eid)
				for s in inputs:
					var se: Dictionary = ids.get(str(s), {})
					if not str(se.get("type", "")) in ["switch", "lever", "plate"]:
						errors.append("'%s': order-Eintrag '%s' ist kein Schalter" % [eid, s])
			"door", "gate", "secret", "illusion":
				_check_edge_entity(m, e, errors)
			"chest":
				if not m.is_walkable(cell):
					errors.append("'%s': Truhe auf Fels" % eid)
				for l in p.get("loot", []):
					if LevelRules.parse_loot(l)[0].is_empty():
						errors.append("'%s': leerer Loot-Eintrag" % eid)
			"item":
				if str(p.get("item", "")).is_empty():
					errors.append("'%s': item ohne props.item" % eid)
			"trap":
				if not str(p.get("kind", "spikes")) in TRAP_KINDS:
					errors.append("'%s': unbekannte Fallenart '%s'" % [eid, p.get("kind")])
				if p.has("target_map"):
					_check_transport(m, e, map_dir, errors)
			"npc":
				if str(p.get("dialog", "")).is_empty():
					errors.append("'%s': npc ohne props.dialog" % eid)
			"monster_spawn":
				if str(p.get("group", "")).is_empty():
					errors.append("'%s': monster_spawn ohne props.group" % eid)
			"encounter_zone":
				if str(p.get("table", p.get("group", ""))).is_empty():
					errors.append("'%s': encounter_zone ohne props.table" % eid)
			"sign":
				if str(p.get("text", "")).is_empty():
					warnings.append("'%s': Schild ohne Text" % eid)
		if t != "safe_zone" and t != "encounter_zone" and m.in_bounds(cell):
			if not m.is_walkable(cell) and not t in LevelRules.EDGE_TYPES:
				if not (t in WALL_OBJECT_TYPES or t == "sign" or t == "deco"):
					errors.append("'%s' (%s) liegt auf Fels %s" % [eid, t, cell])

	for key in ["music", "ambient"]:
		# "" = bewusst still
		var path := str(m.meta.get(key, ""))
		if not path.is_empty() and not ResourceLoader.exists(path):
			assets.append("meta.%s: %s" % [key, path])

	var sim := simulate(m)
	var reach: Dictionary = sim["reachable"]
	var water_reach := {}  # erst bei Bedarf: Erreichbarkeit mit Boot/Schwimmen (#81)
	for e in m.entities:
		var t := str(e.get("type", ""))
		var eid := str(e.get("id", ""))
		var cell := Vector2i(int(e.get("x", -1)), int(e.get("y", -1)))
		if t in EXIT_TYPES:
			var tm := str(e.get("props", {}).get("target_map", m.id))
			if tm != m.id and not reach.has(cell):
				errors.append("Ausgang '%s' %s ist vom Start aus nicht erreichbar" % [eid, cell])
		elif t in ["chest", "lever", "switch", "item", "plate", "npc", "sign"]:
			if _usable(m, e, reach):
				continue
			# Absichtlich hinter Wasser (Prop "requires_traverse": "water"): nur prüfen,
			# dass es mit Boot/Schwimmen erreichbar ist
			if str(e.get("props", {}).get("requires_traverse", "")) == "water":
				if water_reach.is_empty():
					water_reach = _flood(m, sim["items"], sim["opened"], sim["activated"], true)
				if _usable(m, e, water_reach):
					continue
			warnings.append("'%s' (%s) %s ist nicht erreichbar" % [eid, t, cell])
	return {
		"errors": errors,
		"warnings": warnings,
		"assets": assets,
		"reachable": reach,
		"items": sim["items"],
	}


static func _check_transport(
	m: DungeonMap, e: Dictionary, map_dir: String, errors: PackedStringArray
) -> void:
	var eid := str(e.get("id", ""))
	var p: Dictionary = e.get("props", {})
	if e.get("type") == "stairs" and not p.has("target_map"):
		errors.append("'%s': Treppe ohne target_map" % eid)
		return
	var tm := str(p.get("target_map", m.id))
	var target := Vector2i(int(p.get("target_x", -1)), int(p.get("target_y", -1)))
	var tmap := m
	if tm != m.id:
		var path := map_dir + tm + ".json"
		if not FileAccess.file_exists(path):
			errors.append("'%s': Zielkarte '%s' existiert nicht" % [eid, tm])
			return
		var saved := MapLoader.last_errors
		tmap = MapLoader.load_map(path)
		MapLoader.last_errors = saved
		if tmap == null:
			errors.append("'%s': Zielkarte '%s' nicht ladbar" % [eid, tm])
			return
	if not tmap.in_bounds(target) or not tmap.is_walkable(target):
		errors.append("'%s': Ziel %s auf '%s' nicht begehbar" % [eid, target, tm])
	elif tmap.has_blocking_entity(target):
		errors.append("'%s': Ziel %s auf '%s' ist blockiert" % [eid, target, tm])


static func _check_targets(
	m: DungeonMap, e: Dictionary, ids: Dictionary, errors: PackedStringArray
) -> void:
	var eid := str(e.get("id", ""))
	var targets := LevelRules.targets_of(e)
	if targets.is_empty() and not e.get("props", {}).has("sequence"):
		errors.append("'%s': keine targets" % eid)
	for t in targets:
		var pt := LevelRules.parse_target(t)
		match pt["kind"]:
			"entity":
				if not ids.has(pt["id"]):
					errors.append("'%s': Ziel '%s' existiert nicht" % [eid, pt["id"]])
			"edge":
				if not m.in_bounds(pt["cell"]):
					errors.append("'%s': Ziel-Kante %s außerhalb" % [eid, t])
			"invalid":
				errors.append("'%s': ungültiges Ziel '%s'" % [eid, t])


static func _check_edge_entity(m: DungeonMap, e: Dictionary, errors: PackedStringArray) -> void:
	var eid := str(e.get("id", ""))
	var ed := LevelRules.entity_edge(e)
	if ed.is_empty():
		errors.append("'%s': Kanten-Entity ohne facing/edge" % eid)
		return
	var edge := m.get_edge(ed[0], ed[1])
	var expected: Array = []
	match str(e.get("type")):
		"door":
			expected = [DungeonMap.Edge.DOOR, DungeonMap.Edge.DOOR_OPEN]
		"gate":
			expected = [DungeonMap.Edge.GRATE, DungeonMap.Edge.OPEN]
		"secret", "illusion":
			expected = [DungeonMap.Edge.SECRET]
	if not edge in expected:
		errors.append(
			"'%s': Kante %s %s passt nicht (Wert %d)" % [eid, ed[0], Dir.name_of(ed[1]), edge]
		)


## Kann die Party die Entity benutzen (draufstehen bzw. davor stehen)?
static func _usable(m: DungeonMap, e: Dictionary, reach: Dictionary) -> bool:
	var cell := Vector2i(int(e.get("x", -1)), int(e.get("y", -1)))
	if reach.has(cell):
		return true
	for d in 4:
		var n := cell + Dir.vec(d)
		if reach.has(n) and not m.edge_blocks_sight(n, Dir.opposite(d)):
			return true
	return false


# --- Fortschritts-Simulation ------------------------------------------------------


static func _edge_key(cell: Vector2i, dir: int) -> String:
	# kanonisch: Nord-/Westkante der jeweiligen Zelle
	if dir == Dir.S:
		return "%d,%d,N" % [cell.x, cell.y + 1]
	if dir == Dir.E:
		return "%d,%d,W" % [cell.x + 1, cell.y]
	return "%d,%d,%s" % [cell.x, cell.y, Dir.name_of(dir)]


## Simuliert das Durchspielen einer Karte: wiederholt Erreichbarkeit berechnen,
## Schlüssel/Loot einsammeln, Schalter auslösen, bis sich nichts mehr ändert.
## `meta.assume_items` = Gegenstände, die die Party von früheren Karten mitbringt.
static func simulate(m: DungeonMap) -> Dictionary:
	var items := {}
	for it in m.meta.get("assume_items", []):
		items[str(it)] = true
	var opened := {}  # Kanten-Schlüssel -> true
	var activated := {}  # Entity-ID -> true (Teleporter, Sequenzen, Schalter)
	var reach := {}
	var changed := true
	var guard := 0
	while changed and guard < 100:
		guard += 1
		changed = false
		reach = _flood(m, items, opened, activated)
		for e in m.entities:
			var t := str(e.get("type", ""))
			var eid := str(e.get("id", ""))
			var p: Dictionary = e.get("props", {})
			if activated.has(eid):
				continue
			var usable := _usable(m, e, reach)
			match t:
				"item":
					if reach.has(Vector2i(int(e.get("x", -1)), int(e.get("y", -1)))):
						items[str(p.get("item", ""))] = true
						activated[eid] = true
						changed = true
				"chest":
					if usable and _has_keys(LevelRules.required_keys(p), items):
						for l in p.get("loot", []):
							items[LevelRules.parse_loot(l)[0]] = true
						activated[eid] = true
						changed = true
				"switch", "lever", "plate":
					if usable:
						activated[eid] = true
						if not p.has("sequence"):
							_activate(m, e, opened, activated)
						changed = true
				"sequence":
					var all_ok := true
					for s in p.get("order", []):
						if not activated.has(str(s)):
							all_ok = false
					if all_ok:
						activated[eid] = true
						_activate(m, e, opened, activated)
						changed = true
	return {"reachable": reach, "items": items, "activated": activated, "opened": opened}


static func _has_keys(keys: Array[String], items: Dictionary) -> bool:
	for k in keys:
		if not items.has(k):
			return false
	return true


static func _activate(
	m: DungeonMap, e: Dictionary, opened: Dictionary, activated: Dictionary
) -> void:
	for t in LevelRules.targets_of(e):
		var pt := LevelRules.parse_target(t)
		if pt["kind"] == "edge":
			opened[_edge_key(pt["cell"], pt["dir"])] = true
		elif pt["kind"] == "entity":
			var te := m.get_entity(pt["id"])
			if str(te.get("type", "")) in LevelRules.EDGE_TYPES:
				var ed := LevelRules.entity_edge(te)
				if not ed.is_empty():
					opened[_edge_key(ed[0], ed[1])] = true
			activated[str(pt["id"])] = true


## `traverse_water`: tiefes Wasser zählt als begehbar (Boot/Schwimmen, #81).
static func _flood(
	m: DungeonMap,
	items: Dictionary,
	opened: Dictionary,
	activated: Dictionary,
	traverse_water := false
) -> Dictionary:
	var reach := {m.start_pos: true}
	var frontier: Array[Vector2i] = [m.start_pos]
	while not frontier.is_empty():
		var cur: Vector2i = frontier.pop_back()
		var next_cells: Array[Vector2i] = []
		for d in 4:
			if _passable(m, cur, d, items, opened):
				next_cells.append(cur + Dir.vec(d))
		# Teleporter/Treppen innerhalb der Karte
		for e in m.get_entities_at(cur):
			var t := str(e.get("type", ""))
			var p: Dictionary = e.get("props", {})
			if t in EXIT_TYPES and str(p.get("target_map", m.id)) == m.id:
				if LevelRules.is_active(e) or activated.has(str(e.get("id", ""))):
					next_cells.append(
						Vector2i(int(p.get("target_x", -1)), int(p.get("target_y", -1)))
					)
		for n in next_cells:
			if reach.has(n) or not m.in_bounds(n):
				continue
			if not m.is_walkable(n) and not (traverse_water and m.is_deep_water(n)):
				continue
			if _blocked_by_entity(m, n):
				continue
			reach[n] = true
			frontier.append(n)
	return reach


static func _blocked_by_entity(m: DungeonMap, cell: Vector2i) -> bool:
	for e in m.get_entities_at(cell):
		var p: Dictionary = e.get("props", {})
		if p.get("blocks", false):
			# besiegbare Gegner und NPCs, die per Flag verschwinden (Boss, Gefangener)
			if str(e.get("type", "")) in LevelRules.DEFEATABLE_TYPES or p.has("hidden_flag"):
				continue
			# verschlossener Durchgang (Turmtor): öffnet sich mit Gegenständen anderer Karten
			if str(e.get("type", "")) == "stairs" and p.get("locked", false):
				continue
			return true
	return false


static func _passable(
	m: DungeonMap, cell: Vector2i, d: int, items: Dictionary, opened: Dictionary
) -> bool:
	var edge := m.get_edge(cell, d)
	if opened.has(_edge_key(cell, d)):
		return true
	match edge:
		DungeonMap.Edge.OPEN, DungeonMap.Edge.DOOR_OPEN:
			return true
		DungeonMap.Edge.DOOR:
			var door := LevelRules.edge_entity_at(m, cell, d, ["door"])
			if door.is_empty():
				return true
			var p: Dictionary = door.get("props", {})
			if p.get("mechanism", false):
				return false
			if p.get("locked", false):
				return _has_keys(LevelRules.required_keys(p), items)
			return true
		DungeonMap.Edge.SECRET:
			var sec := LevelRules.edge_entity_at(m, cell, d, ["secret", "illusion"])
			if sec.is_empty():
				return true
			return str(sec.get("props", {}).get("reveal", "search")) != "switch"
	return false
