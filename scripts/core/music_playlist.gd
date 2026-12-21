class_name MusicPlaylist
extends Node
## Eigene Musik der Spieler (#73): Audiodateien, die der Spieler selbst auswählt,
## ersetzen die Spielmusik (Biom/Kampf). Nichts davon liegt im Repo.
##
## - Web: Dateiauswahl im Browser (`<input type=file multiple>`), die Bytes kommen über
##   JavaScriptBridge; die Liste gilt nur bis zum Neuladen der Seite.
## - Desktop: Dateien oder ein Ordner über den Dateidialog; die Pfade werden in
##   user://playlist.cfg gespeichert und beim Start neu geladen.
## Formate: Ogg Vorbis, MP3, WAV. Wiedergabe über einen eigenen Player auf dem Bus
## „Music“ (Lautstärke/Stumm wie die Spielmusik), Stücke laufen nacheinander.
## Ist die Liste aktiv und nicht leer, hat sie Vorrang vor der Spielmusik.

signal changed
signal track_started(title: String)

const CONFIG_PATH := "user://playlist.cfg"
const EXTENSIONS := ["ogg", "mp3", "wav"]
const MAX_TRACKS := 200
const WEB_PICK_JS := """
(function () {
	var input = document.createElement('input');
	input.type = 'file';
	input.multiple = true;
	input.accept = 'audio/ogg,audio/mpeg,audio/wav,.ogg,.mp3,.wav';
	input.onchange = function () {
		for (const f of input.files) {
			f.arrayBuffer().then(function (buf) { window.godotPlaylistCallback(f.name, buf); });
		}
	};
	input.click();
})();
"""

## Spieler-Musik statt Spielmusik (Option „Eigene Musik“).
var enabled := false:
	set(v):
		enabled = v
		_update_playback()
		changed.emit()
## Zufällige Reihenfolge.
var shuffle := false
## [{"title": String, "path": String (leer im Web), "stream": AudioStream}]
var tracks: Array[Dictionary] = []
var current := -1
var config_path := CONFIG_PATH

var _player: AudioStreamPlayer
var _js_callback: Variant = null


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.name = "PlaylistPlayer"
	_player.bus = &"Music" if AudioServer.get_bus_index(&"Music") >= 0 else &"Master"
	_player.finished.connect(next)
	add_child(_player)


## true, wenn die Liste gerade die Spielmusik ersetzt.
func is_active() -> bool:
	return enabled and not tracks.is_empty()


func is_playing() -> bool:
	return _player != null and _player.playing


func current_title() -> String:
	return str(tracks[current].get("title", "")) if current >= 0 and current < tracks.size() else ""


# --- Stücke hinzufügen -----------------------------------------------------------


## AudioStream aus Dateibytes (Format über die Signatur der ersten Bytes).
static func stream_from_bytes(_file_name: String, bytes: PackedByteArray) -> AudioStream:
	if bytes.size() < 4:
		return null
	# Format immer über die Signatur: kaputte Dateien gar nicht erst dekodieren
	# (der Decoder meldet sonst Engine-Fehler). Die Endung ist nur ein Hinweis.
	var ext := sniff_format(bytes)
	var stream: AudioStream = null
	match ext:
		"ogg":
			stream = AudioStreamOggVorbis.load_from_buffer(bytes)
		"mp3":
			stream = AudioStreamMP3.load_from_buffer(bytes)
		"wav":
			stream = AudioStreamWAV.load_from_buffer(bytes)
	if stream == null or stream.get_length() <= 0.0:
		return null
	_no_loop(stream)
	return stream


## "ogg", "mp3", "wav" oder "" anhand der ersten Bytes.
static func sniff_format(bytes: PackedByteArray) -> String:
	if bytes.size() < 4:
		return ""
	var head := bytes.slice(0, 4).get_string_from_ascii()
	if head == "OggS":
		return "ogg"
	if head == "RIFF":
		return "wav"
	if head.begins_with("ID3") or (bytes[0] == 0xFF and (bytes[1] & 0xE0) == 0xE0):
		return "mp3"
	return ""


static func _no_loop(stream: AudioStream) -> void:
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = false
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = false
	elif stream is AudioStreamWAV:
		(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_DISABLED


## Stück aus Bytes (Web oder Tests). false = Format unbekannt/kaputt oder Liste voll.
func add_bytes(file_name: String, bytes: PackedByteArray, path := "") -> bool:
	if tracks.size() >= MAX_TRACKS:
		return false
	var stream := stream_from_bytes(file_name, bytes)
	if stream == null:
		push_warning("MusicPlaylist: '%s' ist keine lesbare Audiodatei" % file_name)
		return false
	tracks.append({"title": file_name.get_file().get_basename(), "path": path, "stream": stream})
	changed.emit()
	_update_playback()
	return true


## Stück von der Festplatte (Desktop). false = nicht lesbar.
func add_file(path: String) -> bool:
	if not path.get_extension().to_lower() in EXTENSIONS:
		return false
	for t in tracks:
		if t["path"] == path:
			return false
	var bytes := FileAccess.get_file_as_bytes(path)
	return add_bytes(path.get_file(), bytes, path)


## Alle Audiodateien eines Ordners (nicht rekursiv, alphabetisch). Anzahl neuer Stücke.
func add_folder(dir_path: String) -> int:
	var files := DirAccess.get_files_at(dir_path)
	var names := Array(files)
	names.sort()
	var n := 0
	for f: String in names:
		if add_file(dir_path.path_join(f)):
			n += 1
	return n


func clear() -> void:
	tracks.clear()
	current = -1
	if _player:
		_player.stop()
	changed.emit()


# --- Wiedergabe ------------------------------------------------------------------


func play(index := -1) -> void:
	if tracks.is_empty():
		return
	if index < 0:
		index = randi() % tracks.size() if shuffle else maxi(current, 0)
	current = clampi(index, 0, tracks.size() - 1)
	_player.stream = tracks[current]["stream"]
	_player.play()
	track_started.emit(current_title())


func next() -> void:
	if not is_active():
		return
	if shuffle and tracks.size() > 1:
		var i := current
		while i == current:
			i = randi() % tracks.size()
		play(i)
	else:
		play((current + 1) % tracks.size())


func stop() -> void:
	if _player:
		_player.stop()


func _update_playback() -> void:
	if _player == null:
		return
	if is_active():
		if not _player.playing:
			play()
	else:
		_player.stop()
	var audio := get_parent()
	if audio and audio.has_method("_on_playlist_changed"):
		audio.call("_on_playlist_changed")


# --- Speichern (Desktop) ---------------------------------------------------------


func save_config() -> Error:
	var cfg := ConfigFile.new()
	cfg.set_value("playlist", "enabled", enabled)
	cfg.set_value("playlist", "shuffle", shuffle)
	var paths := PackedStringArray()
	for t in tracks:
		if not str(t["path"]).is_empty():
			paths.append(t["path"])
	cfg.set_value("playlist", "paths", paths)
	return cfg.save(config_path)


func load_config() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(config_path) != OK:
		return
	shuffle = bool(cfg.get_value("playlist", "shuffle", false))
	for p: String in cfg.get_value("playlist", "paths", PackedStringArray()):
		if FileAccess.file_exists(p):
			add_file(p)
	enabled = bool(cfg.get_value("playlist", "enabled", false))


# --- Auswahl ---------------------------------------------------------------------


## Öffnet die Dateiauswahl: im Web die Browser-Auswahl, sonst den Godot-Dateidialog
## (über `parent`, der ihn anzeigt). `folder` = ganzen Ordner wählen (nur Desktop).
func pick(parent: Node, folder := false) -> void:
	if OS.has_feature("web"):
		_pick_web()
		return
	var dlg := FileDialog.new()
	dlg.access = FileDialog.ACCESS_FILESYSTEM
	dlg.use_native_dialog = true
	dlg.title = "Musik wählen"
	if folder:
		dlg.file_mode = FileDialog.FILE_MODE_OPEN_DIR
		dlg.dir_selected.connect(func(d: String) -> void: _picked_folder(d, dlg))
	else:
		dlg.file_mode = FileDialog.FILE_MODE_OPEN_FILES
		dlg.filters = PackedStringArray(["*.ogg, *.mp3, *.wav ; Audio"])
		dlg.files_selected.connect(func(f: PackedStringArray) -> void: _picked_files(f, dlg))
	dlg.canceled.connect(dlg.queue_free)
	parent.add_child(dlg)
	dlg.popup_centered_ratio(0.8)


func _picked_files(files: PackedStringArray, dlg: Node) -> void:
	for f in files:
		add_file(f)
	save_config()
	dlg.queue_free()


func _picked_folder(dir_path: String, dlg: Node) -> void:
	add_folder(dir_path)
	save_config()
	dlg.queue_free()


func _pick_web() -> void:
	var win: Variant = JavaScriptBridge.get_interface("window")
	if win == null:
		return
	if _js_callback == null:
		_js_callback = JavaScriptBridge.create_callback(_on_web_file)
	win.godotPlaylistCallback = _js_callback
	# Verstecktes <input type=file>, jede gewählte Datei geht als ArrayBuffer an Godot.
	# Läuft direkt aus dem Button-Klick (Nutzeraktion), sonst blockt der Browser.
	JavaScriptBridge.eval(WEB_PICK_JS, true)


func _on_web_file(args: Array) -> void:
	if args.size() < 2:
		return
	var bytes := JavaScriptBridge.js_buffer_to_packed_byte_array(args[1])
	add_bytes(str(args[0]), bytes)
