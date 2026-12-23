class_name SceneFlavor
extends Node
## Beobachtungen unterwegs (docs/story.md): ein Satz beim Erblicken von Gegnern, an
## besonderen Orten und, selten, beim Gehen. Texte je Biom in data/flavor/<biom>.json; ohne
## Datei gibt es nur die Orte. Sendet Events.scene_text (Fenster) und schreibt ins Log.

const DIR := "res://data/flavor/%s.json"

var rng := RandomNumberGenerator.new()
var data: Dictionary = {}

var _biome := ""
## Gruppen-ID -> Schrittzahl, als diese Art zuletzt beschrieben oder im Blick war
var _seen: Dictionary = {}
var _steps := 0
var _last_text_step := 0
## Textliste -> schon gezeigte Texte (jeder einmal, bevor sich einer wiederholt)
var _bags: Dictionary = {}


func _ready() -> void:
	rng.randomize()
	Events.map_loaded.connect(_on_map_loaded)
	Events.player_moved.connect(_on_player_moved)
	Events.player_turned.connect(func(_f: int) -> void: _look())
	Events.combat_started.connect(_on_combat_started)
	if Game.map != null:
		_on_map_loaded(Game.map)


static func load_data(biome: String) -> Dictionary:
	var path := DIR % biome
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


func _on_map_loaded(map: DungeonMap) -> void:
	_seen.clear()
	_steps = 0
	_last_text_step = 0
	if map.biome != _biome:
		_biome = map.biome
		_bags.clear()
		data = load_data(_biome)


func _on_player_moved(_pos: Vector2i, _facing: int) -> void:
	_steps += 1
	if data.is_empty() or Game.mode != Game.Mode.EXPLORE:
		return
	if not _look():
		_walk()


## Zufallskämpfe und Überfälle von der Seite: Der Satz kommt dann mit dem Kampf.
func _on_combat_started(encounter: Dictionary) -> void:
	var group := str(encounter.get("group", ""))
	if not data.is_empty() and not _known(group):
		_say_sight(group)


## Dieselbe Art wird erst nach `sight_again` Schritten erneut beschrieben.
func _known(group: String) -> bool:
	return _seen.has(group) and _steps - int(_seen[group]) < int(data.get("sight_again", 150))


## Nächster sichtbarer Gegner einer noch nicht beschriebenen Art. true = Gegner im Blick.
func _look() -> bool:
	if data.is_empty() or Game.map == null or Game.mode != Game.Mode.EXPLORE:
		return false
	var fresh := ""
	var best := 1000
	var in_view := false
	for e in visible_enemies(Game.map, Game.mover.pos, Game.mover.facing, _depth()):
		in_view = true
		var group := str(e.get("props", {}).get("group", ""))
		if _known(group):
			_seen[group] = _steps
			continue
		var d := Vector2i(int(e["x"]), int(e["y"])) - Game.mover.pos
		var dist := absi(d.x) + absi(d.y)
		if dist < best:
			best = dist
			fresh = group
	if fresh.is_empty():
		return in_view
	_say_sight(fresh)
	return true


func _depth() -> int:
	# Beschrieben wird erst, was man wirklich erkennt; im Dunkeln also später
	var key := "sight_depth_night" if World.phase() == "night" else "sight_depth"
	return mini(int(data.get(key, 3)), floori(Game.sight_limit))


## Sichtbare Gegner im Bild: vor der Gruppe und höchstens so weit seitlich wie entfernt.
static func visible_enemies(
	map: DungeonMap, pos: Vector2i, facing: int, depth: int
) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var cells := map.visible_cells(pos, facing, depth, 0)
	for e in map.get_entities_of_type(EncounterDirector.SPAWN_TYPE):
		var c := Vector2i(int(e.get("x", 0)), int(e.get("y", 0)))
		if c != pos and cells.has(c):
			out.append(e)
	return out


func _walk() -> void:
	if _steps - _last_text_step < int(data.get("walk_min_steps", 16)):
		return
	if LevelRules.is_safe(Game.map, Game.mover.pos):
		return
	if rng.randf() < float(data.get("walk_chance", 0.1)):
		_say(pick("walk", data.get("walk", {})))


func _say_sight(group: String) -> bool:
	var text := pick("sight/" + group, data.get("sight", {}).get(group, {}))
	if text.is_empty():
		return false
	_seen[group] = _steps
	_say(text, true)
	return true


func _say(text: String, enemy: bool = false) -> void:
	if text.is_empty():
		return
	_last_text_step = _steps
	Events.log_message(text)
	Events.scene_text.emit(text, enemy)


## Besonderer Ort (Rastplatz, Orts-Trigger): Fenster nur beim ersten Mal je Spielstand,
## das Log schreibt der Aufrufer jedes Mal.
func show_place(entity_id: String, text: String) -> void:
	if Game.map == null or text.is_empty() or Game.mode == Game.Mode.IDLE:
		return
	var flag := "scene_seen/%s/%s" % [Game.map.id, entity_id]
	if Game.get_flag(flag, false):
		return
	Game.set_flag(flag)
	_last_text_step = _steps
	Events.scene_text.emit(text, false)


## Zufälliger Text aus `any` und allen Listen, deren Tag gerade gilt.
func pick(key: String, lists: Dictionary) -> String:
	var pool: Array = lists.get("any", []).duplicate()
	for tag in World.tags():
		pool.append_array(lists.get(tag, []))
	if pool.is_empty():
		return ""
	var used: Array = _bags.get_or_add(key, [])
	var open := pool.filter(func(t: String) -> bool: return not used.has(t))
	if open.is_empty():
		var last: String = used[-1]
		used.clear()
		open = pool.filter(func(t: String) -> bool: return t != last or pool.size() == 1)
	var text: String = open[rng.randi_range(0, open.size() - 1)]
	used.append(text)
	return text
