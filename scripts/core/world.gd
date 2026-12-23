extends Node
## Welt-Zustand (Autoload "World", #74): Spielzeit und Tageszeit (#76), Wetter (#77).
##
## - Zeit vergeht nur durch Aktionen: Schritte, Rasten, Kampf, Idle-Abwesenheit
##   (Werte in data/world/time.json). Dialoge, Menüs und Kampf-Eingaben halten sie an,
##   weil dort keine dieser Aktionen passiert.
## - `phase()` = "dawn" | "day" | "dusk" | "night"; `tags()` liefert Bedingungen für
##   datengetriebene Regeln (Kampf #78, Skills/Items #79, Umgebungsgeräusche #75),
##   z. B. ["time:night"].
## - Bis zum Öffnen des ersten Turms ist immer Tag (`night_free` = false): Die Uhr läuft, aber
##   `phase()` bleibt "day" und das Licht auf `eternal_day_hour`. Das Flag `night_flag`
##   (time.json) gibt die Nacht frei. Speicherstände ohne die Angabe behalten Tag und Nacht.
## - `atmosphere()` = zyklisch interpolierte Farben/Werte für den Renderer.
## - Wetter: `weather()` = "clear" | "wind" | "rain" | "snow" | "fog" (data/world/weather.json), je
##   Biom gewichtet, Dauer zufällig per Seed (deterministisch), Wechsel beim Zeitfortschritt.
##   Tags: "weather:<id>". Signal Events.weather_changed(old, new).
## - Speicherstand über SaveSystem ("world").

const DATA_PATH := "res://data/world/time.json"
const WEATHER_PATH := "res://data/world/weather.json"
const DAY_MINUTES := 1440
const SAVE_KEY := "world"

## Spielzeit in Minuten seit Spielbeginn (Tag 1, 00:00 = 0).
var minutes: int = 0
var config: Dictionary = {}
var weather_config: Dictionary = {}
## Aktuelles Wetter und Spielminute des nächsten Wechsels.
var weather_id := "clear"
var weather_until := 0
## Seed für die Wetterfolge (neues Spiel = neuer Seed, im Speicherstand).
var weather_seed := 0

## Gibt es Tag und Nacht? Neue Spiele beginnen im Dauertag.
var night_free := false

var _keyframes: Array = []
var _phases: Array = []


func _ready() -> void:
	load_config()
	load_weather_config()
	reset()
	SaveSystem.register_provider(SAVE_KEY, self)
	Events.player_moved.connect(func(_p: Vector2i, _f: int) -> void: _on_action("step"))
	Events.player_turned.connect(func(_f: int) -> void: _on_action("turn"))
	Events.combat_ended.connect(_on_combat_ended)
	Events.idle_report_ready.connect(_on_idle_report)
	Events.flag_changed.connect(_on_flag_changed)
	var party := get_node_or_null("/root/Party")
	if party and party.has_signal("rested"):
		party.connect(
			"rested",
			func(r: Dictionary) -> void:
				# Abgebrochene Rast (Überfall) meldet ihre Dauer selbst
				advance(int(r.get("minutes", config.get("rest_minutes", 480))))
		)


func load_weather_config(path: String = WEATHER_PATH) -> void:
	var f := FileAccess.open(path, FileAccess.READ)
	var d: Variant = JSON.parse_string(f.get_as_text()) if f else null
	weather_config = d if d is Dictionary else {}


func load_config(path: String = DATA_PATH) -> void:
	var f := FileAccess.open(path, FileAccess.READ)
	config = JSON.parse_string(f.get_as_text()) if f else {}
	if not config is Dictionary:
		config = {}
	_phases = config.get("phases", [])
	_keyframes = []
	for k: Dictionary in config.get("keyframes", []):
		_keyframes.append(k)
	_keyframes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.hour < b.hour)


func reset(seed_value: int = -1) -> void:
	night_free = false
	weather_seed = seed_value if seed_value >= 0 else randi()
	weather_id = str(weather_config.get("start", "clear"))
	weather_until = int(config.get("start_minutes", 480)) + _weather_duration(0)
	set_minutes(int(config.get("start_minutes", 480)))


# --- Zeit ---------------------------------------------------------------------------


func advance(delta_minutes: int) -> void:
	if delta_minutes > 0:
		set_minutes(minutes + delta_minutes)


func set_minutes(value: int) -> void:
	minutes = maxi(0, value)
	_update_weather()
	Events.world_time_changed.emit(minutes, phase())


## Uhrzeit setzen (Debug/Playtests), Tag bleibt gleich. Beendet den Dauertag, damit jede
## Uhrzeit auch zu sehen ist.
func set_time_of_day(hour: float) -> void:
	night_free = true
	set_minutes(day() * DAY_MINUTES + roundi(fposmod(hour, 24.0) * 60.0))


func day() -> int:
	return minutes / DAY_MINUTES


## Stunde des Tages als Kommazahl (0.0–24.0).
func hour() -> float:
	return float(minutes % DAY_MINUTES) / 60.0


func clock_text() -> String:
	var m := minutes % DAY_MINUTES
	return "Tag %d, %02d:%02d" % [day() + 1, m / 60, m % 60]


## Beendet den Dauertag: Es wird sofort Nacht (nächste `first_night_hour`).
func release_night() -> void:
	if night_free:
		return
	night_free = true
	var target := day() * DAY_MINUTES + roundi(float(config.get("first_night_hour", 22.0)) * 60.0)
	if phase() != "night":
		if target < minutes:
			target += DAY_MINUTES
		set_minutes(target)
	else:
		set_minutes(minutes)
	Events.first_night_began.emit()


func phase() -> String:
	if not night_free:
		return "day"
	var h := hour()
	var current := "day"
	for p: Dictionary in _phases:
		if h >= float(p.get("from", 0.0)):
			current = str(p.get("id", "day"))
	return current


## Bedingungs-Tags für Regeln (Kampf, Skills, Items, Geräusche).
func tags() -> PackedStringArray:
	return PackedStringArray(["time:" + phase(), "weather:" + weather()])


## Ortsabhängige Tags (#81): "terrain:shallow" im Flachwasser, "terrain:water" wenn Wasser
## angrenzt. Der Kampf übernimmt sie zusätzlich zu tags().
func local_tags() -> PackedStringArray:
	var out := PackedStringArray()
	var m: DungeonMap = Game.map
	if m == null:
		return out
	var p := Game.mover.pos
	if m.get_cell(p) == DungeonMap.Cell.WATER_SHALLOW:
		out.append("terrain:shallow")
	for oy in range(-1, 2):
		for ox in range(-1, 2):
			if m.is_water(p + Vector2i(ox, oy)):
				if not out.has("terrain:water"):
					out.append("terrain:water")
	return out


func has_tag(tag: String) -> bool:
	return tags().has(tag)


## Farben/Werte der aktuellen Uhrzeit, zwischen den Keyframes linear interpoliert.
## Schlüssel: sky_top, sky_bottom, fog, tint, backdrop_tint (Color), light_scale, stars.
func atmosphere(at_hour: float = -1.0) -> Dictionary:
	var h := fposmod(at_hour, 24.0)
	if at_hour < 0.0:
		h = hour() if night_free else float(config.get("eternal_day_hour", 12.0))
	if _keyframes.is_empty():
		return {}
	var a: Dictionary = _keyframes[-1]
	var b: Dictionary = _keyframes[0]
	for i in _keyframes.size():
		if float(_keyframes[i].hour) > h:
			b = _keyframes[i]
			a = _keyframes[i - 1] if i > 0 else _keyframes[-1]
			break
		a = _keyframes[i]
		b = _keyframes[(i + 1) % _keyframes.size()]
	var span := fposmod(float(b.hour) - float(a.hour), 24.0)
	var t := 0.0 if span <= 0.0 else fposmod(h - float(a.hour), 24.0) / span
	var out := {}
	for key: String in a:
		if key == "hour" or not b.has(key):
			continue
		if a[key] is String:
			out[key] = Color(a[key]).lerp(Color(b[key]), t)
		else:
			out[key] = lerpf(float(a[key]), float(b[key]), t)
	return out


# --- Wetter ---------------------------------------------------------------------------


## Aktuelles Wetter im Biom der aktuellen Karte (Biome ohne Wetter: immer "clear").
func weather() -> String:
	return weather_id if not _biome_weights().is_empty() else "clear"


## Daten des Wetters (name, icon, loop, darken, particles …), siehe weather.json.
func weather_data(id: String = "") -> Dictionary:
	var wid := weather() if id.is_empty() else id
	return weather_config.get("states", {}).get(wid, {})


## Wetter setzen (Debug/Tests); hält bis zum nächsten regulären Wechsel.
func set_weather(id: String, duration: int = -1) -> void:
	if not weather_config.get("states", {}).has(id):
		return
	var old := weather_id
	weather_id = id
	weather_until = minutes + (duration if duration > 0 else _weather_duration(minutes))
	if old != id:
		Events.weather_changed.emit(old, id)


func _biome_weights() -> Dictionary:
	var biome := Game.map.biome if Game.map else "forest"
	return weather_config.get("biomes", {}).get(biome, {})


## Wechselt das Wetter, sobald seine Dauer abgelaufen ist (auch mehrfach bei großen Sprüngen).
func _update_weather() -> void:
	var guard := 0
	while minutes >= weather_until and guard < 64:
		guard += 1
		var old := weather_id
		weather_id = _roll_weather(weather_until)
		weather_until += _weather_duration(weather_until)
		if old != weather_id:
			Events.weather_changed.emit(old, weather_id)


func _rng_at(at_minute: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([weather_seed, at_minute])
	return rng


func _weather_duration(at_minute: int) -> int:
	var lo := int(weather_config.get("duration_min", 90))
	var hi := int(weather_config.get("duration_max", 360))
	return _rng_at(at_minute + 7).randi_range(lo, maxi(lo, hi))


func _roll_weather(at_minute: int) -> String:
	var weights := weather_config.get("biomes", {}).get("forest", {}) as Dictionary
	if not _biome_weights().is_empty():
		weights = _biome_weights()
	if weights.is_empty():
		return "clear"
	var total := 0.0
	for k: String in weights:
		total += float(weights[k])
	var r := _rng_at(at_minute).randf() * total
	for k: String in weights:
		r -= float(weights[k])
		if r <= 0.0:
			return k
	return str(weights.keys()[-1])


# --- Auslöser -------------------------------------------------------------------------


func _on_action(kind: String) -> void:
	if Game.mode != Game.Mode.EXPLORE:
		return
	advance(int(config.get("minutes_per_" + kind, 0)))


func _on_flag_changed(flag: String, value: Variant) -> void:
	if value and flag == str(config.get("night_flag", "")):
		if not night_free:
			Game.set_flag("first_night")
		release_night()


func _on_combat_ended(result: Dictionary) -> void:
	var per := int(config.get("combat_minutes_per_round", 1))
	var rounds := int(result.get("rounds", 0))
	advance(maxi(int(config.get("combat_minutes_min", 3)), rounds * per))


func _on_idle_report(report: Dictionary) -> void:
	var secs := float(report.get("seconds", 0.0))
	var scale := float(config.get("idle_minutes_per_real_minute", 1.0))
	advance(roundi(secs / 60.0 * scale))


# --- Speicherstand --------------------------------------------------------------------


func save_data() -> Dictionary:
	return {
		"minutes": minutes,
		"weather": weather_id,
		"weather_until": weather_until,
		"weather_seed": weather_seed,
		"night_free": night_free,
	}


func load_data(data: Dictionary) -> void:
	# Ältere Spielstände kennen das Feld nicht: auch dort ist Tag, bis der Turm offen ist
	night_free = bool(data.get("night_free", false))
	weather_seed = int(data.get("weather_seed", weather_seed))
	weather_id = str(data.get("weather", "clear"))
	weather_until = int(data.get("weather_until", 0))
	set_minutes(int(data.get("minutes", config.get("start_minutes", 480))))
	Events.weather_changed.emit("", weather_id)
