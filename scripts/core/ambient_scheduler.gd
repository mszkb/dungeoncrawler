class_name AmbientScheduler
extends Node
## Zufällige Umgebungsgeräusche (#75, Wizardry-7-Stimmung): einzelne Geräusche in
## unregelmäßigen Abständen, links/rechts/mittig, nur beim Erkunden. Daten:
## data/ambient_sounds.json (je Biom Geräusch, Lautstärke, Gewicht, Cooldown, Bedingungen
## als Tags aus World.tags()). Kein Geräusch zweimal hintereinander. Eigener Bus „Atmo“
## mit Panner; bei Dialog/Kampf/Menü wird der Bus abgesenkt (Ducking) und es startet
## nichts Neues. Kind von Audio (Audio.ambient_random).

signal sound_played(sound_id: String, pan: float)

const DATA_PATH := "res://data/ambient_sounds.json"
const BUS := &"Atmo"

var enabled := true
var config: Dictionary = {}
var rng := RandomNumberGenerator.new()
## Sekunden bis zum nächsten Geräusch.
var timer := 0.0
var last_id := ""
## Geräusch-ID -> Sekunden bis wieder erlaubt.
var cooldowns: Dictionary = {}

var _player: AudioStreamPlayer
var _panner: AudioEffectPanner
var _ducked := false


func _ready() -> void:
	load_config()
	rng.randomize()
	timer = float(config.get("first_pause", 12.0))
	_player = AudioStreamPlayer.new()
	_player.name = "AmbientRandomPlayer"
	_player.bus = BUS if AudioServer.get_bus_index(BUS) >= 0 else &"Master"
	add_child(_player)
	_panner = _ensure_panner()
	Events.game_mode_changed.connect(func(_o: int, _n: int) -> void: _update_duck())


func load_config(path: String = DATA_PATH) -> void:
	var f := FileAccess.open(path, FileAccess.READ)
	var d: Variant = JSON.parse_string(f.get_as_text()) if f else null
	config = d if d is Dictionary else {}


func _ensure_panner() -> AudioEffectPanner:
	var idx := AudioServer.get_bus_index(BUS)
	if idx < 0:
		return null
	for i in AudioServer.get_bus_effect_count(idx):
		var e := AudioServer.get_bus_effect(idx, i)
		if e is AudioEffectPanner:
			return e
	var p := AudioEffectPanner.new()
	AudioServer.add_bus_effect(idx, p)
	return p


func _process(delta: float) -> void:
	for id: String in cooldowns.keys():
		cooldowns[id] = float(cooldowns[id]) - delta
		if cooldowns[id] <= 0.0:
			cooldowns.erase(id)
	if not enabled or not _can_play():
		return
	timer -= delta
	if timer <= 0.0:
		play_next()


func _can_play() -> bool:
	return Game.mode == Game.Mode.EXPLORE and Game.map != null


## Aktuelle Bedingungs-Tags (Welt + Modus).
func current_tags() -> PackedStringArray:
	var tags := PackedStringArray(["mode:explore"]) if _can_play() else PackedStringArray()
	var world := get_node_or_null("/root/World")
	if world:
		tags.append_array(world.call("tags"))
	return tags


## Geräusche, die im Biom unter diesen Tags gerade erlaubt sind (ohne Cooldown/Wiederholung).
func candidates(biome: String, tags: PackedStringArray) -> Array:
	var out: Array = []
	for s: Dictionary in config.get("biomes", {}).get(biome, []):
		var sid := str(s.get("id", ""))
		if sid == last_id or cooldowns.has(sid):
			continue
		if not _matches(s, tags):
			continue
		out.append(s)
	return out


static func _matches(s: Dictionary, tags: PackedStringArray) -> bool:
	for t: String in s.get("when", []):
		if not tags.has(t):
			return false
	var any: Array = s.get("when_any", [])
	if any.is_empty():
		return true
	for t: String in any:
		if tags.has(t):
			return true
	return false


## Wählt (gewichtet) und spielt das nächste Geräusch; setzt die nächste Pause.
## Rückgabe: ID oder "" (nichts passend).
func play_next() -> String:
	timer = rng.randf_range(
		float(config.get("pause_min", 25.0)), float(config.get("pause_max", 70.0))
	)
	var biome := Game.map.biome if Game.map else ""
	var list := candidates(biome, current_tags())
	if list.is_empty():
		return ""
	var total := 0.0
	for s: Dictionary in list:
		total += float(s.get("weight", 1.0))
	var r := rng.randf() * total
	var pick: Dictionary = list[-1]
	for s: Dictionary in list:
		r -= float(s.get("weight", 1.0))
		if r <= 0.0:
			pick = s
			break
	return play_sound(pick)


func play_sound(s: Dictionary) -> String:
	var sid := str(s.get("id", ""))
	var stream := (
		load(str(s.get("file", ""))) as AudioStream
		if ResourceLoader.exists(str(s.get("file", "")))
		else null
	)
	if stream == null:
		push_warning("AmbientScheduler: Datei fehlt für '%s'" % sid)
		return ""
	var pan := _pan_value(str(s.get("pan", "random")))
	if _panner:
		_panner.pan = pan
	_player.stream = stream
	_player.volume_db = float(s.get("volume_db", 0.0))
	_player.play()
	last_id = sid
	cooldowns[sid] = float(s.get("cooldown", 60.0))
	sound_played.emit(sid, pan)
	return sid


func _pan_value(mode: String) -> float:
	match mode:
		"left":
			return -0.8
		"right":
			return 0.8
		"center":
			return 0.0
	return rng.randf_range(-0.9, 0.9)


## Bei Dialog/Kampf/Menü den Bus absenken, beim Erkunden wieder normal.
func _update_duck() -> void:
	var idx := AudioServer.get_bus_index(BUS)
	var duck := Game.mode != Game.Mode.EXPLORE
	if idx < 0 or duck == _ducked:
		return
	_ducked = duck
	var db := float(config.get("duck_db", -14.0))
	AudioServer.set_bus_volume_db(idx, AudioServer.get_bus_volume_db(idx) + (db if duck else -db))


func is_ducked() -> bool:
	return _ducked
