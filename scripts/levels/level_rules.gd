class_name LevelRules
extends RefCounted
## Gemeinsame Regeln/Helfer für Dungeon-Objekte (Laufzeit: DungeonObjects,
## Prüfung: MapValidator). Reine Funktionen auf DungeonMap + Entity-Dictionaries.
##
## Kanten-Entities (`door`, `gate`, `secret`, `illusion`) liegen auf der Kante
## (x, y, facing) bzw. `props.edge = [x, y, "E"]`.
## Ziele (`props.targets` von Schaltern/Platten/Sequenzen) sind Strings:
##   "<entity_id>"            Entity der Karte (Tür, Gitter, Falle, Teleporter ...)
##   "edge:<x>,<y>,<Richtung>" beliebige Kante (z. B. "edge:4,7,E")
##   "flag:<name>"            Game-Flag setzen/umschalten

const SAFE_HINT := "Hier könnt ihr sicher rasten."
const EDGE_TYPES := ["door", "gate", "secret", "illusion"]
## Typen, die Schalter-Ziele aktivieren können.
const ACTIVATOR_TYPES := ["switch", "lever", "plate", "sequence"]
## Typen, deren Feld die Party betreten kann, obwohl props.blocks gesetzt ist
## (Gegner werden besiegt). Für die Erreichbarkeitsprüfung.
const DEFEATABLE_TYPES := ["monster_spawn"]


## Kante einer Kanten-Entity: [Vector2i zelle, int richtung] oder [] wenn ungültig.
static func entity_edge(e: Dictionary) -> Array:
	var p: Dictionary = e.get("props", {})
	if p.has("edge"):
		var raw: Variant = p["edge"]
		if raw is Array and raw.size() >= 3:
			return [Vector2i(int(raw[0]), int(raw[1])), Dir.parse(raw[2])]
		return []
	if not e.has("facing"):
		return []
	return [Vector2i(int(e.get("x", -1)), int(e.get("y", -1))), Dir.parse(e["facing"])]


## Gleiche Kante? (beide Seiten derselben Kante gelten als gleich)
static func same_edge(c1: Vector2i, d1: int, c2: Vector2i, d2: int) -> bool:
	if c1 == c2 and d1 == d2:
		return true
	return c1 + Dir.vec(d1) == c2 and Dir.opposite(d1) == d2


## Kanten-Entity auf Kante (cell, dir) suchen ({} wenn keine).
static func edge_entity_at(
	m: DungeonMap, cell: Vector2i, dir: int, types := EDGE_TYPES
) -> Dictionary:
	for e in m.entities:
		if not str(e.get("type", "")) in types:
			continue
		var ed := entity_edge(e)
		if not ed.is_empty() and same_edge(ed[0], ed[1], cell, dir):
			return e
	return {}


## Wert einer Kante im geöffneten Zustand (Tür -> offen, Gitter/Geheimtür/Wand -> offen).
static func opened_edge(closed: int) -> int:
	if closed == DungeonMap.Edge.DOOR:
		return DungeonMap.Edge.DOOR_OPEN
	return DungeonMap.Edge.OPEN


static func is_open_edge(edge: int) -> bool:
	return edge == DungeonMap.Edge.OPEN or edge == DungeonMap.Edge.DOOR_OPEN


## Zerlegt ein Ziel: {"kind": "entity"|"edge"|"flag", "id", "cell", "dir", "flag"}.
static func parse_target(target: String) -> Dictionary:
	if target.begins_with("flag:"):
		return {"kind": "flag", "flag": target.substr(5)}
	if target.begins_with("edge:"):
		var parts := target.substr(5).split(",")
		if parts.size() < 3:
			return {"kind": "invalid"}
		return {
			"kind": "edge",
			"cell": Vector2i(int(parts[0]), int(parts[1])),
			"dir": Dir.parse(parts[2].strip_edges()),
		}
	return {"kind": "entity", "id": target}


## Loot-Eintrag -> [item_id, anzahl]. Formate: "gold:25", "herb", "herb:3",
## {"id": "herb", "count": 3}.
static func parse_loot(entry: Variant) -> Array:
	if entry is Dictionary:
		return [str(entry.get("id", "")), int(entry.get("count", 1))]
	var s := str(entry)
	var i := s.rfind(":")
	if i > 0 and s.substr(i + 1).is_valid_int():
		return [s.substr(0, i), int(s.substr(i + 1))]
	return [s, 1]


## Schlüssel einer Tür/Truhe als Liste (props.key: String oder Array).
static func required_keys(props: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var k: Variant = props.get("key", "")
	if k is Array:
		for x in k:
			out.append(str(x))
	elif not str(k).is_empty():
		out.append(str(k))
	return out


## Liegt `cell` in einer Rast-Zone (Entity `safe_zone`, Rechteck x, y, props.w/h)?
static func is_safe(m: DungeonMap, cell: Vector2i) -> bool:
	return not safe_zone_at(m, cell).is_empty()


## Warum man in dieser Rast-Zone sicher ist (`props.text`), "" außerhalb.
static func safe_text(m: DungeonMap, cell: Vector2i) -> String:
	var e := safe_zone_at(m, cell)
	if e.is_empty():
		return ""
	return str(e.get("props", {}).get("text", "Hier kann euch niemand überraschen. " + SAFE_HINT))


static func safe_zone_at(m: DungeonMap, cell: Vector2i) -> Dictionary:
	if m == null:
		return {}
	for e in m.get_entities_of_type("safe_zone"):
		var p: Dictionary = e.get("props", {})
		var r := Rect2i(
			int(e.get("x", 0)), int(e.get("y", 0)), int(p.get("w", 1)), int(p.get("h", 1))
		)
		if r.has_point(cell):
			return e
	return {}


## Grenzt `cell` offen an eine Rast-Zone mit Lagerfeuer? (Hinweis im Vorbeigehen)
static func is_beside_camp(m: DungeonMap, cell: Vector2i) -> bool:
	for d in 4:
		var n := cell + Dir.vec(d)
		if str(safe_zone_at(m, n).get("props", {}).get("kind", "")) != "camp":
			continue
		if m.is_walkable(n) and not m.edge_blocks_movement(cell, d):
			return true
	return false


## Ziele eines Aktivators (Schalter, Platte, Sequenz) als String-Liste.
static func targets_of(e: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for t in e.get("props", {}).get("targets", []):
		out.append(str(t))
	return out


## Ist die Entity (Treppe, Teleporter, Falle ...) aktiv? Standard: ja.
static func is_active(e: Dictionary) -> bool:
	return bool(e.get("props", {}).get("active", true))
