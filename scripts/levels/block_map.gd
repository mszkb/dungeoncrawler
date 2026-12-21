class_name BlockMap
extends RefCounted
## Konverter "Block-Skizze" -> Kartenformat (docs/map-format.md), Issue #4.
##
## Quelle (tools/maps/src/<id>.json): wie eine normale Karte, aber statt
## "layout" ein "blocks"-Raster mit EINEM Zeichen pro Zelle (Grimrock-Stil).
## Das ist schnell zu tippen und zu lesen; der Konverter erzeugt daraus das
## Kanten-Layout, das MapLoader liest.
##
## Zellzeichen:
##   "#" Fels, "." oder " " Boden, "<"/">" Treppe, "^" Grube, "~"/";" Wasser tief/flach,
##   "D" Tür, "O" offene Tür, "S" Geheimtür, "G" Gitter, "W" Wand (dünn).
##   Türzeichen markieren eine Durchgangszelle (Boden); die Kante liegt auf der
##   West- (Gang Ost-West) bzw. Nordseite (Gang Nord-Süd) dieser Zelle.
##   Jedes andere Zeichen: Boden + Entity aus "legend". Eine Vorlage darf
##   "cell" (eines der Zeichen oben) setzen – bei Tür-/Gitterzellen bekommt die
##   Entity automatisch x/y/facing der Kante (verschlossene Tür, Hebel-Gitter ...).
##
## Zusätzlich:
##   "edges": [[x, y, "E", "D"], ...]  einzelne Kanten (dünne Wände, Türen ...)
##   "entities": [...]                 wie im Kartenformat
## Ergebnis: Dictionary im Kartenformat; Entities aus der Legende werden explizit
## in "entities" geschrieben (inkl. "facing").

const DOOR_CELLS := ["D", "O", "S", "G", "W"]
const EDGE_OF := {"D": "D", "O": "O", "S": "S", "G": "G", "W": "-"}
const PLAIN_CELLS := {
	"#": "#", ".": ".", " ": ".", "<": "<", ">": ">", "^": "^", "~": "~", ";": ";"
}

## Fehler der letzten Konvertierung (leer = ok).
static var last_errors: PackedStringArray = PackedStringArray()


static func convert_source(src: Dictionary) -> Dictionary:
	last_errors = PackedStringArray()
	var blocks: Array = src.get("blocks", [])
	var h := blocks.size()
	var w := 0
	for row in blocks:
		w = maxi(w, str(row).length())
	var rows: Array[String] = []
	for row in blocks:
		rows.append(str(row).rpad(w))
	var legend: Dictionary = src.get("legend", {})

	# Zelltypen + Kanten in Hilfsrastern
	var cells: Array[String] = []  # pro Zelle ein Layout-Zellzeichen
	cells.resize(w * h)
	var door_at: Dictionary = {}  # Vector2i -> Kantenzeichen
	var templates: Dictionary = {}  # Vector2i -> Legend-Vorlage
	for y in h:
		for x in w:
			var ch := rows[y][x]
			var p := Vector2i(x, y)
			var cell_ch := ch
			if legend.has(ch):
				var tmpl: Dictionary = legend[ch]
				templates[p] = tmpl
				cell_ch = str(tmpl.get("cell", "."))
			if PLAIN_CELLS.has(cell_ch):
				cells[y * w + x] = PLAIN_CELLS[cell_ch]
			elif cell_ch in DOOR_CELLS:
				cells[y * w + x] = "."
				door_at[p] = EDGE_OF[cell_ch]
			else:
				cells[y * w + x] = "."
				last_errors.append("blocks (%d,%d): unbekanntes Zeichen '%s'" % [x, y, ch])

	# h_edges[(y)*(w) + x] = Nordkante von (x,y); v_edges[y*(w+1)+x] = Westkante
	var h_edges: Array[String] = []
	h_edges.resize(w * (h + 1))
	h_edges.fill(" ")
	var v_edges: Array[String] = []
	v_edges.resize((w + 1) * h)
	v_edges.fill(" ")

	var door_dir: Dictionary = {}  # Vector2i -> Dir (W oder N)
	for p: Vector2i in door_at:
		var solid := func(q: Vector2i) -> bool:
			if q.x < 0 or q.y < 0 or q.x >= w or q.y >= h:
				return true
			return cells[q.y * w + q.x] == "#"
		var ew: bool = not solid.call(p + Vector2i.LEFT) and not solid.call(p + Vector2i.RIGHT)
		var ns: bool = not solid.call(p + Vector2i.UP) and not solid.call(p + Vector2i.DOWN)
		if ew and not ns:
			v_edges[p.y * (w + 1) + p.x] = door_at[p]
			door_dir[p] = Dir.W
		elif ns and not ew:
			h_edges[p.y * w + p.x] = door_at[p]
			door_dir[p] = Dir.N
		else:
			last_errors.append(
				(
					(
						"blocks (%d,%d): Türrichtung nicht eindeutig (braucht Fels auf genau zwei "
						+ 'gegenüberliegenden Seiten) – nutze "edges"'
					)
					% [p.x, p.y]
				)
			)

	for raw in src.get("edges", []):
		if not raw is Array or raw.size() < 4:
			last_errors.append("edges: Eintrag muss [x, y, Richtung, Zeichen] sein: %s" % [raw])
			continue
		var p := Vector2i(int(raw[0]), int(raw[1]))
		var d := Dir.parse(raw[2])
		var ch := str(raw[3])
		if not MapLoader.EDGE_CHARS.has(ch):
			last_errors.append("edges: unbekanntes Kantenzeichen '%s'" % ch)
			continue
		match d:
			Dir.N:
				h_edges[p.y * w + p.x] = ch
			Dir.S:
				h_edges[(p.y + 1) * w + p.x] = ch
			Dir.W:
				v_edges[p.y * (w + 1) + p.x] = ch
			Dir.E:
				v_edges[p.y * (w + 1) + p.x + 1] = ch

	var layout: Array[String] = []
	for row in 2 * h + 1:
		var line := ""
		for col in 2 * w + 1:
			if row % 2 == 0 and col % 2 == 0:
				line += "+"
			elif row % 2 == 0:
				line += h_edges[(row / 2) * w + (col - 1) / 2]
			elif col % 2 == 0:
				line += v_edges[((row - 1) / 2) * (w + 1) + col / 2]
			else:
				line += cells[((row - 1) / 2) * w + (col - 1) / 2]
		layout.append(line)

	var entities: Array = []
	# Legende in Lesereihenfolge expandieren (stabile IDs)
	for y in h:
		for x in w:
			var p := Vector2i(x, y)
			if not templates.has(p) or not templates[p].has("type"):
				continue
			var ent: Dictionary = templates[p].duplicate(true)
			ent.erase("cell")
			if not ent.has("id"):
				ent["id"] = "%s_%d_%d" % [ent["type"], x, y]
			ent["x"] = x
			ent["y"] = y
			if door_dir.has(p) and not ent.has("facing"):
				ent["facing"] = Dir.name_of(door_dir[p])
			entities.append(_ordered_entity(ent))
	for raw in src.get("entities", []):
		entities.append(_ordered_entity(raw))

	var out := {
		"format": MapLoader.FORMAT_VERSION,
		"id": src.get("id", ""),
		"name": src.get("name", src.get("id", "")),
		"biome": src.get("biome", "cellar"),
		"width": w,
		"height": h,
		"start": src.get("start", {"x": 0, "y": 0, "facing": "N"}),
		"layout": layout,
		"entities": entities,
		"meta": src.get("meta", {}),
	}
	return intify(out)


## JSON liefert Zahlen als float; ganze Zahlen zurück nach int (saubere Diffs: 3 statt 3.0).
static func intify(v: Variant) -> Variant:
	if v is float and is_equal_approx(v, roundf(v)) and absf(v) < 1e12:
		return int(v)
	if v is Dictionary:
		var d := {}
		for k in v:
			d[k] = intify(v[k])
		return d
	if v is Array:
		var a := []
		for x in v:
			a.append(intify(x))
		return a
	return v


## Feste Schlüsselreihenfolge für lesbare Diffs: id, type, x, y, facing, props, Rest.
static func _ordered_entity(e: Dictionary) -> Dictionary:
	var out := {}
	for k in ["id", "type", "x", "y", "facing", "props"]:
		if e.has(k):
			out[k] = e[k]
	for k in e:
		if not out.has(k):
			out[k] = e[k]
	return out


## Liest eine Quelldatei (JSON) und konvertiert sie.
static func convert_file(path: String) -> Dictionary:
	var text := FileAccess.get_file_as_string(path)
	var data: Variant = JSON.parse_string(text)
	if not data is Dictionary:
		last_errors = PackedStringArray(["%s: kein gültiges JSON-Objekt" % path])
		return {}
	return convert_source(data)


## JSON-Text im Stil der ausgelieferten Karten (2 Leerzeichen, stabile Reihenfolge).
static func to_json(map_dict: Dictionary) -> String:
	return JSON.stringify(map_dict, "  ", false) + "\n"
