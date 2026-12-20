extends Node
## Audio-Manager (Autoload "Audio").
## Busse (default_bus_layout.tres): Master, Music, SFX, Ambient, UI.
## Erweiterung (Crossfade, SFX-Pool, Lautstärke-Optionen): Issue #16.

const BUS_MUSIC := &"Music"
const BUS_SFX := &"SFX"
const BUS_AMBIENT := &"Ambient"
const BUS_UI := &"UI"
const SFX_VOICES := 8

var _music: AudioStreamPlayer
var _ambient: AudioStreamPlayer
var _sfx: Array[AudioStreamPlayer] = []
var _next_sfx := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music = _make_player(BUS_MUSIC)
	_ambient = _make_player(BUS_AMBIENT)
	for i in SFX_VOICES:
		_sfx.append(_make_player(BUS_SFX))


func _make_player(bus: StringName) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus if AudioServer.get_bus_index(bus) >= 0 else &"Master"
	add_child(p)
	return p


static func _resolve(stream_or_path: Variant) -> AudioStream:
	if stream_or_path is AudioStream:
		return stream_or_path
	if stream_or_path is String and ResourceLoader.exists(stream_or_path):
		return load(stream_or_path) as AudioStream
	return null


func play_sfx(stream_or_path: Variant, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var s := _resolve(stream_or_path)
	if s == null:
		return
	var p := _sfx[_next_sfx]
	_next_sfx = (_next_sfx + 1) % _sfx.size()
	p.stream = s
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()


func play_ui(stream_or_path: Variant) -> void:
	var s := _resolve(stream_or_path)
	if s == null:
		return
	var p := _sfx[_next_sfx]
	_next_sfx = (_next_sfx + 1) % _sfx.size()
	p.bus = BUS_UI if AudioServer.get_bus_index(BUS_UI) >= 0 else &"Master"
	p.stream = s
	p.play()


func play_music(stream_or_path: Variant) -> void:
	var s := _resolve(stream_or_path)
	if s == _music.stream and _music.playing:
		return
	_music.stream = s
	if s:
		_music.play()
	else:
		_music.stop()


func play_ambient(stream_or_path: Variant) -> void:
	var s := _resolve(stream_or_path)
	if s == _ambient.stream and _ambient.playing:
		return
	_ambient.stream = s
	if s:
		_ambient.play()
	else:
		_ambient.stop()


func set_bus_volume(bus: StringName, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus)
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, linear_to_db(clampf(linear, 0.0, 1.0)))
