class_name MapMigration
extends RefCounted
## Übernimmt neue Karteninhalte in alte Spielstände (Drei-Wege-Vergleich):
## - base: mitgelieferte Karte, auf der der Spielstand entstanden ist
## - saved: Zustand im Spielstand (Fortschritt)
## - shipped: heute mitgelieferte Karte
## Was sich zwischen base und shipped geändert hat, kommt aus shipped; alles andere bleibt,
## wie es im Spielstand ist (besiegte Gegner, leere Truhen, offene Türen und Geheimgänge).
## Neue Spielstände enthalten ihre base selbst. Für Stände bis v0.9.5 liegen die alten
## Fassungen in LEGACY_PATH; die ähnlichste wird genommen.

const LEGACY_PATH := "res://data/saves/legacy_maps.json"
const LAYERS: Array[String] = ["cells", "h_edges", "v_edges"]

static var _shipped_cache: Dictionary = {}  # map_id -> snapshot
static var _legacy: Dictionary = {}


## Vergleichbare Momentaufnahme einer Karte (JSON-fest, Zahlen einheitlich).
static func snapshot(m: DungeonMap) -> Dictionary:
	return _normalized(
		{
			"cells": Marshalls.raw_to_base64(m.cells),
			"h_edges": Marshalls.raw_to_base64(m.h_edges),
			"v_edges": Marshalls.raw_to_base64(m.v_edges),
			"entities": m.entities,
		}
	)


## Momentaufnahme der mitgelieferten Karte ({} wenn es keine Datei gibt).
static func shipped_snapshot(map_id: String) -> Dictionary:
	if not _shipped_cache.has(map_id):
		var m: DungeonMap = null
		if FileAccess.file_exists(MapLoader.MAP_DIR + map_id + ".json"):
			m = MapLoader.load_map(map_id)
		_shipped_cache[map_id] = snapshot(m) if m != null else {}
	return _shipped_cache[map_id]


## Passt `state` (ein Eintrag aus Game.save_data()["maps"]) an die heutige Karte an.
static func migrate(map_id: String, state: Dictionary) -> Dictionary:
	var shipped := shipped_snapshot(map_id)
	if shipped.is_empty():
		return state
	var base: Dictionary = state.get("base", {})
	if base.is_empty():
		base = legacy_base(map_id, state)
	if base.is_empty() or base == shipped:
		return state
	return merge(base, state, shipped)


static func merge(base: Dictionary, saved: Dictionary, shipped: Dictionary) -> Dictionary:
	var out := saved.duplicate(true)
	for layer in LAYERS:
		var b := Marshalls.base64_to_raw(base[layer])
		var s := Marshalls.base64_to_raw(str(saved.get(layer, "")))
		var n := Marshalls.base64_to_raw(shipped[layer])
		if b.size() != n.size() or s.size() != n.size():
			return _fresh(shipped)  # Karte hat eine andere Größe: neu beginnen
		for i in n.size():
			if n[i] != b[i]:
				s[i] = n[i]
		out[layer] = Marshalls.raw_to_base64(s)
	out["entities"] = _merge_entities(
		base["entities"], saved.get("entities", []), shipped["entities"]
	)
	return out


static func _merge_entities(base: Array, saved: Array, shipped: Array) -> Array:
	var old := _by_id(base)
	var new := _by_id(shipped)
	var out: Array = []
	for e: Dictionary in saved:
		var eid := str(e.get("id", ""))
		if old.has(eid) and not new.has(eid):
			continue  # aus der Karte entfernt oder versetzt
		if old.has(eid):
			e = _merge_dict(old[eid], e, new[eid])
		out.append(e)
	for e: Dictionary in shipped:
		if not old.has(str(e["id"])) and not _by_id(saved).has(str(e["id"])):
			out.append(e.duplicate(true))
	return out


## Übernimmt Felder, die sich in der Karte geändert haben (props einzeln). Hat der Spieler
## dasselbe Feld verändert (z. B. Beute einer geleerten Truhe), gilt sein Stand.
static func _merge_dict(base: Dictionary, saved: Dictionary, shipped: Dictionary) -> Dictionary:
	var out := saved.duplicate(true)
	for key: Variant in shipped:
		if base.has(key) and base[key] == shipped[key]:
			continue
		if key == "props" and base.get(key) is Dictionary and saved.get(key) is Dictionary:
			out[key] = _merge_dict(base[key], saved[key], shipped[key])
		elif key == "sprite" and saved.has("actor_sprite"):
			out["actor_sprite"] = shipped[key]  # EncounterDirector benennt es um
		elif saved.get(key) == base.get(key):
			out[key] = shipped[key]
	for key: Variant in base:
		if not shipped.has(key) and saved.get(key) == base[key]:
			out.erase(key)
	return out


## Ähnlichste alte Fassung für einen Stand ohne eigene base (bis v0.9.5).
static func legacy_base(map_id: String, state: Dictionary) -> Dictionary:
	if _legacy.is_empty() and FileAccess.file_exists(LEGACY_PATH):
		_legacy = JSON.parse_string(FileAccess.get_file_as_string(LEGACY_PATH))
	var best: Dictionary = {}
	var best_score := -1
	for candidate: Dictionary in _legacy.get(map_id, []):  # älteste zuerst
		var score := _distance(candidate, state)
		if score >= 0 and (best_score < 0 or score <= best_score):
			best = candidate
			best_score = score
	return best


## Unterschiede zwischen Fassung und Stand; -1 = passt nicht (andere Größe).
static func _distance(candidate: Dictionary, state: Dictionary) -> int:
	var score := 0
	for layer in LAYERS:
		var a := Marshalls.base64_to_raw(candidate[layer])
		var b := Marshalls.base64_to_raw(str(state.get(layer, "")))
		if a.size() != b.size():
			return -1
		for i in a.size():
			score += 1 if a[i] != b[i] else 0
	var known := _by_id(candidate["entities"])
	for e: Dictionary in state.get("entities", []):
		var eid := str(e.get("id", ""))
		if not known.has(eid):
			score += 3
		elif known[eid]["x"] != e.get("x") or known[eid]["y"] != e.get("y"):
			score += 1
	return score


static func _fresh(shipped: Dictionary) -> Dictionary:
	var out := shipped.duplicate(true)
	var explored := PackedByteArray()
	explored.resize(Marshalls.base64_to_raw(shipped["cells"]).size())
	out["explored"] = Marshalls.raw_to_base64(explored)
	return out


static func _by_id(entities: Array) -> Dictionary:
	var out := {}
	for e: Dictionary in entities:
		out[str(e.get("id", ""))] = e
	return out


static func _normalized(d: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(d))
