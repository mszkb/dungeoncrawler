extends Node
## Audio-Manager (Autoload "Audio") – Bereich Grafik & Audio (#16).
##
## Busse (default_bus_layout.tres): Master, Music, SFX, Ambient, UI.
## - Musik und Ambient: je zwei Player, Wechsel per Crossfade (Lautstärke-Tween,
##   keine Bewegungsanimation). Streams werden als Loop abgespielt.
## - SFX: Pool aus SFX_VOICES Playern (freie Stimme, sonst älteste wird ersetzt),
##   gleicher Sound höchstens alle SAME_SFX_COOLDOWN_MS ms; UI-Sounds eigener Pool.
## - Lautstärke pro Bus (linear 0..1), Mute, Speichern in user://audio.cfg.
## - Automatik (abschaltbar): Biom-Musik/-Ambient bei Events.map_loaded,
##   Schritte bei Events.player_moved, Wand-Stoß bei Events.player_bumped,
##   Kampfmusik bei Events.combat_started/combat_ended.
## - Eigene Musik der Spieler (`playlist`, #73): ist sie aktiv, schweigt die Spielmusik;
##   Musikwünsche (Biom, Kampf) werden gemerkt und laufen nach dem Abschalten weiter.
## Pfade/IDs: docs/assets.md, z. B. Audio.sfx("door_open").

const BUS_MASTER := &"Master"
const BUS_MUSIC := &"Music"
const BUS_SFX := &"SFX"
const BUS_AMBIENT := &"Ambient"
const BUS_UI := &"UI"
## Zufällige Umgebungsgeräusche (#75)
const BUS_ATMO := &"Atmo"
const BUSES: Array[StringName] = [BUS_MASTER, BUS_MUSIC, BUS_SFX, BUS_AMBIENT, BUS_UI, BUS_ATMO]
const SFX_VOICES := 12
const UI_VOICES := 4
const DEFAULT_FADE := 1.5
const SAME_SFX_COOLDOWN_MS := 40
const SFX_PATH := "res://assets/sfx/%s.ogg"
const MUSIC_PATH := "res://assets/music/%s.ogg"
const SETTINGS_PATH := "user://audio.cfg"
const SILENT := 0.0

## Biom-Musik/-Ambient automatisch bei Kartenwechsel.
var auto_biome_audio := true
## Schrittgeräusch des Bioms bei jeder Bewegung.
var auto_footsteps := true
## Kampfmusik bei combat_started, danach zurück zur vorherigen Musik.
var auto_combat_music := true
var combat_music := MUSIC_PATH % "combat"
## Zufällige Tonhöhen-Abweichung für Schritte (±).
var footstep_pitch_variation := 0.08

## Spieler-Playlist (Kind-Node), siehe MusicPlaylist.
var playlist: MusicPlaylist
## Zufällige Umgebungsgeräusche (Kind-Node), siehe AmbientScheduler (#75).
var ambient_random: AmbientScheduler
## Wetter-/Nacht-Loop zusätzlich zum Biom-Ambient (#77), Pfad oder "".
var weather_loop := ""
## Wasser-Loop (#81): Lautstärke nach Abstand zum nächsten Wasserfeld (0 = still).
var water_level := 0.0
var _weather_player: AudioStreamPlayer
var _water_player: AudioStreamPlayer

var _music: Array[AudioStreamPlayer] = []
var _ambient: Array[AudioStreamPlayer] = []
var _music_idx := 0
var _ambient_idx := 0
var _music_path := ""
var _ambient_path := ""
var _music_before_combat := ""
var _music_wanted: Variant = null
var _sfx: Array[AudioStreamPlayer] = []
var _ui: Array[AudioStreamPlayer] = []
var _next_sfx := 0
var _next_ui := 0
var _last_played := {}  # Pfad -> Zeit (ms)
var _tweens := {}  # Player -> Tween
var _biome: BiomeTheme


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 2:
		_music.append(_make_player(BUS_MUSIC))
		_ambient.append(_make_player(BUS_AMBIENT))
	for i in SFX_VOICES:
		_sfx.append(_make_player(BUS_SFX))
	for i in UI_VOICES:
		_ui.append(_make_player(BUS_UI))
	load_settings()
	playlist = MusicPlaylist.new()
	playlist.name = "Playlist"
	add_child(playlist)
	if not OS.has_feature("web"):
		playlist.load_config()
	ambient_random = AmbientScheduler.new()
	ambient_random.name = "AmbientRandom"
	add_child(ambient_random)
	_weather_player = _make_player(BUS_AMBIENT)
	_weather_player.name = "WeatherLoop"
	_water_player = _make_player(BUS_AMBIENT)
	_water_player.name = "WaterLoop"
	Events.weather_changed.connect(func(_o: String, _n: String) -> void: update_weather_loop())
	Events.world_time_changed.connect(func(_m: int, _p: String) -> void: update_weather_loop())
	Events.map_loaded.connect(_on_map_loaded)
	Events.player_moved.connect(_on_player_moved)
	Events.player_bumped.connect(_on_player_bumped)
	Events.combat_started.connect(_on_combat_started)
	Events.combat_ended.connect(_on_combat_ended)


func _make_player(bus: StringName) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus if AudioServer.get_bus_index(bus) >= 0 else BUS_MASTER
	add_child(p)
	return p


## Stream aus AudioStream oder res-Pfad; null, wenn nicht vorhanden.
static func resolve(stream_or_path: Variant) -> AudioStream:
	if stream_or_path is AudioStream:
		return stream_or_path
	if stream_or_path is String or stream_or_path is StringName:
		var path := str(stream_or_path)
		if path != "" and ResourceLoader.exists(path):
			return load(path) as AudioStream
	return null


static func sfx_path(id: String) -> String:
	return SFX_PATH % id


# --- SFX ---------------------------------------------------------------------


## Spielt einen SFX per ID aus docs/assets.md (z. B. "door_open").
func sfx(id: String, volume_db: float = 0.0, pitch: float = 1.0) -> AudioStreamPlayer:
	return play_sfx(sfx_path(id), volume_db, pitch)


## Spielt einen Sound auf dem SFX-Bus. Liefert den Player (oder null).
func play_sfx(
	stream_or_path: Variant, volume_db: float = 0.0, pitch: float = 1.0, pitch_variation := 0.0
) -> AudioStreamPlayer:
	var s := resolve(stream_or_path)
	if s == null or _on_cooldown(s):
		return null
	var p := _take_voice(_sfx, true)
	p.stream = s
	p.volume_db = volume_db
	p.pitch_scale = maxf(0.01, pitch + randf_range(-pitch_variation, pitch_variation))
	p.play()
	return p


## Spielt einen Sound auf dem UI-Bus (eigener Pool, läuft auch bei Pause).
func play_ui(stream_or_path: Variant, volume_db: float = 0.0) -> AudioStreamPlayer:
	var s := resolve(stream_or_path)
	if s == null:
		return null
	var p := _take_voice(_ui, false)
	p.stream = s
	p.volume_db = volume_db
	p.play()
	return p


func ui(id: String, volume_db: float = 0.0) -> AudioStreamPlayer:
	return play_ui(sfx_path(id), volume_db)


func stop_all_sfx() -> void:
	for p in _sfx + _ui:
		p.stop()


## Anzahl gerade spielender SFX-Stimmen (für Tests/Debug).
func active_sfx_voices() -> int:
	var n := 0
	for p in _sfx:
		if p.playing:
			n += 1
	return n


func _take_voice(pool: Array[AudioStreamPlayer], is_sfx: bool) -> AudioStreamPlayer:
	for p in pool:
		if not p.playing:
			return p
	# alle belegt -> reihum die älteste ersetzen
	var idx := _next_sfx if is_sfx else _next_ui
	var p := pool[idx]
	if is_sfx:
		_next_sfx = (idx + 1) % pool.size()
	else:
		_next_ui = (idx + 1) % pool.size()
	return p


func _on_cooldown(s: AudioStream) -> bool:
	var key := s.resource_path if s.resource_path != "" else str(s.get_instance_id())
	var now := Time.get_ticks_msec()
	if _last_played.has(key) and now - int(_last_played[key]) < SAME_SFX_COOLDOWN_MS:
		return true
	_last_played[key] = now
	return false


# --- Musik & Ambient ----------------------------------------------------------


## Wechselt die Musik mit Crossfade (fade in Sekunden, 0 = sofort). Leer/null stoppt.
func play_music(stream_or_path: Variant, fade: float = DEFAULT_FADE) -> void:
	var path := _path_of(stream_or_path)
	if path == _music_path and path != "" and _music[_music_idx].playing:
		return
	_music_path = path
	_music_wanted = stream_or_path
	if playlist and playlist.is_active():
		return
	_music_idx = _crossfade(_music, _music_idx, resolve(stream_or_path), fade)


## Playlist an/aus oder geändert: Spielmusik aus- bzw. wieder einblenden.
func _on_playlist_changed() -> void:
	if playlist.is_active():
		for p in _music:
			_fade_to(p, SILENT, DEFAULT_FADE, true)
	elif not _music[_music_idx].playing and _music_wanted != null:
		_music_idx = _crossfade(_music, _music_idx, resolve(_music_wanted), DEFAULT_FADE)


func play_ambient(stream_or_path: Variant, fade: float = DEFAULT_FADE) -> void:
	var path := _path_of(stream_or_path)
	if path == _ambient_path and path != "" and _ambient[_ambient_idx].playing:
		return
	_ambient_path = path
	_ambient_idx = _crossfade(_ambient, _ambient_idx, resolve(stream_or_path), fade)


func stop_music(fade: float = DEFAULT_FADE) -> void:
	play_music(null, fade)


func stop_ambient(fade: float = DEFAULT_FADE) -> void:
	play_ambient(null, fade)


func current_music() -> String:
	return _music_path


func current_ambient() -> String:
	return _ambient_path


func is_music_playing() -> bool:
	return _music[_music_idx].playing


## Musik + Ambient eines Bioms (BiomeTheme.music / ambient_sound).
func apply_biome(theme: BiomeTheme, fade: float = DEFAULT_FADE) -> void:
	_biome = theme
	if theme == null:
		return
	play_music(theme.music, fade)
	play_ambient(theme.ambient_sound, fade)


func current_biome() -> BiomeTheme:
	return _biome


func _crossfade(pair: Array[AudioStreamPlayer], idx: int, stream: AudioStream, fade: float) -> int:
	var old := pair[idx]
	var nxt := pair[1 - idx]
	_fade_to(old, SILENT, fade, true)
	if stream == null:
		return idx
	_make_looping(stream)
	_kill_tween(nxt)
	nxt.stream = stream
	nxt.volume_linear = SILENT if fade > 0.0 else 1.0
	nxt.play()
	_fade_to(nxt, 1.0, fade, false)
	return 1 - idx


func _fade_to(p: AudioStreamPlayer, target: float, fade: float, stop_after: bool) -> void:
	_kill_tween(p)
	if fade <= 0.0 or not p.playing:
		p.volume_linear = target
		if stop_after:
			p.stop()
		return
	var tw := create_tween()
	tw.tween_property(p, "volume_linear", target, fade)
	if stop_after:
		tw.tween_callback(p.stop)
	_tweens[p] = tw


func _kill_tween(p: AudioStreamPlayer) -> void:
	if _tweens.has(p):
		var tw: Tween = _tweens[p]
		if tw.is_valid():
			tw.kill()
		_tweens.erase(p)


static func _make_looping(stream: AudioStream) -> void:
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	elif stream is AudioStreamWAV:
		var w := stream as AudioStreamWAV
		if w.loop_mode == AudioStreamWAV.LOOP_DISABLED:
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD


static func _path_of(stream_or_path: Variant) -> String:
	if stream_or_path is AudioStream:
		return (stream_or_path as AudioStream).resource_path
	if stream_or_path == null:
		return ""
	return str(stream_or_path)


# --- Lautstärke & Einstellungen ----------------------------------------------------


## Lautstärke eines Busses, linear 0..1.
func set_bus_volume(bus: StringName, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus)
	if idx >= 0:
		AudioServer.set_bus_volume_linear(idx, clampf(linear, 0.0, 1.0))


func get_bus_volume(bus: StringName) -> float:
	var idx := AudioServer.get_bus_index(bus)
	return AudioServer.get_bus_volume_linear(idx) if idx >= 0 else 0.0


func set_bus_mute(bus: StringName, muted: bool) -> void:
	var idx := AudioServer.get_bus_index(bus)
	if idx >= 0:
		AudioServer.set_bus_mute(idx, muted)


func is_bus_muted(bus: StringName) -> bool:
	var idx := AudioServer.get_bus_index(bus)
	return AudioServer.is_bus_mute(idx) if idx >= 0 else false


func save_settings(path: String = SETTINGS_PATH) -> Error:
	var cfg := ConfigFile.new()
	for bus in BUSES:
		cfg.set_value("volume", String(bus), get_bus_volume(bus))
		cfg.set_value("mute", String(bus), is_bus_muted(bus))
	return cfg.save(path)


func load_settings(path: String = SETTINGS_PATH) -> void:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	for bus in BUSES:
		set_bus_volume(bus, float(cfg.get_value("volume", String(bus), 1.0)))
		set_bus_mute(bus, bool(cfg.get_value("mute", String(bus), false)))


# --- Events -----------------------------------------------------------------------


func _on_map_loaded(map: DungeonMap) -> void:
	if auto_biome_audio and map != null:
		apply_biome(BiomeTheme.load_biome(map.biome))
	update_weather_loop.call_deferred()
	_update_water_loop.call_deferred()


## Wetter-Loop (Regen, Wind, Schnee) bzw. nachts im Wald der Nacht-Loop; sonst still.
## Wechsel mit Überblendung (Lautstärke-Tween, keine Bewegungsanimation).
func update_weather_loop() -> void:
	var world := get_node_or_null("/root/World")
	var path := ""
	if world and _biome and _biome.day_night:
		path = str(world.call("weather_data").get("loop", ""))
		if path.is_empty() and str(world.call("phase")) == "night":
			path = "res://assets/sfx/ambient/weather/night_forest.ogg"
	if path == weather_loop:
		return
	weather_loop = path
	_fade_to(_weather_player, SILENT, DEFAULT_FADE, true)
	if path.is_empty() or not ResourceLoader.exists(path):
		return
	var stream := load(path) as AudioStream
	_make_looping(stream)
	var p := _make_player(BUS_AMBIENT)
	p.name = "WeatherLoop"
	p.stream = stream
	p.volume_linear = SILENT
	p.play()
	_fade_to(p, 1.0, DEFAULT_FADE, false)
	var old := _weather_player
	_weather_player = p
	get_tree().create_timer(DEFAULT_FADE + 0.2).timeout.connect(old.queue_free)


func _on_player_moved(pos: Vector2i, _facing: int) -> void:
	_update_water_loop()
	if not auto_footsteps or _biome == null:
		return
	var game := get_node_or_null("/root/Game")
	var m: DungeonMap = game.get("map") if game else null
	if m != null and m.is_water(pos):
		sfx("splash_%d" % (1 + randi() % 2), -6.0, randf_range(0.92, 1.08))
	elif _biome.step_sfx != "":
		play_sfx(_biome.step_sfx, -4.0, 1.0, footstep_pitch_variation)


func _on_player_bumped(_pos: Vector2i, _dir: int, reason: String) -> void:
	if not auto_footsteps:
		return
	if reason == "water":
		sfx("splash_2", -12.0, 0.8)
	else:
		sfx("bump", -6.0)


## Wasser in bis zu 3 Feldern Abstand (Chebyshev) -> Pegel 1,0 / 0,6 / 0,3, sonst still.
static func water_level_at(m: DungeonMap, pos: Vector2i) -> float:
	if m == null:
		return 0.0
	for r in 4:
		for oy in range(-r, r + 1):
			for ox in range(-r, r + 1):
				if maxi(absi(ox), absi(oy)) == r and m.is_water(pos + Vector2i(ox, oy)):
					return [1.0, 1.0, 0.6, 0.3][r]
	return 0.0


func _update_water_loop() -> void:
	var game := get_node_or_null("/root/Game")
	var m: DungeonMap = game.get("map") if game else null
	var path := _biome.water_loop if _biome else ""
	var level := 0.0
	if m != null and not path.is_empty() and ResourceLoader.exists(path):
		level = water_level_at(m, game.get("mover").pos)
	if is_equal_approx(level, water_level):
		return
	water_level = level
	if level <= 0.0:
		_fade_to(_water_player, SILENT, DEFAULT_FADE, true)
		return
	if not _water_player.playing or _path_of(_water_player.stream) != path:
		var stream := load(path) as AudioStream
		_make_looping(stream)
		_water_player.stream = stream
		_water_player.volume_linear = SILENT
		_water_player.play()
	_fade_to(_water_player, level, DEFAULT_FADE * 0.5, false)


func _on_combat_started(_encounter: Dictionary) -> void:
	if not auto_combat_music:
		return
	if _music_path != combat_music:
		_music_before_combat = _music_path
	play_music(combat_music, 0.5)


func _on_combat_ended(result: Dictionary) -> void:
	if not auto_combat_music:
		return
	match str(result.get("result", "")):
		"victory":
			sfx("victory")
		"defeat":
			sfx("defeat")
	play_music(_music_before_combat, 2.0)
