class_name SceneFlavor
extends Node
## Szenentexte (docs/story.md): beim ersten Betreten einer Karte, beim Erblicken von
## Gegnern, an besonderen Orten und, selten, beim Gehen. Texte je Biom in
## data/flavor/<biom>.json; ohne Datei gibt es nur die Orte. Zeigt den Text wie ein Schild
## im Text-Modus des unteren Rands (Events.flavor_text) und schreibt ihn ins Log, außer
## der langen Ankunft.

const DIR := "res://data/flavor/%s.json"
## Trennt die Seiten, die man nacheinander weiterklickt (UiBottomBar.show_flavor)
const PAGE := "\n\n"
## Trennt die Zeilen einer Seite; sie stehen zusammen da
const LINE := "\n"

var rng := RandomNumberGenerator.new()
var data: Dictionary = {}

var _biome := ""
## Gruppen-ID -> Schrittzahl, als diese Art zuletzt beschrieben oder im Blick war
var _seen: Dictionary = {}
var _steps := 0
var _last_text_step := 0
## Textliste -> schon gezeigte Texte (jeder einmal, bevor sich einer wiederholt)
var _bags: Dictionary = {}
## Noch nicht gezeigte Texte: {text, flag, map}
var _pending: Array[Dictionary] = []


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
	_use_biome(map)
	_arrive(map)


## Erstes Betreten einer Karte: längere Szene in Absätzen, vor allem anderen. Ältere
## Spielstände, die hier schon unterwegs waren, bekommen sie nicht mitten auf dem Weg.
func _arrive(map: DungeonMap) -> void:
	var paragraphs: Array = data.get("arrive", {}).get(map.id, [])
	var flag := "scene_seen/%s/arrive" % map.id
	if paragraphs.is_empty() or Game.get_flag(flag, false) or map.explored.count(2) > 1:
		return
	var pages := PackedStringArray()
	for sentences: Array in paragraphs:
		pages.append(" ".join(PackedStringArray(sentences)))
	_pending.push_front({"text": PAGE.join(pages), "flag": flag, "map": map.id})


func _use_biome(map: DungeonMap) -> void:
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


## Zufallskämpfe und Überfälle von der Seite: Der untere Rand gehört dann dem Kampf, der
## Satz steht nur im Log.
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
	_say(text)
	return true


func _say(text: String) -> void:
	if text.is_empty():
		return
	_last_text_step = _steps
	Events.log_message(text.replace(LINE, " "))
	_queue(text)


## Besonderer Ort (Rastplatz, Orts-Trigger): Anzeige nur beim ersten Mal je Spielstand,
## das Log schreibt der Aufrufer jedes Mal. Szenentext aus `places`, sonst `log_text`.
func show_place(entity_id: String, log_text: String) -> void:
	if Game.map == null:
		return
	_use_biome(Game.map)  # beim Kartenwechsel kommt der Rastplatz vor _on_map_loaded
	var own: Array = data.get("places", {}).get(entity_id, [])
	var text := log_text if own.is_empty() else LINE.join(PackedStringArray(own))
	if text.is_empty():
		return
	var flag := "scene_seen/%s/%s" % [Game.map.id, entity_id]
	if not Game.get_flag(flag, false):
		_queue(text, flag)


func _queue(text: String, flag: String = "") -> void:
	_pending.append({"text": text, "flag": flag, "map": Game.map.id})


## Erst im nächsten Frame anzeigen: Ein Schritt bringt so nur einen Text, und Notizen oder
## Kämpfe desselben Schritts gehen vor.
func _process(_delta: float) -> void:
	if not _pending.is_empty():
		flush()


func flush() -> void:
	# Auto-Erkundung und Kampf hält der Text nicht an, dort genügt das Log
	if Game.mode == Game.Mode.IDLE or Game.mode == Game.Mode.COMBAT:
		_pending.clear()
		return
	if Game.mode != Game.Mode.EXPLORE or Game.is_input_blocked() or Game.map == null:
		return
	var places: PackedStringArray = []
	var texts: PackedStringArray = []
	for p in _pending:
		if p["map"] != Game.map.id:
			continue
		if p["flag"] == "":
			texts.append(p["text"])
		else:  # erst der Ort, dann, was darin steht
			places.append(p["text"])
			Game.set_flag(p["flag"])
	places.append_array(texts)
	_pending.clear()
	if not places.is_empty():
		_last_text_step = _steps
		Events.flavor_text.emit(PAGE.join(places), "")


## Zufälliger Text aus `any` und allen Listen, deren Tag gerade gilt.
func pick(key: String, lists: Dictionary) -> String:
	var pool: Array = lists.get("any", []).duplicate()
	for tag in World.tags():
		pool.append_array(lists.get(tag, []))
	if pool.is_empty():
		return ""
	pool = pool.map(func(lines: Array) -> String: return LINE.join(PackedStringArray(lines)))
	var used: Array = _bags.get_or_add(key, [])
	var open := pool.filter(func(t: String) -> bool: return not used.has(t))
	if open.is_empty():
		var last: String = used[-1]
		used.clear()
		open = pool.filter(func(t: String) -> bool: return t != last or pool.size() == 1)
	var text: String = open[rng.randi_range(0, open.size() - 1)]
	used.append(text)
	return text
