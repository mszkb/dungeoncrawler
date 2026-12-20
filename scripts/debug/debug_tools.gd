class_name DebugTools
extends RefCounted
## Debug-/Playtest-Werkzeuge (Issue #71): Build-Info, Bug-Report-Text, Cheats.
##
## - Overlay (F3) ist in jedem Build verfügbar (nur Anzeige).
## - Cheats nur, wenn `cheats_enabled()`: Debug-Build, Kommandozeile `--debug`
##   oder im Web-Build URL-Parameter `?debug=1`.
## - Cheat-Zustände liegen als Flags in `Game.flags` (Präfix `debug_`), damit
##   andere Bereiche sie ohne Abhängigkeit abfragen können:
##   `debug_god` (unverwundbar), `debug_no_combat` (keine Kämpfe), `debug_noclip`.

const BUILD_INFO_PATH := "res://build_info.json"
const LOG_LINES := 10
const EDGE_NAMES := {
	DungeonMap.Edge.OPEN: "offen",
	DungeonMap.Edge.WALL: "Wand",
	DungeonMap.Edge.DOOR: "Tür (zu)",
	DungeonMap.Edge.DOOR_OPEN: "Tür (offen)",
	DungeonMap.Edge.SECRET: "Geheimtür",
	DungeonMap.Edge.GRATE: "Gitter",
}
const MODE_NAMES := ["MENU", "EXPLORE", "COMBAT", "DIALOG", "IDLE", "CUTSCENE"]

static var _build: Dictionary = {}
static var _cheats_cached := -1
static var recent_log: PackedStringArray = PackedStringArray()
static var _log_hooked := false


## {"commit": "...", "branch": "...", "date": "..."}; ohne CI-Datei: commit "dev".
static func build_info() -> Dictionary:
	if _build.is_empty():
		_build = {"commit": "dev", "branch": "", "date": ""}
		if FileAccess.file_exists(BUILD_INFO_PATH):
			var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(BUILD_INFO_PATH))
			if d is Dictionary:
				_build.merge(d, true)
	return _build


static func build_label() -> String:
	var b := build_info()
	var version := str(ProjectSettings.get_setting("application/config/version", "0.0.0"))
	return "v%s %s" % [version, str(b.get("commit", "dev")).left(8)]


static func cheats_enabled() -> bool:
	if _cheats_cached < 0:
		var on := OS.is_debug_build() or OS.get_cmdline_user_args().has("--debug")
		if not on and OS.has_feature("web"):
			var v: Variant = JavaScriptBridge.eval(
				"new URLSearchParams(window.location.search).get('debug') || ''", true
			)
			on = str(v) == "1" or str(v) == "true"
		_cheats_cached = 1 if on else 0
	return _cheats_cached == 1


## Für Tests: Cheats erzwingen/zurücksetzen (-1 = neu ermitteln).
static func force_cheats(state: int) -> void:
	_cheats_cached = state


## Merkt sich die letzten Log-Zeilen für den Bug-Report.
static func hook_log() -> void:
	if _log_hooked:
		return
	_log_hooked = true
	Events.message_logged.connect(
		func(text: String, category: String) -> void:
			recent_log.append("[%s] %s" % [category, text])
			if recent_log.size() > LOG_LINES:
				recent_log = recent_log.slice(recent_log.size() - LOG_LINES)
	)


# --- Kontext ---------------------------------------------------------------------------


static func mode_name() -> String:
	return MODE_NAMES[Game.mode] if Game.mode < MODE_NAMES.size() else str(Game.mode)


## Kante vor der Party als Text (Fels zählt als Wand).
static func front_edge_text() -> String:
	var m := Game.map
	if m == null:
		return "-"
	var e := m.get_edge(Game.mover.pos, Game.mover.facing)
	var t: String = EDGE_NAMES.get(e, str(e))
	if e == DungeonMap.Edge.OPEN and m.is_solid(Game.mover.front_cell()):
		t = "Fels"
	return t


## Kurzbeschreibung der Entities auf dem Feld vor der Party.
static func front_entities_text() -> PackedStringArray:
	var out := PackedStringArray()
	if Game.map == null:
		return out
	for e in Game.map.get_entities_at(Game.mover.front_cell()):
		var p: Dictionary = e.get("props", {})
		var vis := DungeonView.visual_for(e)
		(
			out
			. append(
				(
					"%s (%s)%s %s"
					% [
						e.get("id", "?"),
						e.get("type", "?"),
						" blocks" if p.get("blocks", false) else "",
						str(vis["path"]).get_file() if vis["kind"] != "" else "OHNE SPRITE",
					]
				)
			)
		)
	return out


## Text für „Bug-Info kopieren“ (F4).
static func bug_report_text() -> String:
	var lines := PackedStringArray()
	var b := build_info()
	lines.append("=== Dungeon Crawler Bug-Info ===")
	lines.append("Build: %s (%s %s)" % [build_label(), b.get("branch", ""), b.get("date", "")])
	lines.append("Plattform: %s" % OS.get_name())
	var m := Game.map
	(
		lines
		. append(
			(
				"Karte: %s  Pos: %d,%d  Blick: %s  Modus: %s"
				% [
					m.id if m else "-",
					Game.mover.pos.x,
					Game.mover.pos.y,
					Dir.name_of(Game.mover.facing),
					mode_name(),
				]
			)
		)
	)
	lines.append("Vor dir: %s" % front_edge_text())
	for t in front_entities_text():
		lines.append("  Entity: %s" % t)
	var party := PackedStringArray()
	if "members" in Party:
		for c: Object in Party.members:
			party.append(
				(
					"%s L%s %s/%s"
					% [c.get("display_name"), c.get("level"), c.get("hp"), c.get("hp_max")]
				)
			)
	lines.append("Party: %s" % (", ".join(party) if not party.is_empty() else "-"))
	var flags := PackedStringArray()
	for k: String in Game.flags:
		flags.append("%s=%s" % [k, Game.flags[k]])
	lines.append("Flags: %s" % (", ".join(flags) if not flags.is_empty() else "-"))
	if Quests.has_method("save_data"):
		lines.append("Quests: %s" % JSON.stringify(Quests.save_data()))
	lines.append("Letzte Meldungen:")
	for l in recent_log:
		lines.append("  " + l)
	return "\n".join(lines)


# --- Cheats ------------------------------------------------------------------------------


static func toggle_flag(flag: String) -> bool:
	var v := not bool(Game.get_flag(flag, false))
	Game.set_flag(flag, v)
	Events.log_message("[Debug] %s: %s" % [flag, "an" if v else "aus"], "system")
	return v


static func teleport(map_id: String, pos: Vector2i, facing: int = -1) -> bool:
	if map_id.is_empty() and Game.map:
		map_id = Game.map.id
	var f := facing if facing >= 0 else Game.mover.facing
	return Game.load_map(map_id, pos, f)


static func give_item(item_id: String, count: int = 1) -> bool:
	if Party.has_method("pick_up"):
		Party.call("pick_up", item_id, count)
		return true
	if "inventory" in Party and Party.inventory != null and Party.inventory.has_method("add_item"):
		Party.inventory.add_item(item_id, count)
		return true
	return false


## Deckt die aktuelle Karte komplett auf (Automap).
static func reveal_map() -> void:
	var m := Game.map
	if m == null:
		return
	m.explored.fill(2)
	Events.player_moved.emit(Game.mover.pos, Game.mover.facing)
	Events.log_message("[Debug] Karte aufgedeckt.", "system")
