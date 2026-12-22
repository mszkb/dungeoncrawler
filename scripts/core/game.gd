extends Node
## Globaler Spielzustand (Autoload "Game").
##
## Hält die aktuelle Karte, die Party-Position (GridMover), den Spielmodus und
## den Input-Block-Stack. Bereichsspezifischer Zustand (Party, Kampf, Idle ...)
## lebt in den jeweiligen Bereichs-Autoloads.

enum Mode { MENU, EXPLORE, COMBAT, DIALOG, IDLE, CUTSCENE }

const SAVE_KEY := "game"
## Harte Sichtgrenze in Tiles (Spieldesign).
const MAX_SIGHT := 5.0

var mode: int = Mode.MENU:
	set = set_mode
var map: DungeonMap = null
var mover: GridMover = GridMover.new()
## Laufzeit-Kopien bereits besuchter Karten (Türzustände, Exploration ...).
var map_states: Dictionary = {}
## Story-/Welt-Flags (z. B. "door_cellar_opened": true). Dialog/Quests nutzen das.
var flags: Dictionary = {}
var playtime_seconds: float = 0.0
## Wirksamer Licht-Bonus in Tiles = stärkste aktive Lichtquelle. Nur lesen;
## setzen über set_light_bonus(bonus, source).
var light_bonus: float = 0.0
## Aktive Lichtquellen: source -> Bonus in Tiles (z. B. "torch", "spell").
var light_sources: Dictionary = {}
## Aktuelle Sichtweite in Tiles; im Dunkeln ohne Licht kleiner (Autoload Survival).
var sight_limit: float = MAX_SIGHT
var rng := RandomNumberGenerator.new()

var _input_blocks: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	rng.randomize()
	mover.moved.connect(_on_moved)
	mover.turned.connect(func(f: int) -> void: Events.player_turned.emit(f))
	mover.bumped.connect(
		func(p: Vector2i, d: int, r: String) -> void: Events.player_bumped.emit(p, d, r)
	)
	mover.visited.connect(
		func(p: Vector2i) -> void: Events.tile_visited.emit(map.id if map else "", p)
	)
	SaveSystem.register_provider(SAVE_KEY, self)
	Events.map_change_requested.connect(
		func(id: String, p: Vector2i, f: int) -> void: load_map.call_deferred(id, p, f)
	)


func _process(delta: float) -> void:
	if not get_tree().paused and mode != Mode.MENU:
		playtime_seconds += delta


func set_mode(new_mode: int) -> void:
	if new_mode == mode:
		return
	var old := mode
	mode = new_mode
	Events.game_mode_changed.emit(old, new_mode)


## Neues Spiel / Testisolation: verwirft Karten-Laufzeitzustände, Flags, Spielzeit.
func reset() -> void:
	map = null
	map_states.clear()
	flags.clear()
	playtime_seconds = 0.0
	light_bonus = 0.0
	light_sources.clear()
	_input_blocks.clear()
	mover.map = null
	mode = Mode.MENU
	# Spielzeit/Wetter zurück auf Start (Autoload World, #76)
	var world := get_node_or_null("/root/World")
	if world:
		world.call("reset")
	# Fackel, Hunger und Sichtweite (Autoload Survival, Paket D)
	var survival := get_node_or_null("/root/Survival")
	if survival:
		survival.call("reset")


# --- Karten -------------------------------------------------------------------------


## Lädt eine Karte (bzw. deren gespeicherten Laufzeitzustand) und setzt die Party.
## pos = (-1, -1) -> Startpunkt der Karte.
func load_map(map_id: String, pos := Vector2i(-1, -1), facing := -1) -> bool:
	if map != null:
		map_states[map.id] = map
	var m: DungeonMap = map_states.get(map_id)
	if m == null:
		m = MapLoader.load_map(map_id)
	if m == null:
		Events.log_message("Karte '%s' konnte nicht geladen werden." % map_id, "warning")
		return false
	map = m
	map_states[m.id] = m
	mover.map = m
	var p := pos if pos != Vector2i(-1, -1) else m.start_pos
	var f := facing if facing >= 0 else m.start_facing
	mover.place(p, f)
	Events.map_loaded.emit(m)
	Events.player_moved.emit(mover.pos, mover.facing)
	return true


func _on_moved(p: Vector2i, f: int) -> void:
	Events.player_moved.emit(p, f)
	Events.cell_entered.emit(p)


## Setzt eine Kante (Tür öffnen, Geheimtür aufdecken ...) und benachrichtigt alle.
## Wird auf beiden Seiten automatisch konsistent, da Kanten geteilt sind.
func set_edge(cell: Vector2i, dir: int, edge: int) -> void:
	if map == null:
		return
	map.set_edge(cell, dir, edge)
	Events.edge_changed.emit(cell, dir, edge)


## Setzt den Licht-Bonus einer Quelle (0 = Quelle entfernen). Mehrere Quellen
## überschreiben sich nicht: es gilt die stärkste.
func set_light_bonus(bonus: float, source: String = "default") -> void:
	if bonus <= 0.0:
		light_sources.erase(source)
	else:
		light_sources[source] = bonus
	var best := 0.0
	for v: float in light_sources.values():
		best = maxf(best, v)
	light_bonus = best
	Events.light_bonus_changed.emit(light_bonus)


## Sichtweite für Renderer und Automap (höchstens MAX_SIGHT).
func set_sight_limit(tiles: float) -> void:
	var v := clampf(tiles, 1.0, MAX_SIGHT)
	if is_equal_approx(v, sight_limit):
		return
	sight_limit = v
	mover.sight_depth = floori(v)
	Events.sight_limit_changed.emit(v)


# --- Input-Sperre ----------------------------------------------------------------------


## Sperrt Bewegungseingaben (Dialog, Menü, Kampf ...). `reason` frei wählbar.
func push_input_block(reason: String) -> void:
	_input_blocks[reason] = true


func pop_input_block(reason: String) -> void:
	_input_blocks.erase(reason)


func is_input_blocked() -> bool:
	return not _input_blocks.is_empty()


# --- Flags --------------------------------------------------------------------------------


func set_flag(flag: String, value: Variant = true) -> void:
	flags[flag] = value
	Events.flag_changed.emit(flag, value)


func get_flag(flag: String, default: Variant = false) -> Variant:
	return flags.get(flag, default)


# --- SaveSystem-Provider -----------------------------------------------------------------


func save_data() -> Dictionary:
	var states := {}
	if map != null:
		map_states[map.id] = map
	for mid in map_states:
		var m: DungeonMap = map_states[mid]
		states[mid] = {
			"h_edges": Marshalls.raw_to_base64(m.h_edges),
			"v_edges": Marshalls.raw_to_base64(m.v_edges),
			"cells": Marshalls.raw_to_base64(m.cells),
			"explored": Marshalls.raw_to_base64(m.explored),
			"entities": m.entities.duplicate(true),
			"base": MapMigration.shipped_snapshot(mid),
		}
	return {
		"map_id": map.id if map else "",
		"pos": [mover.pos.x, mover.pos.y],
		"facing": mover.facing,
		"flags": flags.duplicate(true),
		"playtime": playtime_seconds,
		"maps": states,
	}


func load_data(data: Dictionary) -> void:
	flags = data.get("flags", {})
	playtime_seconds = float(data.get("playtime", 0.0))
	map_states.clear()
	map = null
	var states: Dictionary = data.get("maps", {})
	for mid in states:
		var m := MapLoader.load_map(mid)
		if m == null:
			continue
		var s := MapMigration.migrate(mid, states[mid])
		m.h_edges = Marshalls.base64_to_raw(s.get("h_edges", ""))
		m.v_edges = Marshalls.base64_to_raw(s.get("v_edges", ""))
		m.cells = Marshalls.base64_to_raw(s.get("cells", ""))
		m.explored = Marshalls.base64_to_raw(s.get("explored", ""))
		m.entities.clear()
		for e in s.get("entities", []):
			m.entities.append(e)
		map_states[mid] = m
	var map_id: String = data.get("map_id", "")
	if not map_id.is_empty():
		var p: Array = data.get("pos", [-1, -1])
		var at := Vector2i(int(p[0]), int(p[1]))
		var saved_map: DungeonMap = map_states.get(map_id)
		if saved_map != null and not saved_map.is_walkable(at):
			at = Vector2i(-1, -1)  # Karte hat sich hier geändert: zum Start
		load_map(map_id, at, int(data.get("facing", 0)))
