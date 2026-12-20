extends SceneTree
## Karten-Werkzeug (Bereich Levels, #4). Aufruf:
##   godot --headless -s res://tools/maps/map_tool.gd -- <befehl> [karten-ids] [optionen]
## Befehle:
##   build [ids]   Block-Skizzen tools/maps/src/<id>.json -> data/maps/<id>.json
##   check [ids]   Format + Inhalt prüfen (MapLoader + MapValidator), Exit-Code 1 bei Fehlern
##   stale         prüft, ob data/maps zu tools/maps/src passt (für CI/Tests)
##   ascii <id>    Draufsicht mit Entity-Symbolen im Terminal
##   png <id>      Draufsicht als PNG (--out=<ordner>, Standard docs/images; --scale=8)
## Ohne ids: alle Karten (build/stale: alle Quellen in tools/maps/src).

const SRC_DIR := "res://tools/maps/src/"
const ENTITY_GLYPHS := {
	"door": "",
	"gate": "",
	"secret": "",
	"illusion": "",
	"stairs": "T",
	"teleporter": "*",
	"chest": "c",
	"item": "i",
	"lever": "l",
	"switch": "l",
	"plate": "_",
	"trap": "x",
	"sign": "?",
	"npc": "N",
	"monster_spawn": "M",
	"encounter_zone": "",
	"trigger": "!",
	"deco": "o",
	"sequence": "",
	"safe_zone": "",
}
const COLORS := {
	"solid": Color("2e222f"),
	"floor": Color("625565"),
	"wall": Color("c7dcd0"),
	"door": Color("f9c22b"),
	"secret": Color("905ea9"),
	"grate": Color("4d9be6"),
	"start": Color("ea4f36"),
	"entity": Color("1ebc73"),
	"monster": Color("e83b3b"),
	"safe": Color("3e5a4f"),
	"stairs": Color("fbff86"),
}

var _exit_code := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		_usage()
	else:
		var cmd := args[0]
		var ids: Array[String] = []
		var opts := {}
		for a in args.slice(1):
			if a.begins_with("--"):
				var kv := a.substr(2).split("=", true, 1)
				opts[kv[0]] = kv[1] if kv.size() > 1 else "true"
			else:
				ids.append(a)
		match cmd:
			"build":
				_build(ids)
			"check":
				_check(ids)
			"stale":
				_stale()
			"ascii":
				for id in ids:
					print(ascii_preview(MapLoader.load_map(id)))
			"png":
				for id in ids:
					_png(id, opts)
			_:
				_usage()
	quit(_exit_code)


func _usage() -> void:
	print(
		"Nutzung: godot --headless -s res://tools/maps/map_tool.gd -- build|check|stale|ascii|png [ids]"
	)
	_exit_code = 2


static func source_ids() -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at(SRC_DIR):
		if f.ends_with(".json"):
			out.append(f.get_basename())
	out.sort()
	return out


static func map_ids() -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at(MapLoader.MAP_DIR):
		if f.ends_with(".json"):
			out.append(f.get_basename())
	out.sort()
	return out


func _build(ids: Array[String]) -> void:
	for id in ids if not ids.is_empty() else source_ids():
		var out := BlockMap.convert_file(SRC_DIR + id + ".json")
		if not BlockMap.last_errors.is_empty():
			printerr("%s: %s" % [id, "\n  ".join(BlockMap.last_errors)])
			_exit_code = 1
			continue
		var path := MapLoader.MAP_DIR + id + ".json"
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(BlockMap.to_json(out))
		f.close()
		print("geschrieben: %s (%dx%d)" % [path, out["width"], out["height"]])


func _stale() -> void:
	for id in source_ids():
		var expected := BlockMap.to_json(BlockMap.convert_file(SRC_DIR + id + ".json"))
		var path := MapLoader.MAP_DIR + id + ".json"
		if not FileAccess.file_exists(path) or FileAccess.get_file_as_string(path) != expected:
			printerr(
				"%s: data/maps ist nicht aktuell – 'map_tool.gd -- build %s' ausführen" % [id, id]
			)
			_exit_code = 1
	if _exit_code == 0:
		print("alle Karten aktuell")


func _check(ids: Array[String]) -> void:
	for id in ids if not ids.is_empty() else map_ids():
		var m := MapLoader.load_map(id)
		if m == null:
			printerr("%s: nicht ladbar %s" % [id, MapLoader.last_errors])
			_exit_code = 1
			continue
		var errs := MapLoader.last_errors.duplicate()
		var r := MapValidator.check(m)
		errs.append_array(r["errors"])
		var status := "OK" if errs.is_empty() else "FEHLER"
		print(
			(
				"%s [%s] %dx%d, %d Entities, erreichbar %d Felder"
				% [id, status, m.width, m.height, m.entities.size(), r["reachable"].size()]
			)
		)
		for e in errs:
			printerr("  Fehler: " + e)
		for w in r["warnings"]:
			print("  Warnung: " + w)
		for a in r["assets"]:
			print("  Asset fehlt (noch): " + a)
		if not errs.is_empty():
			_exit_code = 1


## Terminal-Draufsicht: Zellen 3 Zeichen breit, Kanten dazwischen.
static func ascii_preview(m: DungeonMap) -> String:
	if m == null:
		return "(keine Karte)"
	var glyph := {}
	for e in m.entities:
		var g: String = ENTITY_GLYPHS.get(str(e.get("type", "")), "e")
		if not g.is_empty():
			glyph[Vector2i(int(e.get("x", 0)), int(e.get("y", 0)))] = g
	glyph[m.start_pos] = "@"
	var lines := PackedStringArray()
	for y in m.height + 1:
		var top := ""
		for x in m.width:
			top += "+" + _h_char(m.get_edge(Vector2i(x, y), Dir.N))
		lines.append(top + "+")
		if y == m.height:
			break
		var mid := ""
		for x in m.width + 1:
			mid += _v_char(m.get_edge(Vector2i(x, y), Dir.W))
			if x < m.width:
				var p := Vector2i(x, y)
				var c := " . "
				match m.get_cell(p):
					DungeonMap.Cell.SOLID:
						c = "###"
					DungeonMap.Cell.STAIRS_UP:
						c = " < "
					DungeonMap.Cell.STAIRS_DOWN:
						c = " > "
					DungeonMap.Cell.PIT:
						c = " ^ "
				if glyph.has(p):
					c = " %s " % glyph[p]
				mid += c
		lines.append(mid)
	return "\n".join(lines)


static func _h_char(e: int) -> String:
	match e:
		DungeonMap.Edge.WALL:
			return "---"
		DungeonMap.Edge.DOOR:
			return "-D-"
		DungeonMap.Edge.DOOR_OPEN:
			return "-o-"
		DungeonMap.Edge.SECRET:
			return "-S-"
		DungeonMap.Edge.GRATE:
			return "-G-"
	return "   "


static func _v_char(e: int) -> String:
	match e:
		DungeonMap.Edge.WALL:
			return "|"
		DungeonMap.Edge.DOOR:
			return "D"
		DungeonMap.Edge.DOOR_OPEN:
			return "o"
		DungeonMap.Edge.SECRET:
			return "S"
		DungeonMap.Edge.GRATE:
			return "G"
	return " "


## Draufsicht als Bild (Zelle = scale px). Für Doku/Level-Design.
static func render_image(m: DungeonMap, scale: int = 8) -> Image:
	var img := Image.create(m.width * scale + 1, m.height * scale + 1, false, Image.FORMAT_RGBA8)
	img.fill(COLORS["solid"])
	for y in m.height:
		for x in m.width:
			var p := Vector2i(x, y)
			if m.is_solid(p):
				continue
			var col: Color = COLORS["safe"] if LevelRules.is_safe(m, p) else COLORS["floor"]
			if m.get_cell(p) in [DungeonMap.Cell.STAIRS_UP, DungeonMap.Cell.STAIRS_DOWN]:
				col = COLORS["stairs"]
			img.fill_rect(Rect2i(x * scale + 1, y * scale + 1, scale - 1, scale - 1), col)
	for y in m.height + 1:
		for x in m.width + 1:
			var p := Vector2i(x, y)
			if x < m.width:
				_edge_line(img, m.get_edge(p, Dir.N), Rect2i(x * scale, y * scale, scale + 1, 1))
			if y < m.height:
				_edge_line(img, m.get_edge(p, Dir.W), Rect2i(x * scale, y * scale, 1, scale + 1))
	for e in m.entities:
		var t := str(e.get("type", ""))
		var g: String = ENTITY_GLYPHS.get(t, "e")
		if g.is_empty() or t == "deco":
			continue
		var col: Color = COLORS["monster"] if t == "monster_spawn" else COLORS["entity"]
		var c := Vector2i(int(e.get("x", 0)), int(e.get("y", 0))) * scale
		var q := maxi(2, scale / 3)
		img.fill_rect(Rect2i(c.x + scale / 2 - q / 2, c.y + scale / 2 - q / 2, q, q), col)
	var s := m.start_pos * scale
	img.fill_rect(Rect2i(s.x + 2, s.y + 2, scale - 3, scale - 3), COLORS["start"])
	return img


static func _edge_line(img: Image, e: int, r: Rect2i) -> void:
	var col := Color.TRANSPARENT
	match e:
		DungeonMap.Edge.WALL:
			col = COLORS["wall"]
		DungeonMap.Edge.DOOR, DungeonMap.Edge.DOOR_OPEN:
			col = COLORS["door"]
		DungeonMap.Edge.SECRET:
			col = COLORS["secret"]
		DungeonMap.Edge.GRATE:
			col = COLORS["grate"]
	if col.a > 0.0:
		img.fill_rect(r, col)


func _png(id: String, opts: Dictionary) -> void:
	var m := MapLoader.load_map(id)
	if m == null:
		_exit_code = 1
		return
	var out_dir := str(opts.get("out", "docs/images"))
	if not out_dir.begins_with("res://") and not out_dir.begins_with("user://"):
		out_dir = ProjectSettings.globalize_path("res://").path_join(out_dir)
	DirAccess.make_dir_recursive_absolute(out_dir)
	var path := out_dir.path_join("map_%s.png" % id)
	render_image(m, int(opts.get("scale", "8"))).save_png(path)
	print("geschrieben: " + path)
