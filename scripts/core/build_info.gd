class_name BuildInfo
extends RefCounted
## Versions- und Build-Informationen (siehe docs/releases.md).
##
## Single Source of Truth ist der Git-Tag `vX.Y.Z` auf `main`. Die CI schreibt vor
## dem Export `res://build_info.json`:
##     {"version": "<git describe --tags --always --dirty>", "commit": "<sha>",
##      "branch": "main", "date": "2026-12-20T18:00Z"}
## und setzt `application/config/version` in project.godot auf die Basis-Version
## (X.Y.Z aus dem Tag). Lokal ohne build_info.json gilt „dev“ + project.godot-Version.

const PATH := "res://build_info.json"

static var _data: Dictionary = {}


## Rohdaten (mit Fallbacks). `reload()` liest neu (Tests).
static func data() -> Dictionary:
	if _data.is_empty():
		_data = {"version": "", "commit": "dev", "branch": "", "date": ""}
		if FileAccess.file_exists(PATH):
			var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
			if d is Dictionary:
				_data.merge(d, true)
	return _data


static func reload() -> void:
	_data = {}


## Zerlegt eine `git describe --tags --always --dirty`-Ausgabe.
## "v0.2.0" -> exakter Tag; "v0.2.0-12-gabc1234[-dirty]" -> 12 Commits nach dem Tag;
## "abc1234" (kein Tag) -> nur Hash. Rückgabe:
## {"base": "0.2.0" | "", "commits": int, "hash": String, "dirty": bool, "tagged": bool}
static func parse_describe(s: String) -> Dictionary:
	var out := {"base": "", "commits": 0, "hash": "", "dirty": false, "tagged": false}
	var t := s.strip_edges()
	if t.ends_with("-dirty"):
		out["dirty"] = true
		t = t.trim_suffix("-dirty")
	var re := RegEx.create_from_string(
		"^v?(\\d+\\.\\d+\\.\\d+(?:[-+.][0-9A-Za-z.]+?)?)(?:-(\\d+)-g([0-9a-f]+))?$"
	)
	var m := re.search(t)
	if m:
		out["base"] = m.get_string(1)
		out["tagged"] = true
		if m.get_string(2) != "":
			out["commits"] = int(m.get_string(2))
			out["hash"] = m.get_string(3)
	else:
		out["hash"] = t
	return out


## Basis-Version X.Y.Z (Tag, sonst project.godot).
static func base_version() -> String:
	var p := parse_describe(str(data().get("version", "")))
	if p["base"] != "":
		return p["base"]
	return str(ProjectSettings.get_setting("application/config/version", "0.0.0"))


## Anzeige-Version, z. B. "v0.2.0", "v0.2.0+12 (abc1234)", "v0.2.0 dev".
static func display_version() -> String:
	var raw := str(data().get("version", ""))
	if raw.is_empty():
		return "v%s dev" % base_version()
	return format_describe(raw)


static func format_describe(raw: String) -> String:
	var p := parse_describe(raw)
	var s := ""
	if p["base"] == "":
		s = (
			"v%s (%s)"
			% [str(ProjectSettings.get_setting("application/config/version", "0.0.0")), p["hash"]]
		)
	elif p["commits"] > 0:
		s = "v%s+%d (%s)" % [p["base"], p["commits"], p["hash"]]
	else:
		s = "v%s" % p["base"]
	if p["dirty"]:
		s += " *"
	return s


static func commit_short() -> String:
	return str(data().get("commit", "dev")).left(8)


## Ausführliche Zeile für Bug-Reports.
static func full_label() -> String:
	var d := data()
	return (
		"%s  commit %s  %s %s"
		% [display_version(), commit_short(), d.get("branch", ""), d.get("date", "")]
	)
