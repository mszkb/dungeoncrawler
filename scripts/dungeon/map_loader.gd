class_name MapLoader
extends RefCounted
## Lädt/speichert Dungeon-Karten im JSON-Format (siehe docs/map-format.md).
##
## Kurzfassung "layout": (2*height+1) Zeilen mit je (2*width+1) Zeichen.
##   - Gerade Zeile, gerade Spalte: Ecke (beliebiges Zeichen, üblich "+")
##   - Gerade Zeile, ungerade Spalte: horizontale Kante
##   - Ungerade Zeile, gerade Spalte: vertikale Kante
##   - Ungerade Zeile, ungerade Spalte: Zelle
## Kanten: " " offen, "-"/"|" Wand, "D" Tür (zu), "O" Tür (offen),
##         "S" Geheimtür, "G" Gitter
## Zellen: "." oder " " Boden, "#" Fels, "<" Treppe hoch, ">" Treppe runter,
##         "^" Grube, "~" tiefes Wasser, ";" Flachwasser (#81),
##         jedes andere Zeichen -> Boden + Entity aus "legend".

const FORMAT_VERSION := 1
const MAP_DIR := "res://data/maps/"

const EDGE_CHARS := {
	" ": DungeonMap.Edge.OPEN,
	"-": DungeonMap.Edge.WALL,
	"|": DungeonMap.Edge.WALL,
	"D": DungeonMap.Edge.DOOR,
	"O": DungeonMap.Edge.DOOR_OPEN,
	"S": DungeonMap.Edge.SECRET,
	"G": DungeonMap.Edge.GRATE,
}
const CELL_CHARS := {
	".": DungeonMap.Cell.FLOOR,
	" ": DungeonMap.Cell.FLOOR,
	"#": DungeonMap.Cell.SOLID,
	"<": DungeonMap.Cell.STAIRS_UP,
	">": DungeonMap.Cell.STAIRS_DOWN,
	"^": DungeonMap.Cell.PIT,
	"~": DungeonMap.Cell.WATER_DEEP,
	";": DungeonMap.Cell.WATER_SHALLOW,
}

## Fehler des letzten Ladevorgangs (leer = ok).
static var last_errors: PackedStringArray = PackedStringArray()


## Lädt `res://data/maps/<map_id>.json` oder einen vollständigen Pfad.
static func load_map(id_or_path: String) -> DungeonMap:
	var path := id_or_path
	if not path.begins_with("res://") and not path.begins_with("user://"):
		path = MAP_DIR + id_or_path + ".json"
	last_errors = PackedStringArray()
	if not FileAccess.file_exists(path):
		last_errors.append("Datei nicht gefunden: %s" % path)
		push_error(last_errors[0])
		return null
	var text := FileAccess.get_file_as_string(path)
	var json := JSON.new()
	if json.parse(text) != OK:
		last_errors.append(
			"%s: JSON-Fehler Zeile %d: %s" % [path, json.get_error_line(), json.get_error_message()]
		)
		push_error(last_errors[0])
		return null
	if not json.data is Dictionary:
		last_errors.append("%s: Wurzel muss ein Objekt sein" % path)
		return null
	return from_dict(json.data)


static func from_dict(data: Dictionary) -> DungeonMap:
	var errors := PackedStringArray()
	var fmt := int(data.get("format", FORMAT_VERSION))
	if fmt > FORMAT_VERSION:
		errors.append("Format %d ist neuer als unterstützt (%d)" % [fmt, FORMAT_VERSION])
	var layout: Array = data.get("layout", [])
	var w := int(data.get("width", 0))
	var h := int(data.get("height", 0))
	if w <= 0 or h <= 0:
		# Größe aus dem Layout ableiten
		h = (layout.size() - 1) / 2
		w = (str(layout[0]).length() - 1) / 2 if not layout.is_empty() else 0
	var m := DungeonMap.new(w, h)
	m.id = str(data.get("id", ""))
	m.display_name = str(data.get("name", m.id))
	m.biome = str(data.get("biome", "cellar"))
	m.meta = data.get("meta", {})
	var legend: Dictionary = data.get("legend", {})

	if layout.size() != 2 * h + 1:
		errors.append("layout: erwartet %d Zeilen, gefunden %d" % [2 * h + 1, layout.size()])
	for row in mini(layout.size(), 2 * h + 1):
		var line := str(layout[row])
		# Fehlende Zeichen am Zeilenende = Leerzeichen (Editoren kürzen gern)
		if line.length() < 2 * w + 1:
			line = line.rpad(2 * w + 1)
		elif line.length() > 2 * w + 1:
			errors.append("layout Zeile %d: zu lang (%d > %d)" % [row, line.length(), 2 * w + 1])
		for col in 2 * w + 1:
			var ch := line[col]
			var even_row := row % 2 == 0
			var even_col := col % 2 == 0
			if even_row and even_col:
				continue
			if even_row:
				var cx := (col - 1) / 2
				var cy := row / 2
				if not EDGE_CHARS.has(ch):
					errors.append("layout (%d,%d): unbekanntes Kantenzeichen '%s'" % [col, row, ch])
					continue
				_set_raw_h(m, cx, cy, EDGE_CHARS[ch])
			elif even_col:
				var vx := col / 2
				var vy := (row - 1) / 2
				if not EDGE_CHARS.has(ch):
					errors.append("layout (%d,%d): unbekanntes Kantenzeichen '%s'" % [col, row, ch])
					continue
				m.v_edges[vy * (w + 1) + vx] = EDGE_CHARS[ch]
			else:
				var p := Vector2i((col - 1) / 2, (row - 1) / 2)
				if CELL_CHARS.has(ch):
					m.set_cell(p, CELL_CHARS[ch])
				elif legend.has(ch):
					var tmpl: Dictionary = legend[ch]
					m.set_cell(p, int(CELL_CHARS.get(str(tmpl.get("cell", ".")), 1)))
					if tmpl.has("type"):
						var ent := tmpl.duplicate(true)
						ent.erase("cell")
						if ent.has("facing"):
							ent["facing"] = Dir.parse(ent["facing"])
						ent["x"] = p.x
						ent["y"] = p.y
						if not ent.has("id"):
							ent["id"] = "%s_%d_%d" % [ent["type"], p.x, p.y]
						m.add_entity(ent)
				else:
					errors.append("layout (%d,%d): unbekanntes Zellzeichen '%s'" % [col, row, ch])

	for raw in data.get("entities", []):
		if raw is Dictionary:
			var ent: Dictionary = raw.duplicate(true)
			if ent.has("facing"):
				ent["facing"] = Dir.parse(ent["facing"])
			m.add_entity(ent)
		else:
			errors.append("entities: Eintrag ist kein Objekt")

	var start: Dictionary = data.get("start", {})
	m.start_pos = Vector2i(int(start.get("x", 0)), int(start.get("y", 0)))
	m.start_facing = Dir.parse(start.get("facing", "N"))

	errors.append_array(validate(m))
	last_errors = errors
	for e in errors:
		push_warning("Map '%s': %s" % [m.id, e])
	return m


static func _set_raw_h(m: DungeonMap, x: int, y: int, edge: int) -> void:
	m.h_edges[y * m.width + x] = edge


## Semantische Prüfung einer Karte. Gibt Fehlertexte zurück (leer = ok).
static func validate(m: DungeonMap) -> PackedStringArray:
	var errors := PackedStringArray()
	if m.id.is_empty():
		errors.append("id fehlt")
	if not m.in_bounds(m.start_pos):
		errors.append("start %s liegt außerhalb der Karte" % m.start_pos)
	elif not m.is_walkable(m.start_pos):
		errors.append("start %s liegt nicht auf begehbarem Feld" % m.start_pos)
	var ids := {}
	for e in m.entities:
		var eid := str(e.get("id", ""))
		if ids.has(eid):
			errors.append("doppelte Entity-id '%s'" % eid)
		ids[eid] = true
		if not e.has("type"):
			errors.append("Entity '%s' ohne type" % eid)
		var p := Vector2i(int(e.get("x", -1)), int(e.get("y", -1)))
		if not m.in_bounds(p):
			errors.append("Entity '%s' außerhalb der Karte %s" % [eid, p])
	return errors


## Serialisiert eine Karte zurück ins JSON-Format (für Editor-Tools/Konverter).
## Entities werden immer in "entities" geschrieben (keine Legend-Rückwandlung).
static func to_dict(m: DungeonMap) -> Dictionary:
	var edge_to_char := {}
	for k in EDGE_CHARS:
		if not edge_to_char.has(EDGE_CHARS[k]):
			edge_to_char[EDGE_CHARS[k]] = k
	var cell_to_char := {}
	for k in CELL_CHARS:
		if not cell_to_char.has(CELL_CHARS[k]):
			cell_to_char[CELL_CHARS[k]] = k
	var layout: Array[String] = []
	for row in 2 * m.height + 1:
		var line := ""
		for col in 2 * m.width + 1:
			var even_row := row % 2 == 0
			var even_col := col % 2 == 0
			if even_row and even_col:
				line += "+"
			elif even_row:
				var e: int = m.h_edges[(row / 2) * m.width + (col - 1) / 2]
				line += "-" if e == DungeonMap.Edge.WALL else edge_to_char[e]
			elif even_col:
				var e2: int = m.v_edges[((row - 1) / 2) * (m.width + 1) + col / 2]
				line += "|" if e2 == DungeonMap.Edge.WALL else edge_to_char[e2]
			else:
				line += cell_to_char[m.get_cell(Vector2i((col - 1) / 2, (row - 1) / 2))]
		layout.append(line)
	var ents: Array = []
	for e in m.entities:
		var c := e.duplicate(true)
		if c.has("facing"):
			c["facing"] = Dir.name_of(int(c["facing"]))
		ents.append(c)
	return {
		"format": FORMAT_VERSION,
		"id": m.id,
		"name": m.display_name,
		"biome": m.biome,
		"width": m.width,
		"height": m.height,
		"start": {"x": m.start_pos.x, "y": m.start_pos.y, "facing": Dir.name_of(m.start_facing)},
		"layout": layout,
		"entities": ents,
		"meta": m.meta,
	}


static func save_map(m: DungeonMap, path: String) -> Error:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify(to_dict(m), "  ", false))
	return OK
